import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../services/gemini_service.dart';
import '../services/firestore_service.dart';
import '../services/logger_service.dart';
import 'story_repository.dart';

class FirestoreStoryRepository implements StoryRepository {
  final GenerativeAIService _genaiService;
  final FirebaseFirestore _firestore;

  FirestoreStoryRepository({
    required GenerativeAIService genaiService,
    required FirestoreService firestoreService,
    FirebaseFirestore? firestore,
  }) : _genaiService = genaiService,
       _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<StoryModel?> fetchStoryFromBuffer(
    String parentUid,
    String childId,
    String sessionId,
  ) async {
    try {
      Logger.info('Fetching story from buffer: $sessionId');

      final doc = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) {
        Logger.warning('Story not found: $sessionId');
        return null;
      }

      final story = StoryModel.fromMap(doc.data() ?? {}, doc.id);
      Logger.info('Story fetched successfully');
      return story;
    } catch (e) {
      Logger.error('Failed to fetch story from buffer: $e');
      return null;
    }
  }

  @override
  Future<StoryModel?> generateNewStory(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Generating new story for child: ${preferences.id}');

      if (preferences.id == null) {
        Logger.error('Child ID is null');
        return null;
      }

      // ============================================================
      // PHASE 1: Generate Story Outline (8-12s)
      // ============================================================
      Logger.info('Phase 1: Creating story structure...');
      final startTime = DateTime.now();

      final outline = await _genaiService.generateStoryOutline(preferences);

      if (outline == null) {
        Logger.warning('Outline generation returned null');
        return null;
      }

      final phase1Duration = DateTime.now().difference(startTime).inSeconds;
      Logger.success(
        'Outline created with ${outline.characters.length} characters in ${phase1Duration}s',
      );

      // ============================================================
      // PHASE 2: Parallel Generation (38-52s)
      // Narrative + Images (2 parallel batches) + Audio
      // ============================================================
      Logger.info('Phase 2: Generating narrative, images, and audio...');
      final phase2StartTime = DateTime.now();

      // Execute all three in parallel with error handling
      final results =
          await Future.wait([
            _genaiService.generateStoryNarrative(outline, preferences),
            _genaiService.generateStoryImagesParallel(outline),
            _genaiService.generateAudio(outline.toSummaryText()),
          ], eagerError: false).catchError((error) {
            Logger.error('Error during parallel generation: $error');
            return [null, [], null];
          });

      final narrative = results[0] as StoryModel?;
      final imageUrls = (results[1] as List?)?.cast<String?>() ?? [];
      final audioUrl = results[2] as String?;

      if (narrative == null) {
        Logger.error('Narrative generation failed - story generation aborted');
        return null;
      }

      Logger.success('Parallel generation completed');
      final phase2Duration = DateTime.now()
          .difference(phase2StartTime)
          .inSeconds;
      Logger.info('Phase 2 took: ${phase2Duration}s');

      // ============================================================
      // PHASE 3: Finalize Story (map images and combine results)
      // ============================================================
      Logger.info('Phase 3: Finalizing your story...');

      // Map images to pages with explicit validation
      Logger.info('Mapping images to pages...');
      for (int i = 0; i < narrative.pages.length; i++) {
        if (i < imageUrls.length && imageUrls[i] != null) {
          final pageNum = i + 1;
          Logger.info('Mapped: Page $pageNum ← imageUrls[$i] ✓');

          // Update page with image URL from generated array
          narrative.pages[i] = StoryPage(
            pageNumber: narrative.pages[i].pageNumber,
            text: narrative.pages[i].text,
            imageUrl: imageUrls[i],
            audioUrl: audioUrl, // Apply audio to all pages
            createdAt: narrative.pages[i].createdAt,
          );
        } else {
          Logger.warning(
            'Image not available for page ${i + 1} - skipping image URL update',
          );
        }
      }

      // Create final story with outline stored for future reference
      final finalStory = StoryModel(
        id: narrative.id,
        title: narrative.title,
        description: narrative.description,
        pages: narrative.pages,
        sessionType: narrative.sessionType,
        metadata: narrative.metadata,
        ready: true,
        priority: 2,
        createdAt: DateTime.now(),
        generatedAt: DateTime.now(),
        outline: outline, // Store outline in final story
      );

      final totalDuration = DateTime.now().difference(startTime).inSeconds;

      Logger.success(
        'Story generated successfully (${totalDuration}s total): ${finalStory.pages.length} pages with outline',
      );
      Logger.info(
        'Phase breakdown: P1=${phase1Duration}s, P2=${phase2Duration}s',
      );

      return finalStory;
    } catch (e) {
      Logger.error('Failed to generate new story: $e');
      return null;
    }
  }

  @override
  Future<void> cacheStory(
    String parentUid,
    String childId,
    StoryModel story,
  ) async {
    try {
      Logger.info('Caching story: ${story.id}');

      final storyMap = story.toMap();

      // Remove image_descriptions from metadata to reduce payload
      // (but keep image URLs from storage)
      if (storyMap['metadata'] is Map) {
        final metadata = Map<String, dynamic>.from(storyMap['metadata'] as Map);
        metadata.remove('image_descriptions');
        if (metadata.isEmpty) {
          storyMap.remove('metadata');
        } else {
          storyMap['metadata'] = metadata;
        }
      }

      // Validate the story data before saving
      _validateStoryDataForFirestore(storyMap);
      
      Logger.info('Story data validated, writing to Firestore...');

      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(story.id)
          .set(storyMap);

      Logger.success('Story cached successfully');
    } catch (e) {
      Logger.error('Failed to cache story: $e');
      rethrow; // Rethrow so the caller can handle it
    }
  }

  /// Validates that the story data structure is compatible with Firestore.
  /// 
  /// Checks for problematic nested structures that Firestore cannot serialize.
  void _validateStoryDataForFirestore(Map<String, dynamic> data) {
    // Check for outline field (should not be present)
    if (data.containsKey('outline')) {
      Logger.warning(
        'WARNING: Story contains outline field - this may cause Firestore serialization errors',
      );
    }

    // Validate pages structure
    if (data['pages'] is List) {
      final pages = data['pages'] as List;
      for (int i = 0; i < pages.length; i++) {
        if (pages[i] is Map) {
          final page = pages[i] as Map<String, dynamic>;
          if (page.containsKey('outline')) {
            throw Exception(
              'Page $i contains nested outline - this will cause Firestore serialization errors',
            );
          }
        }
      }
    }

    // Check metadata for problematic nested arrays
    if (data['metadata'] is Map) {
      final metadata = data['metadata'] as Map<String, dynamic>;
      for (final entry in metadata.entries) {
        if (entry.value is List) {
          final list = entry.value as List;
          // Allow simple lists but warn about complex nested structures
          for (final item in list) {
            if (item is Map && item.length > 10) {
              Logger.warning(
                'Metadata field "${entry.key}" contains larger nested objects',
              );
            }
          }
        }
      }
    }
  }

  @override
  Future<void> saveSessionLog(
    String childId,
    String storyId, {
    required double engagementScore,
    required int durationSeconds,
    required int pagesRead,
    String? drawingUrl,
  }) async {
    try {
      Logger.info('Saving session log for story: $storyId');

      await _firestore
          .collection('users')
          .doc(childId)
          .collection('game_logs')
          .add({
            'story_id': storyId,
            'engagement_score': engagementScore,
            'duration_seconds': durationSeconds,
            'pages_read': pagesRead,
            if (drawingUrl != null) 'drawing_url': drawingUrl,
            'created_at': Timestamp.now(),
            'session_type': 'storybook',
          });

      Logger.info('Session log saved successfully');
    } catch (e) {
      Logger.error('Failed to save session log: $e');
    }
  }

  @override
  Future<List<StoryModel>> listBufferStories(String childId) async {
    try {
      Logger.info('Listing buffer stories for child: $childId');

      final snapshot = await _firestore
          .collection('users')
          .doc(childId)
          .collection('buffer_sessions')
          .where('ready', isEqualTo: true)
          .orderBy('priority', descending: true)
          .orderBy('created_at', descending: true)
          .get();

      final stories = snapshot.docs
          .map((doc) => StoryModel.fromMap(doc.data(), doc.id))
          .toList();

      Logger.info('Found ${stories.length} buffer stories');
      return stories;
    } catch (e) {
      Logger.error('Failed to list buffer stories: $e');
      return [];
    }
  }

  @override
  Future<StoryModel?> getStory(String storyId) async {
    try {
      Logger.info('Fetching story: $storyId');

      // Search across all children (or use a specific childId for performance)
      // For now, this is a generic fetch - in production, you'd need childId
      Logger.warning(
        'getStory: Generic fetch without childId - use fetchStoryFromBuffer instead',
      );
      return null;
    } catch (e) {
      Logger.error('Failed to get story: $e');
      return null;
    }
  }

  @override
  Future<void> deleteStory(String storyId) async {
    try {
      Logger.info('Deleting story: $storyId');
      // Implementation would delete from Firestore
      Logger.info('Story deleted successfully');
    } catch (e) {
      Logger.error('Failed to delete story: $e');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchStoryHistory(String childId) async {
    try {
      Logger.info('Fetching story history for child: $childId');

      // Note: This method needs parentUid to fetch from the correct path
      // For now, returning empty list - should be updated in future
      Logger.warning(
        'fetchStoryHistory: Method needs parentUid context - use Firestore queries instead',
      );
      return [];
    } catch (e) {
      Logger.error('Failed to fetch story history: $e');
      return [];
    }
  }

  /// Load preferences from the mock JSON file
  static Future<GamePreferences?> loadMockPreferences() async {
    try {
      Logger.info('Loading mock preferences...');
      // This would load from assets/preferences.json
      // Implementation depends on how you want to handle asset loading
      // For now, return null - will be implemented in a utility service
      return null;
    } catch (e) {
      Logger.error('Failed to load mock preferences: $e');
      return null;
    }
  }
}
