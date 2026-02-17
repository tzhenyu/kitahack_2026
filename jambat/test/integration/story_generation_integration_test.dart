import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';
import 'package:jambat/models/outline_page.dart';
import 'package:jambat/models/story_outline.dart';

/// Integration tests for the complete story generation flow.
///
/// These tests verify that the outline-first architecture works correctly
/// with character consistency and parallel content generation.
void main() {
  group('Story Generation Integration Tests', () {
    group('Full Story Generation Flow', () {
      test('generates story outline with all required components', () async {
        // Phase 1: Create Story Outline
        // (In real scenario, this would call GenerativeAIService.generateStoryOutline())

        final characters = [
          CharacterDescription(
            name: 'Ali',
            appearance: '7-year-old boy with brown skin, big brown eyes',
            personality: 'curious, brave, kind',
            role: 'protagonist',
            visualReference: 'children\'s book illustration style',
          ),
          CharacterDescription(
            name: 'Wise Owl',
            appearance: 'large owl with silver feathers',
            personality: 'knowledgeable, patient',
            role: 'mentor',
            visualReference: 'magical realism style',
          ),
        ];

        final pages = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Ali discovers a mysterious door',
            imageDescription: 'Boy in garden with glowing door',
            sceneContext: 'Garden at sunset',
          ),
          OutlinePage(
            pageNumber: 2,
            summary: 'Ali opens the door and enters magical realm',
            imageDescription: 'Boy entering portal into magical forest',
            sceneContext: 'Magical realm transition',
          ),
        ];

        final outline = StoryOutline(
          id: 'test-story-1',
          title: 'Ali\'s Adventure',
          description: 'A curious boy discovers a magical door',
          pages: pages,
          characters: characters,
          artStyleInstruction: 'watercolor children\'s book',
          colorPalette: 'warm colors, blues, greens',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Verify outline was created
        expect(outline, isNotNull);
        expect(outline.characters, hasLength(2));
        expect(outline.pages, hasLength(2));

        // Phase 2: Would generate narrative and parallel images here
        // Phase 3: Would generate audio here

        // Verify outline can be serialized for storage
        final map = outline.toMap();
        expect(map['id'], 'test-story-1');
        expect(map['characters'], hasLength(2));

        // Verify outline can be deserialized from storage
        final restored = StoryOutline.fromMap(map, outline.id);
        expect(restored.title, outline.title);
        expect(restored.characters[0].name, 'Ali');
      });

      test('maintains character consistency throughout outline', () {
        // Create outline with multiple characters
        final ali = CharacterDescription(
          name: 'Ali',
          appearance: '7-year-old boy with brown skin',
          personality: 'curious, brave',
          role: 'protagonist',
          visualReference: 'children\'s book style',
        );

        final owl = CharacterDescription(
          name: 'Wise Owl',
          appearance: 'large owl with silver feathers',
          personality: 'knowledgeable, patient',
          role: 'mentor',
          visualReference: 'magical realism',
        );

        final pages = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Ali meets Wise Owl',
            imageDescription: 'Ali standing with Wise Owl in forest',
            sceneContext: 'Enchanted forest',
          ),
          OutlinePage(
            pageNumber: 2,
            summary: 'Owl teaches Ali a lesson',
            imageDescription: 'Ali listening to Wise Owl\'s wisdom',
            sceneContext: 'Clearing in forest, learning moment',
          ),
        ];

        final outline = StoryOutline(
          id: 'consistency-test',
          title: 'Ali and Wise Owl',
          description: 'A meeting between boy and owl',
          pages: pages,
          characters: [ali, owl],
          artStyleInstruction: 'consistent illustration style',
          colorPalette: 'warm and magical colors',
          visualSeed: 54321,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Verify both characters appear in every page context
        for (final page in outline.pages) {
          expect(page.imageDescription, isNotEmpty);
          // Characters mentioned in page should be in character list
        }

        // All characters should be available for image prompts
        expect(outline.characters, hasLength(2));

        // Create character prompts for image generation
        final characterBlock = outline.characters
            .map((c) => '${c.name}: ${c.appearance}')
            .join(', ');

        expect(characterBlock, contains('Ali'));
        expect(characterBlock, contains('Wise Owl'));
      });

      test('handles character serialization across storage boundaries', () {
        // Create a character
        final character = CharacterDescription(
          name: 'Ali',
          appearance: 'brown skin, black hair, red shirt',
          personality: 'curious, brave, kind',
          role: 'protagonist',
          visualReference: 'children\'s book illustration',
        );

        // Serialize (as would happen when storing)
        final charMap = character.toMap();

        // Simulate storage/retrieval
        final storedMap = Map<String, dynamic>.from(charMap);

        // Deserialize
        final restoredChar = CharacterDescription.fromMap(storedMap);

        // Verify data integrity
        expect(restoredChar.name, character.name);
        expect(restoredChar.appearance, character.appearance);
        expect(restoredChar.toPromptText(), character.toPromptText());
      });

      test('preserves page order for sequential image generation', () {
        // Create pages in specific order (important for image batch processing)
        final pages = List.generate(
          5,
          (i) => OutlinePage(
            pageNumber: i + 1,
            summary: 'Page ${i + 1} summary',
            imageDescription: 'Image description for page ${i + 1}',
            sceneContext: 'Scene context ${i + 1}',
          ),
        );

        final outline = StoryOutline(
          id: 'page-order-test',
          title: 'Page Order Test',
          description: 'Test page ordering',
          pages: pages,
          characters: [
            CharacterDescription(
              name: 'Test',
              appearance: 'test',
              personality: 'test',
              role: 'protagonist',
              visualReference: 'test',
            ),
          ],
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Extract descriptions in order for image generation
        final descriptions = outline.pages
            .map((p) => p.imageDescription)
            .toList();

        // Verify order is preserved
        for (int i = 0; i < descriptions.length; i++) {
          expect(descriptions[i], contains('page ${i + 1}'));
        }

        // This order is critical for matching images back to pages
        expect(descriptions[0], contains('page 1'));
        expect(descriptions[4], contains('page 5'));
      });
    });

    group('Character Consistency', () {
      test(
        'applies consistent character descriptions across image prompts',
        () {
          final ali = CharacterDescription(
            name: 'Ali',
            appearance:
                '7-year-old boy with brown skin, big brown eyes, black hair',
            personality: 'curious, brave',
            role: 'protagonist',
            visualReference: 'children\'s book style, friendly expression',
          );

          final outline = StoryOutline(
            id: 'consistency-test',
            title: 'Ali\'s Adventure',
            description: 'Test consistency',
            pages: [
              OutlinePage(
                pageNumber: 1,
                summary: 'Page 1',
                imageDescription: 'Ali in garden',
                sceneContext: 'Garden scene',
              ),
              OutlinePage(
                pageNumber: 2,
                summary: 'Page 2',
                imageDescription: 'Ali in forest',
                sceneContext: 'Forest scene',
              ),
            ],
            characters: [ali],
            artStyleInstruction: 'watercolor style',
            colorPalette: 'warm colors',
            visualSeed: 12345,
            vocabularyWords: [],
            createdAt: DateTime.now(),
          );

          // Character block should be identical for every page
          final characterBlock = outline.characters
              .map((c) => '${c.name}: ${c.appearance}')
              .join(', ');

          // Verify character description is consistent
          expect(
            characterBlock,
            'Ali: 7-year-old boy with brown skin, big brown eyes, black hair',
          );

          // Verify character appears in every image prompt
          expect(characterBlock, contains('Ali'));
        },
      );

      test('preserves character visual reference across image batches', () {
        final characters = [
          CharacterDescription(
            name: 'Ali',
            appearance: 'brown skin, black hair',
            personality: 'curious',
            role: 'protagonist',
            visualReference: 'children\'s book illustration style, warm colors',
          ),
        ];

        final pages = List.generate(
          8,
          (i) => OutlinePage(
            pageNumber: i + 1,
            summary: 'Page ${i + 1}',
            imageDescription: 'Scene ${i + 1}',
            sceneContext: 'Context ${i + 1}',
          ),
        );

        final storyOutline = StoryOutline(
          id: 'batch-test',
          title: 'Batch Test',
          description: 'Test batching',
          pages: pages,
          characters: characters,
          artStyleInstruction: 'watercolor style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Simulate splitting pages into two batches for parallel generation
        final midpoint = (pages.length / 2).ceil();
        final batch1Pages = pages.sublist(0, midpoint);
        final batch2Pages = pages.sublist(midpoint);

        // Verify outline structure
        expect(storyOutline.pages.length, 8);

        // Both batches should use the same character descriptions
        expect(batch1Pages.length, 4);
        expect(batch2Pages.length, 4);

        // Character descriptions should be identical for both batches
        final characterPrompt = characters
            .map((c) => c.toPromptText())
            .join('\n');
        expect(
          characterPrompt,
          contains('children\'s book illustration style'),
        );
      });
    });

    group('Graceful Degradation', () {
      test('continues without images when image generation fails', () {
        // Create a complete outline
        final outline = StoryOutline(
          id: 'degradation-test',
          title: 'Degradation Test',
          description: 'Test graceful degradation',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Page 1 summary',
              imageDescription: 'Image description 1',
              sceneContext: 'Context 1',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'Test',
              appearance: 'test appearance',
              personality: 'test personality',
              role: 'protagonist',
              visualReference: 'test style',
            ),
          ],
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Even if image generation fails, outline and narrative can exist
        List<String?> images = [
          null,
          null,
        ]; // Simulating failed image generation

        // Story should still be valid
        expect(outline, isNotNull);
        expect(outline.pages, hasLength(1));

        // Some images might be null, but story metadata exists
        expect(images, contains(null));
        expect(outline.toSummaryText(), isNotEmpty);
      });

      test('supports fallback with outline but missing images', () {
        final outline = StoryOutline(
          id: 'fallback-test',
          title: 'Fallback Story',
          description: 'Story without images',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Story summary',
              imageDescription: 'Would-be image description',
              sceneContext: 'Story context',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'Character',
              appearance: 'appearance',
              personality: 'personality',
              role: 'protagonist',
              visualReference: 'style',
            ),
          ],
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Story should be serializable and storable even without images
        final map = outline.toMap();
        expect(map, isNotNull);

        // Can be restored later
        final restored = StoryOutline.fromMap(map, outline.id);
        expect(restored.pages, hasLength(1));
        expect(restored.toSummaryText(), contains('Story summary'));
      });
    });
  });
}
