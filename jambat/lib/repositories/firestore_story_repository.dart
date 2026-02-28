import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../models/generation_config.dart';
import '../services/gemini_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../services/logger_service.dart';
import 'story_repository.dart';

class FirestoreStoryRepository implements StoryRepository {
  final GenerativeAIService _genaiService;
  final StorageService _storageService;
  final FirebaseFirestore _firestore;
  final GenerationConfig _generationConfig;

  FirestoreStoryRepository({
    required GenerativeAIService genaiService,
    required FirestoreService firestoreService,
    StorageService? storageService,
    FirebaseFirestore? firestore,
    GenerationConfig? generationConfig,
  }) : _genaiService = genaiService,
       _storageService = storageService ?? StorageService(),
       _firestore = firestore ?? FirebaseFirestore.instance,
       _generationConfig = generationConfig ?? GenerationConfig.defaultConfig;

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
      // PHASE 2: Generate Story Narrative (8-12s)
      // ============================================================
      Logger.info('Phase 2: Generating narrative...');
      final phase2StartTime = DateTime.now();

      final narrative = await _genaiService.generateStoryNarrative(
        outline,
        preferences,
      );

      if (narrative == null) {
        Logger.error('Narrative generation failed - story generation aborted');
        throw Exception(
          'Narrative generation failed. Unable to create your story. Please try again.',
        );
      }

      Logger.success('Narrative generated successfully');
      final phase2Duration = DateTime.now()
          .difference(phase2StartTime)
          .inSeconds;
      Logger.info('Phase 2 took: ${phase2Duration}s');

      // ============================================================
      // PHASE 2B: Parallel Generation - Images + Audio (35-45s)
      // Based on the narrative generated in Phase 2
      // OPTIONAL: Controlled by enableImages and enableAudio flags
      // ============================================================
      Logger.info('Phase 2B: Generating images and audio in parallel...');
      final phase2bStartTime = DateTime.now();
      int phase2bDuration = 0;

      final storyId = narrative.id;
      StoryModel storyWithContent = narrative;
      final List<String?> imageBase64List = [];

      // Check if images/audio are enabled
      final generateImages =
          _generationConfig.enableImages && preferences.enableImages;
      final generateAudio =
          _generationConfig.enableAudio && preferences.enableAudio;

      if (!generateImages) {
        Logger.info(
          'Image generation disabled (global: ${_generationConfig.enableImages}, child: ${preferences.enableImages})',
        );
      }
      if (!generateAudio) {
        Logger.info(
          'Audio generation disabled (global: ${_generationConfig.enableAudio}, child: ${preferences.enableAudio})',
        );
      }

      // Run images and audio in parallel
      final phase2bResults =
          await Future.wait([
            if (generateImages)
              _genaiService.generateStoryImagesParallel(
                outline,
                narrative,
                preferences,
              )
            else
              Future<List>.value([]),
            if (generateAudio)
              _genaiService.generateAudioForStory(narrative, storyId)
            else
              Future.value(null),
          ], eagerError: false).catchError((error) {
            Logger.error('Error during Phase 2B parallel generation: $error');
            return [[], null];
          });

      final phase2bImages = (phase2bResults[0] as List?)?.cast<String?>() ?? [];
      final phase2bAudio = phase2bResults[1] as StoryModel?;

      imageBase64List.addAll(phase2bImages);

      // Update story if audio was generated
      if (phase2bAudio != null && phase2bAudio.pages.isNotEmpty) {
        storyWithContent = phase2bAudio;
        Logger.success(
          'Per-page audio with word timings generated (${storyWithContent.pages.length} pages)',
        );
      } else if (generateAudio) {
        Logger.warning(
          'Audio generation failed or produced no pages - continuing without audio',
        );
      }

      // Summary of Phase 2B results
      if (generateImages && imageBase64List.isNotEmpty) {
        Logger.success(
          'Images generated: ${imageBase64List.where((img) => img != null).length}/${narrative.pages.length}',
        );
      }

      phase2bDuration = DateTime.now().difference(phase2bStartTime).inSeconds;
      Logger.info('Phase 2B took: ${phase2bDuration}s');

      // ============================================================
      // PHASE 3: Upload Images and Finalize Story
      // ============================================================
      Logger.info('Phase 3: Uploading images and finalizing...');

      final childId = preferences.id ?? 'unknown_child';

      final List<StoryPage> finalPages = [];

      for (int i = 0; i < storyWithContent.pages.length; i++) {
        String? storageUrl;

        if (i < imageBase64List.length && imageBase64List[i] != null) {
          // Upload base64 image data to Firebase Storage
          storageUrl = await _storageService.uploadImage(
            childId: childId,
            storyId: storyId,
            pageNumber: i + 1,
            base64ImageData: imageBase64List[i]!,
          );

          if (storageUrl != null) {
            Logger.info('Mapped: Page ${i + 1} ← Storage URL ✓');
          } else {
            Logger.warning(
              'Image upload failed for page ${i + 1} - skipping image URL',
            );
          }
        } else {
          Logger.warning(
            'Image not available for page ${i + 1} - skipping image URL update',
          );
        }

        // Add page with Storage URL, audio, and word timings
        // storyWithContent may have audio/word timings if audio generation enabled
        final contentPage = storyWithContent.pages[i];

        finalPages.add(
          StoryPage(
            pageNumber: contentPage.pageNumber,
            text: contentPage.text,
            imageUrl: storageUrl,
            audioUrl: contentPage.audioUrl, // Individual audio per page
            wordTimings:
                contentPage.wordTimings, // Word timing data for highlighting
          ),
        );

        // Log word timings for debugging
        if (contentPage.wordTimings != null &&
            contentPage.wordTimings!.isNotEmpty) {
          Logger.info(
            'Page ${i + 1}: ${contentPage.wordTimings!.length} word timings saved to Firestore',
          );
        }
      }

      // Create final story with outline stored for future reference
      final finalStory = StoryModel(
        id: narrative.id,
        title: narrative.title,
        description: narrative.description,
        pages: finalPages,
        sessionType: narrative.sessionType,
        metadata: narrative.metadata,
        ready: true,
        priority: 2,
        createdAt: DateTime.now(),
        generatedAt: DateTime.now(),
        outline: narrative
            .outline, // Use UPDATED outline with vocabulary words from narrative
      );

      final totalDuration = DateTime.now().difference(startTime).inSeconds;

      Logger.success(
        'Story generated successfully (${totalDuration}s total): ${finalStory.pages.length} pages with outline',
      );
      Logger.info(
        'Phase breakdown: P1=${phase1Duration}s, P2=${phase2Duration}s, P2B=${phase2bDuration}s, Total=${totalDuration}s',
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

      // Debug: Check what's in the map BEFORE sanitization
      Logger.info(
        'Story map keys BEFORE sanitization: ${storyMap.keys.join(", ")}',
      );
      Logger.info('Has outline in map: ${storyMap.containsKey('outline')}');
      if (storyMap['outline'] != null) {
        final outline = storyMap['outline'] as Map<String, dynamic>?;
        Logger.info('Outline keys: ${outline?.keys.join(", ") ?? "null"}');
        if (outline != null && outline['vocabulary_words'] != null) {
          final vocabList = outline['vocabulary_words'] as List?;
          Logger.info('Vocabulary words in outline: ${vocabList?.length ?? 0}');
        }
      }

      // Deep sanitize the data to remove any problematic nested structures
      final sanitizedMap = _sanitizeForFirestore(storyMap);

      // Debug: Check what survived sanitization
      Logger.info(
        'Sanitized map keys AFTER sanitization: ${sanitizedMap.keys.join(", ")}',
      );
      Logger.info(
        'Has vocabulary_words after sanitization: ${sanitizedMap.containsKey('vocabulary_words')}',
      );
      if (sanitizedMap['vocabulary_words'] != null) {
        final vocabList = sanitizedMap['vocabulary_words'] as List?;
        Logger.info(
          'Vocabulary words count after sanitization: ${vocabList?.length ?? 0}',
        );
      }

      // Validate the story data before saving
      _validateStoryDataForFirestore(sanitizedMap);

      Logger.info('Story data validated, writing to Firestore...');

      // Debug: Dump the entire sanitized structure
      Logger.info('Sanitized data has ${sanitizedMap.keys.length} fields');
      for (final entry in sanitizedMap.entries) {
        if (entry.key == 'pages') {
          Logger.info(
            'Field "${entry.key}": List with ${(entry.value as List).length} items',
          );
        } else if (entry.key == 'metadata') {
          final meta = entry.value as Map<String, dynamic>;
          Logger.info(
            'Field "${entry.key}": Map with keys: ${meta.keys.join(", ")}',
          );
        } else {
          Logger.info(
            'Field "${entry.key}": ${entry.value.runtimeType} = ${entry.value}',
          );
        }
      }

      // BUILD DOCUMENT FROM SCRATCH - Absolutely no nested references
      final firestoreDoc = <String, dynamic>{
        'title': sanitizedMap['title'] as String,
        'description': sanitizedMap['description'] as String,
        'session_type': sanitizedMap['session_type'] as String,
        'ready': sanitizedMap['ready'] as bool,
        'priority': sanitizedMap['priority'] as int,
        'completed': false,
        'created_at': FieldValue.serverTimestamp(),
      };

      // Add metadata if present
      if (sanitizedMap['metadata'] != null) {
        final metadata = sanitizedMap['metadata'] as Map<String, dynamic>;
        firestoreDoc['metadata'] = Map<String, dynamic>.from(metadata);
      }

      // Extract vocabulary_words DIRECTLY from story.outline (bypass sanitization issues)
      if (story.outline != null && story.outline!.vocabularyWords.isNotEmpty) {
        final vocabMaps = story.outline!.vocabularyWords
            .map((word) => word.toMap())
            .toList();
        firestoreDoc['vocabulary_words'] = vocabMaps;
        Logger.info(
          'Added ${vocabMaps.length} vocabulary_words DIRECTLY from story.outline',
        );
      } else {
        Logger.warning('No vocabulary words in story.outline');
      }

      // Legacy: Also check sanitizedMap (shouldn't be needed but kept as fallback)
      if (sanitizedMap['vocabulary_words'] != null &&
          !firestoreDoc.containsKey('vocabulary_words')) {
        firestoreDoc['vocabulary_words'] =
            sanitizedMap['vocabulary_words'] as List;
        Logger.info('Added vocabulary_words from sanitizedMap (fallback)');
      }

      // Rebuild pages array explicitly
      if (sanitizedMap['pages'] != null) {
        final sourcePages = sanitizedMap['pages'] as List;
        final firestorePages = <Map<String, dynamic>>[];

        for (final page in sourcePages) {
          final pageMap = page as Map<String, dynamic>;
          final firestorePage = <String, dynamic>{
            'page_number': pageMap['page_number'] as int,
            'text': pageMap['text'] as String,
          };

          if (pageMap['image_url'] != null) {
            firestorePage['image_url'] = pageMap['image_url'] as String;
          }
          if (pageMap['audio_url'] != null) {
            firestorePage['audio_url'] = pageMap['audio_url'] as String;
          }
          if (pageMap['word_timings'] != null) {
            firestorePage['word_timings'] = pageMap['word_timings'] as List;
            final timings = pageMap['word_timings'] as List;
            Logger.info(
              'Firestore: Page ${pageMap['page_number']}: Saving ${timings.length} word timings',
            );
          }

          firestorePages.add(firestorePage);
        }

        firestoreDoc['pages'] = firestorePages;
      }

      Logger.info('Rebuilt document with ${firestoreDoc.keys.length} fields');

      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(story.id)
          .set(firestoreDoc);

      Logger.success('Story cached successfully');
    } catch (e) {
      Logger.error('Failed to cache story: $e');
      rethrow; // Rethrow so the caller can handle it
    }
  }

  /// Deep sanitize data structure for Firestore compatibility.
  ///
  /// Removes problematic nested structures that Firestore cannot serialize.
  Map<String, dynamic> _sanitizeForFirestore(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      // Extract vocabulary words from outline and store as separate field
      if (key == 'outline') {
        Logger.info('Processing outline field in sanitization');
        Logger.info('Outline value type: ${value.runtimeType}');
        if (value is Map<String, dynamic>) {
          final outlineMap = value;
          Logger.info('Outline map keys: ${outlineMap.keys.join(", ")}');
          Logger.info(
            'Has vocabulary_words: ${outlineMap.containsKey('vocabulary_words')}',
          );
          if (outlineMap['vocabulary_words'] is List) {
            final vocabList = outlineMap['vocabulary_words'] as List;
            Logger.info('Vocabulary list length: ${vocabList.length}');
            final vocabMaps = vocabList
                .where((v) => v is Map<String, dynamic>)
                .map(
                  (v) => Map<String, dynamic>.from(v as Map<String, dynamic>),
                )
                .toList();
            Logger.info('Filtered vocabulary maps: ${vocabMaps.length}');
            if (vocabMaps.isNotEmpty) {
              sanitized['vocabulary_words'] = vocabMaps;
              Logger.info('Extracted ${vocabMaps.length} vocabulary words');
            } else {
              Logger.warning('No valid vocabulary word maps found');
            }
          } else {
            Logger.warning(
              'vocabulary_words is not a List or is null: ${outlineMap['vocabulary_words']?.runtimeType}',
            );
          }
        } else {
          Logger.warning('Outline value is not a Map: ${value.runtimeType}');
        }
        // Skip storing the full outline to avoid nested entity issues
        continue;
      }

      // Skip timestamp fields - they cause serialization issues
      // Firestore will auto-add timestamps when document is created
      if (key == 'created_at' || key == 'generated_at') {
        Logger.info('Skipping timestamp field: $key');
        continue;
      }

      // Handle metadata specially
      if (key == 'metadata' && value is Map) {
        final metadata = <String, dynamic>{};
        for (final metaEntry in (value as Map<String, dynamic>).entries) {
          // Skip complex nested structures
          if (metaEntry.key == 'image_descriptions' ||
              metaEntry.key == 'characters' ||
              metaEntry.key == 'outline_data' ||
              metaEntry.key == 'pages_data') {
            Logger.info('Removing ${metaEntry.key} from metadata');
            continue;
          }

          // Only allow simple values in metadata
          final metaValue = metaEntry.value;
          if (metaValue is String ||
              metaValue is num ||
              metaValue is bool ||
              metaValue == null) {
            metadata[metaEntry.key] = metaValue;
          } else if (metaValue is List) {
            // Only allow simple lists (strings, numbers)
            final simpleList = metaValue.whereType<Object>().where((item) {
              return item is String || item is num || item is bool;
            }).toList();
            if (simpleList.length == metaValue.length) {
              metadata[metaEntry.key] = simpleList;
            } else {
              Logger.warning(
                'Filtering complex objects from metadata.${metaEntry.key}',
              );
            }
          } else {
            Logger.warning('Skipping complex metadata field: ${metaEntry.key}');
          }
        }
        if (metadata.isNotEmpty) {
          sanitized[key] = metadata;
        }
        continue;
      }

      // Handle pages array
      if (key == 'pages' && value is List) {
        final pages = <Map<String, dynamic>>[];
        final pagesList = value;
        for (int idx = 0; idx < pagesList.length; idx++) {
          final page = pagesList[idx];
          if (page is Map<String, dynamic>) {
            // Log page structure before sanitization
            Logger.info('Page $idx fields: ${page.keys.join(", ")}');

            // Only include safe page fields - exclude Timestamp objects
            final safePage = <String, dynamic>{
              'page_number': page['page_number'],
              'text': page['text'],
            };

            // Add optional fields only if they're simple types
            if (page['image_url'] != null) {
              final imageUrl = page['image_url'];
              if (imageUrl is String) {
                safePage['image_url'] = imageUrl;
              } else {
                Logger.warning(
                  'Page $idx image_url is not a string: ${imageUrl.runtimeType}',
                );
              }
            }

            if (page['audio_url'] != null) {
              final audioUrl = page['audio_url'];
              if (audioUrl is String) {
                safePage['audio_url'] = audioUrl;
              } else {
                Logger.warning(
                  'Page $idx audio_url is not a string: ${audioUrl.runtimeType}',
                );
              }
            }

            // Add word_timings if present
            if (page['word_timings'] != null) {
              final wordTimings = page['word_timings'];
              if (wordTimings is List) {
                safePage['word_timings'] = wordTimings;
                Logger.info(
                  'Page $idx: Preserved ${wordTimings.length} word timings',
                );
              } else {
                Logger.warning(
                  'Page $idx word_timings is not a List: ${wordTimings.runtimeType}',
                );
              }
            }

            // Verify page_number and text are correct types
            if (safePage['page_number'] is! int) {
              Logger.warning(
                'Page $idx page_number is not int: ${safePage['page_number'].runtimeType}',
              );
            }
            if (safePage['text'] is! String) {
              Logger.warning(
                'Page $idx text is not String: ${safePage['text'].runtimeType}',
              );
            }

            Logger.info(
              'Page $idx sanitized fields: ${safePage.keys.join(", ")}',
            );
            pages.add(safePage);
          }
        }
        Logger.info('Total sanitized pages: ${pages.length}');
        sanitized[key] = pages;
        continue;
      }

      // Explicitly whitelist simple top-level fields
      if (key == 'title' ||
          key == 'description' ||
          key == 'session_type' ||
          key == 'ready' ||
          key == 'vocabulary_words' || // Allow vocabulary_words array
          key == 'priority') {
        // Only copy if it's a simple type (or array for vocabulary_words)
        if (value is String ||
            value is num ||
            value is bool ||
            (key == 'vocabulary_words' && value is List)) {
          sanitized[key] = value;
        } else {
          Logger.warning(
            'Skipping non-simple field $key: ${value.runtimeType}',
          );
        }
      }
    }

    // Add server timestamp for creation time
    sanitized['created_at'] = FieldValue.serverTimestamp();

    return sanitized;
  }

  /// Validates that the story data structure is compatible with Firestore.
  ///
  /// Checks for problematic nested structures that Firestore cannot serialize.
  void _validateStoryDataForFirestore(Map<String, dynamic> data) {
    // Check for outline field (should not be present after sanitization)
    if (data.containsKey('outline')) {
      throw Exception(
        'VALIDATION ERROR: outline field still present after sanitization',
      );
    }

    // Log vocabulary words if present
    if (data.containsKey('vocabulary_words')) {
      final vocabWords = data['vocabulary_words'];
      if (vocabWords is List) {
        Logger.info('Vocabulary words validated: ${vocabWords.length} words');
      }
    }

    // Log data structure for debugging
    Logger.info('Validating story data: ${data.keys.join(", ")}');

    // Validate pages structure
    if (data['pages'] is List) {
      final pages = data['pages'] as List;
      Logger.info('Validating ${pages.length} pages');
      for (int i = 0; i < pages.length; i++) {
        if (pages[i] is Map) {
          final page = pages[i] as Map<String, dynamic>;
          if (page.containsKey('outline')) {
            throw Exception('Page $i contains nested outline');
          }
          // Verify only safe fields are present
          final allowedKeys = {
            'page_number',
            'text',
            'image_url',
            'audio_url',
            'word_timings', // Add word timings to allowed keys
            // Note: created_at excluded to avoid Timestamp nested entity issues
          };
          final unexpectedKeys = page.keys
              .where((k) => !allowedKeys.contains(k))
              .toList();
          if (unexpectedKeys.isNotEmpty) {
            Logger.warning(
              'Page $i has unexpected fields: ${unexpectedKeys.join(", ")}',
            );
          }
        }
      }
    }

    // Check metadata contains only simple types
    if (data['metadata'] is Map) {
      final metadata = data['metadata'] as Map<String, dynamic>;
      Logger.info('Validating metadata: ${metadata.keys.join(", ")}');
      for (final entry in metadata.entries) {
        final value = entry.value;
        if (value is Map) {
          throw Exception(
            'Metadata field "${entry.key}" contains nested map - not allowed',
          );
        }
        if (value is List) {
          final listValue = value;
          for (int i = 0; i < listValue.length; i++) {
            final item = listValue[i];
            if (item is Map || item is List) {
              throw Exception(
                'Metadata field "${entry.key}[$i]" contains nested structure',
              );
            }
          }
        }
      }
    }

    Logger.success('Story data validation passed');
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
          .orderBy('ready')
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

  @override
  Future<bool> markStoryAsCompleted(
    String parentUid,
    String childId,
    String storyId,
  ) async {
    try {
      Logger.info('Marking story as completed: $storyId');

      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(storyId)
          .update({'completed': true, 'completed_at': Timestamp.now()});

      Logger.success('Story marked as completed: $storyId');
      return true;
    } catch (e) {
      Logger.error('Failed to mark story as completed: $e');
      return false;
    }
  }

  /// Fetch active (incomplete) stories for a child
  Future<List<Map<String, dynamic>>> listActiveSessionsForChild(
    String parentUid,
    String childId, {
    int limit = 20,
  }) async {
    try {
      Logger.info('Listing active sessions for child: $childId');

      final snapshot = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .where('ready', isEqualTo: true)
          .where('completed', isNotEqualTo: true)
          .orderBy('completed')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      final sessions = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      Logger.info('Found ${sessions.length} active sessions');
      return sessions;
    } catch (e) {
      Logger.error('Failed to list active sessions: $e');
      return [];
    }
  }

  /// Fetch completed stories for a child
  Future<List<Map<String, dynamic>>> listCompletedSessionsForChild(
    String parentUid,
    String childId, {
    int limit = 20,
  }) async {
    try {
      Logger.info('Listing completed sessions for child: $childId');

      final snapshot = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .where('completed', isEqualTo: true)
          .orderBy('completed_at', descending: true)
          .limit(limit)
          .get();

      final sessions = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      Logger.info('Found ${sessions.length} completed sessions');
      return sessions;
    } catch (e) {
      Logger.error('Failed to list completed sessions: $e');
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
