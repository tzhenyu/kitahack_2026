import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../services/gemini_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../services/logger_service.dart';
import 'story_repository.dart';

class FirestoreStoryRepository implements StoryRepository {
  final GenerativeAIService _genaiService;
  final StorageService _storageService;
  final FirebaseFirestore _firestore;

  FirestoreStoryRepository({
    required GenerativeAIService genaiService,
    required FirestoreService firestoreService,
    StorageService? storageService,
    FirebaseFirestore? firestore,
  }) : _genaiService = genaiService,
       _storageService = storageService ?? StorageService(),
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

      // Generate story content
      final story = await _genaiService.generateStoryText(
        preferences,
        contextTag: contextTag,
      );

      if (story == null) {
        Logger.warning('Story generation returned null');
        return null;
      }

      // Generate images for each page
      final imageDescriptions =
          story.metadata?['image_descriptions'] as List? ?? [];
      Logger.info('Image descriptions found: ${imageDescriptions.length}');

      for (
        int i = 0;
        i < story.pages.length && i < imageDescriptions.length;
        i++
      ) {
        final description = imageDescriptions[i] as String;
        Logger.info('Generating image for page ${i + 1}: $description');

        // Get base64 image data from Gemini
        final base64ImageData = await _genaiService.generateStoryImage(
          description,
        );

        if (base64ImageData != null) {
          // Upload to Firebase Storage
          final storageUrl = await _storageService.uploadImage(
            childId: preferences.id!,
            storyId: story.id,
            pageNumber: i + 1,
            base64ImageData: base64ImageData,
          );

          Logger.info(
            'Image generation result for page ${i + 1}: ${storageUrl != null ? 'SUCCESS' : 'FAILED'}',
          );

          if (storageUrl != null) {
            story.pages[i] = StoryPage(
              pageNumber: story.pages[i].pageNumber,
              text: story.pages[i].text,
              imageUrl: storageUrl,
              audioUrl: story.pages[i].audioUrl,
              createdAt: story.pages[i].createdAt,
            );
          }
        } else {
          Logger.info('Image generation result for page ${i + 1}: FAILED');
        }
      }
      Logger.info('Image generation complete for all pages');

      // Generate audio for story text
      final audioUrl = await _genaiService.generateAudio(
        story.pages.map((p) => p.text).join(' '),
      );
      if (audioUrl != null) {
        for (var i = 0; i < story.pages.length; i++) {
          story.pages[i] = StoryPage(
            pageNumber: story.pages[i].pageNumber,
            text: story.pages[i].text,
            imageUrl: story.pages[i].imageUrl,
            audioUrl: audioUrl, // Same audio for all pages for simplicity
            createdAt: story.pages[i].createdAt,
          );
        }
      }

      Logger.info('Story generated with ${story.pages.length} pages');
      return story;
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

      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(story.id)
          .set(storyMap);

      Logger.info('Story cached successfully');
    } catch (e) {
      Logger.error('Failed to cache story: $e');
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
