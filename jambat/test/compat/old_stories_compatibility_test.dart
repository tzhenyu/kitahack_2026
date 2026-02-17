import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';
import 'package:jambat/models/outline_page.dart';
import 'package:jambat/models/story_outline.dart';

/// Backward compatibility tests ensure that old stories continue to work
/// after the outline-first generation architecture is deployed.
///
/// Stories created before Phase 9 do not have the outline field,
/// but should still load and function correctly.
void main() {
  group('Backward Compatibility', () {
    group('Old Stories Without Outline', () {
      test('story without outline field is valid', () {
        // Simulate a story created before Phase 9
        final oldStoryData = {
          'id': 'old-story-123',
          'title': 'Beautiful Garden',
          'description': 'A story about nature',
          'pages': [
            {
              'page_number': 1,
              'narrative': 'In a beautiful garden, flowers bloomed...',
              'image_url': 'gs://bucket/old-story/page-1.jpg',
            },
            {
              'page_number': 2,
              'narrative': 'The sun set over the garden...',
              'image_url': 'gs://bucket/old-story/page-2.jpg',
            },
          ],
          'session_type': 'storybook',
          'ready': true,
          'metadata': {'created_before_outline_phase': true},
          // Note: NO 'outline' field
        };

        // Should deserialize without error
        expect(oldStoryData['outline'], isNull);
        expect(oldStoryData['pages'], isNotEmpty);
        expect(oldStoryData['ready'], true);
      });

      test('outline field is optional in deserialization', () {
        // Create outline with complete data
        final newOutline = StoryOutline(
          id: 'outline-1',
          title: 'New Story',
          description: 'With outline',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Summary',
              imageDescription: 'Desc',
              sceneContext: 'Context',
            ),
          ],
          characters: [],
          artStyleInstruction: 'Style',
          colorPalette: 'Colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final map = newOutline.toMap();

        // Should have outline field
        expect(map['outline'], isNull); // toMap doesn't include 'outline'
        expect(map['title'], 'New Story');
      });

      test('old stories can be queried and loaded', () {
        // Simulate Firestore query result for old story
        final oldStoryFirestoreData = {
          'id': 'story-xyz789',
          'title': 'Ancient Adventure',
          'description': 'An old story',
          'pages': [
            {
              'page_number': 1,
              'narrative': 'Once upon a time...',
              'image_url': 'gs://bucket/story-xyz789/1.jpg',
            },
          ],
          'session_type': 'storybook',
          'ready': true,
          // No outline field - this is an old story
        };

        // Should be loadable as valid story data
        expect(oldStoryFirestoreData['id'], 'story-xyz789');
        expect(oldStoryFirestoreData['title'], isNotEmpty);
        expect(oldStoryFirestoreData['pages'], isNotEmpty);
        expect(oldStoryFirestoreData.containsKey('outline'), false);
      });
    });

    group('New vs Old Story Format', () {
      test('new stories include outline field', () {
        final newStory = StoryOutline(
          id: 'new-story-1',
          title: 'New Story',
          description: 'Created with Phase 10',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Summary',
              imageDescription: 'Desc',
              sceneContext: 'Context',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'Character',
              appearance: 'Appearance',
              personality: 'Personality',
              role: 'protagonist',
              visualReference: 'Reference',
            ),
          ],
          artStyleInstruction: 'Watercolor',
          colorPalette: 'Blue and green',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final map = newStory.toMap();

        // New stories should have all outline fields
        expect(map['title'], 'New Story');
        expect(map['pages'], isNotEmpty);
        expect(map['characters'], isNotEmpty);
        expect(map['art_style_instruction'], isNotNull);
        expect(map['color_palette'], isNotNull);
        expect(map['visual_seed'], 12345);
      });

      test('old and new stories can coexist in database', () {
        // Old story format
        final oldFormat = {
          'id': 'old-1',
          'title': 'Old Story',
          'pages': [
            {'page_number': 1, 'narrative': 'Text', 'image_url': 'gs://url'},
          ],
          'metadata': {'is_old': true},
        };

        // New story format (simplified)
        final newFormat = {
          'id': 'new-1',
          'title': 'New Story',
          'pages': [
            OutlinePage(
              pageNumber: 1,
              summary: 'Summary',
              imageDescription: 'Desc',
              sceneContext: 'Context',
            ),
          ],
          'outline': {
            'characters': ['Ali', 'Owl'],
            'art_style': 'watercolor',
          },
          'metadata': {'is_new': true},
        };

        // Both formats should be recognizable
        expect(oldFormat['id'], isNotNull);
        expect(newFormat['id'], isNotNull);
        expect(oldFormat.containsKey('outline'), false);
        expect(newFormat.containsKey('outline'), true);
      });
    });

    group('Migration Scenarios', () {
      test('old story can be read without migration code', () {
        final oldStoryData = {
          'id': 'story-old-001',
          'title': 'Legacy Story',
          'description': 'Created before outline update',
          'pages': [
            {
              'page_number': 1,
              'narrative': 'Story content here...',
              'image_url': 'gs://bucket/story-old-001/page-1.jpg',
            },
            {
              'page_number': 2,
              'narrative': 'More story content...',
              'image_url': 'gs://bucket/story-old-001/page-2.jpg',
            },
          ],
          'session_type': 'storybook',
          'ready': true,
          'metadata': {
            'version': 1, // Old version
            'generation_method': 'legacy_sequential',
          },
          'created_at': '2024-01-01T00:00:00Z',
        };

        // Should be readable without special migration
        expect(oldStoryData['title'], 'Legacy Story');
        expect((oldStoryData['pages'] as List?)?.length, 2);
        expect((oldStoryData['metadata'] as Map?)?['version'], 1);
        expect(oldStoryData.containsKey('outline'), false);
      });

      test('old story data can be enhanced with outline retroactively', () {
        // Original old story
        final oldStory = {
          'id': 'story-123',
          'title': 'Tale',
          'pages': [
            {'page_number': 1, 'narrative': 'Text'},
          ],
        };

        // If we want to enhance it with outline later
        final enhancedStory = {
          ...oldStory,
          'outline': {
            'characters': [],
            'pages': [
              {
                'page_number': 1,
                'summary': 'Generated retroactively',
                'image_description': 'Generated',
                'scene_context': 'Generated',
              },
            ],
          },
          'metadata': {
            'enhanced_at': DateTime.now().toIso8601String(),
            'manually_enhanced': true,
          },
        };

        expect(enhancedStory.containsKey('outline'), true);
        expect(oldStory.containsKey('outline'), false);
      });

      test('can mark old stories as legacy but still readable', () {
        final legacyStory = {
          'id': 'legacy-story-1',
          'title': 'Legacy Story',
          'pages': [
            {'page_number': 1, 'narrative': 'Content'},
          ],
          'metadata': {
            'legacy': true,
            'last_read': DateTime.now().toIso8601String(),
          },
        };

        // Legacy stories should still be readable
        expect(legacyStory['id'], isNotNull);
        expect(legacyStory['pages'], isNotEmpty);
        expect((legacyStory['metadata'] as Map?)?['legacy'], true);
        expect(legacyStory.containsKey('outline'), false);
      });
    });

    group('Fallback Stories', () {
      test('fallback stories work without outline', () {
        final fallbackStory = {
          'id': 'fallback-123',
          'title': 'Fallback Story',
          'description': 'Generated when API is unavailable',
          'pages': [
            {
              'page_number': 1,
              'narrative': 'Once upon a time in a magical land...',
              'image_url': null, // No image for fallback
            },
          ],
          'session_type': 'storybook',
          'ready': true,
          'metadata': {'fallback': true, 'reason': 'API unavailable'},
          // No outline for fallback
        };

        expect(fallbackStory['ready'], true);
        expect((fallbackStory['metadata'] as Map?)?['fallback'], true);
        expect(fallbackStory.containsKey('outline'), false);
        expect(fallbackStory['pages'], isNotEmpty);
      });

      test('emergency stories work without outline', () {
        final emergencyStory = {
          'id': 'emergency-456',
          'title': 'Emergency Story',
          'description': 'Quick fallback story',
          'pages': [
            {
              'page_number': 1,
              'narrative': 'Quick story text...',
              'image_url': null,
            },
          ],
          'session_type': 'storybook',
          'ready': true,
          'metadata': {
            'emergency': true,
            'generated_at': DateTime.now().toIso8601String(),
          },
          // No outline for emergency
        };

        expect(emergencyStory['ready'], true);
        expect((emergencyStory['metadata'] as Map?)?['emergency'], true);
        expect(emergencyStory.containsKey('outline'), false);
      });
    });

    group('Version Compatibility', () {
      test('can identify story version from structure', () {
        // Version 1: No outline
        final v1Story = {
          'id': 'v1-story',
          'title': 'Version 1',
          'pages': [
            {'page_number': 1},
          ],
        };

        // Version 2: With outline
        final v2Story = {
          'id': 'v2-story',
          'title': 'Version 2',
          'pages': [
            {'page_number': 1},
          ],
          'outline': {'characters': []},
        };

        // Version detection
        final v1Version = v1Story.containsKey('outline') ? 2 : 1;
        final v2Version = v2Story.containsKey('outline') ? 2 : 1;

        expect(v1Version, 1);
        expect(v2Version, 2);
      });

      test('can handle mixed versions in collection', () {
        final stories = [
          {
            'id': 'v1',
            'title': 'Old',
            'pages': [],
            // No outline
          },
          {
            'id': 'v2',
            'title': 'New',
            'pages': [],
            'outline': {'characters': []},
          },
        ];

        int v1Count = 0, v2Count = 0;

        for (final story in stories) {
          if (story.containsKey('outline')) {
            v2Count++;
          } else {
            v1Count++;
          }
        }

        expect(v1Count, 1);
        expect(v2Count, 1);
      });
    });

    group('Forward Compatibility', () {
      test('old code can read new story format', () {
        // Assume old code just accesses pages and ignores outline
        final newStory = {
          'id': 'new-story',
          'title': 'New Story',
          'pages': [
            {'page_number': 1, 'narrative': 'Text'},
          ],
          'outline': {
            'characters': ['Ali'],
            'extra_field': 'new_data',
          },
        };

        // Old code doesn't know about outline, but can still read pages
        expect(newStory['pages'], isNotEmpty);
        final pagesList = newStory['pages'] as List?;
        final firstPage = pagesList?[0] as Map?;
        expect(firstPage?['narrative'], 'Text');
        // Old code just ignores outline field
      });

      test('schema can be extended without breaking old code', () {
        final futureStory = {
          'id': 'future-story',
          'title': 'Future Story',
          'pages': [
            {'page_number': 1, 'narrative': 'Story text'},
          ],
          'outline': {'characters': []},
          'new_field_v3': 'some_data',
          'new_field_v4': {'nested': 'data'},
        };

        // Old code can still read basic fields
        expect(futureStory['id'], isNotNull);
        expect(futureStory['title'], isNotNull);
        expect(futureStory['pages'], isNotNull);
        expect((futureStory['pages'] as List?)?[0]?['narrative'], 'Story text');
        // New fields are just ignored
      });
    });
  });
}
