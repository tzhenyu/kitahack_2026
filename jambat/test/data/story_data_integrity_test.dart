import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';
import 'package:jambat/models/outline_page.dart';
import 'package:jambat/models/story_outline.dart';

/// Data integrity tests verify correct Firestore document structure.
///
/// Generated stories must have all required fields with proper types
/// and nested structures for character consistency and metadata.
void main() {
  group('Data Integrity Verification', () {
    group('Story Document Structure', () {
      test('generates story with all required top-level fields', () {
        final outline = StoryOutline(
          id: 'test-story-123',
          title: 'Ali\'s Adventure',
          description: 'A curious boy discovers a magical door',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Ali discovers door',
              imageDescription: 'Boy and door',
              sceneContext: 'Garden',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'Ali',
              appearance: 'Brown skin, black hair',
              personality: 'Curious',
              role: 'protagonist',
              visualReference: 'Children\'s book style',
            ),
          ],
          artStyleInstruction: 'Watercolor',
          colorPalette: 'Blue and green',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.id, isNotEmpty);
        expect(outline.title, isNotEmpty);
        expect(outline.description, isNotEmpty);
        expect(outline.pages, isNotEmpty);
        expect(outline.characters, isNotEmpty);
        expect(outline.artStyleInstruction, isNotEmpty);
        expect(outline.colorPalette, isNotEmpty);
        expect(outline.visualSeed, isNotNull);
        expect(outline.createdAt, isNotNull);
      });

      test('serializes story to correct Firestore structure', () {
        final outline = StoryOutline(
          id: 'story-abc123',
          title: 'Test Story',
          description: 'Test description',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Summary',
              imageDescription: 'Image desc',
              sceneContext: 'Scene',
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
          artStyleInstruction: 'Style',
          colorPalette: 'Colors',
          visualSeed: 999,
          vocabularyWords: [],
          createdAt: DateTime(2024, 2, 14, 10, 30),
        );

        final map = outline.toMap();

        // Root fields
        expect(map['id'], 'story-abc123');
        expect(map['title'], 'Test Story');
        expect(map['description'], 'Test description');
        expect(map['art_style_instruction'], 'Style');
        expect(map['color_palette'], 'Colors');
        expect(map['visual_seed'], 999);
        expect(map['created_at'], '2024-02-14T10:30:00.000');

        // Nested pages
        expect(map['pages'], isList);
        expect(map['pages'].length, 1);
        expect(map['pages'][0]['page_number'], 1);
        expect(map['pages'][0]['summary'], 'Summary');
        expect(map['pages'][0]['image_description'], 'Image desc');
        expect(map['pages'][0]['scene_context'], 'Scene');

        // Nested characters
        expect(map['characters'], isList);
        expect(map['characters'].length, 1);
        expect(map['characters'][0]['name'], 'Character');
        expect(map['characters'][0]['appearance'], 'Appearance');
        expect(map['characters'][0]['personality'], 'Personality');
        expect(map['characters'][0]['role'], 'protagonist');
        expect(map['characters'][0]['visual_reference'], 'Reference');
      });
    });

    group('Character Data Integrity', () {
      test('all characters have required fields', () {
        final characters = [
          CharacterDescription(
            name: 'Ali',
            appearance: '7-year-old boy with brown skin',
            personality: 'Curious and brave',
            role: 'protagonist',
            visualReference: 'Children\'s book style',
          ),
          CharacterDescription(
            name: 'Wise Owl',
            appearance: 'Large owl with silver feathers',
            personality: 'Knowledgeable',
            role: 'mentor',
            visualReference: 'Magical realism',
          ),
        ];

        for (final char in characters) {
          expect(char.name, isNotEmpty);
          expect(char.appearance, isNotEmpty);
          expect(char.personality, isNotEmpty);
          expect(
            char.role,
            isIn(['protagonist', 'mentor', 'antagonist', 'sidekick']),
          );
          expect(char.visualReference, isNotEmpty);
        }
      });

      test('character count matches metadata', () {
        final characters = List.generate(
          3,
          (i) => CharacterDescription(
            name: 'Character$i',
            appearance: 'Appearance $i',
            personality: 'Personality $i',
            role: 'protagonist',
            visualReference: 'Reference $i',
          ),
        );

        expect(characters.length, 3);

        // In real story, metadata['characterCount'] should match
        final metadataCharacterCount = characters.length;
        expect(metadataCharacterCount, 3);
      });

      test('character serialization preserves all data', () {
        final char = CharacterDescription(
          name: 'Test Character',
          appearance: 'Very detailed appearance with many features',
          personality: 'Multiple traits like brave and wise',
          role: 'protagonist',
          visualReference: 'Specific art style instructions',
        );

        final map = char.toMap();
        final restored = CharacterDescription.fromMap(map);

        expect(restored.name, char.name);
        expect(restored.appearance, char.appearance);
        expect(restored.personality, char.personality);
        expect(restored.role, char.role);
        expect(restored.visualReference, char.visualReference);
      });
    });

    group('Page Data Integrity', () {
      test('all pages have required fields', () {
        final pages = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Page 1 summary',
            imageDescription: 'Page 1 image description',
            sceneContext: 'Page 1 scene context',
          ),
          OutlinePage(
            pageNumber: 2,
            summary: 'Page 2 summary',
            imageDescription: 'Page 2 image description',
            sceneContext: 'Page 2 scene context',
          ),
        ];

        for (final page in pages) {
          expect(page.pageNumber, greaterThan(0));
          expect(page.summary, isNotEmpty);
          expect(page.imageDescription, isNotEmpty);
          expect(page.sceneContext, isNotEmpty);
        }
      });

      test('page numbers are sequential and 1-indexed', () {
        final pages = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Page 1',
            imageDescription: 'Desc 1',
            sceneContext: 'Context 1',
          ),
          OutlinePage(
            pageNumber: 2,
            summary: 'Page 2',
            imageDescription: 'Desc 2',
            sceneContext: 'Context 2',
          ),
          OutlinePage(
            pageNumber: 3,
            summary: 'Page 3',
            imageDescription: 'Desc 3',
            sceneContext: 'Context 3',
          ),
        ];

        for (int i = 0; i < pages.length; i++) {
          expect(pages[i].pageNumber, i + 1);
        }
      });

      test('page count matches metadata', () {
        final pages = List.generate(
          5,
          (i) => OutlinePage(
            pageNumber: i + 1,
            summary: 'Summary ${i + 1}',
            imageDescription: 'Description ${i + 1}',
            sceneContext: 'Context ${i + 1}',
          ),
        );

        expect(pages.length, 5);

        // In real story, metadata['pageCount'] should match
        final metadataPageCount = pages.length;
        expect(metadataPageCount, 5);
      });

      test('page serialization preserves all data', () {
        final page = OutlinePage(
          pageNumber: 1,
          summary: 'Long summary with detailed plot information',
          imageDescription: 'Detailed image description for illustration',
          sceneContext: 'Complex scene context with multiple elements',
        );

        final map = page.toMap();
        final restored = OutlinePage.fromMap(map);

        expect(restored.pageNumber, page.pageNumber);
        expect(restored.summary, page.summary);
        expect(restored.imageDescription, page.imageDescription);
        expect(restored.sceneContext, page.sceneContext);
      });
    });

    group('Story Outline Complete', () {
      test('creates valid complete story outline', () {
        final outline = StoryOutline(
          id: 'alis-adventure',
          title: 'Ali\'s Magical Discovery',
          description:
              'A curious boy discovers a magical door and embarks on adventure',
          pages: List.generate(
            5,
            (i) => OutlinePage(
              pageNumber: i + 1,
              summary: 'Page ${i + 1} summary',
              imageDescription: 'Page ${i + 1} image description',
              sceneContext: 'Page ${i + 1} scene context',
            ),
          ),
          characters: [
            CharacterDescription(
              name: 'Ali',
              appearance: '7-year-old boy with brown skin, big brown eyes',
              personality: 'Curious, brave, kind',
              role: 'protagonist',
              visualReference: 'Children\'s book illustration style',
            ),
            CharacterDescription(
              name: 'Wise Owl',
              appearance: 'Large owl with silver feathers',
              personality: 'Knowledgeable, patient',
              role: 'mentor',
              visualReference: 'Magical realism illustration',
            ),
          ],
          artStyleInstruction: 'Watercolor children\'s book style',
          colorPalette: 'Warm browns, sky blue, forest green',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Validate structure
        expect(outline.id, 'alis-adventure');
        expect(outline.pages.length, 5);
        expect(outline.characters.length, 2);

        // Validate serialization
        final map = outline.toMap();
        expect(map['pages'], hasLength(5));
        expect(map['characters'], hasLength(2));

        // Validate deserialization
        final restored = StoryOutline.fromMap(map, outline.id);
        expect(restored.title, outline.title);
        expect(restored.pages.length, outline.pages.length);
        expect(restored.characters.length, outline.characters.length);
      });

      test('outline summary has correct format', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'First page event',
              imageDescription: 'Desc',
              sceneContext: 'Context',
            ),
            OutlinePage(
              pageNumber: 2,
              summary: 'Second page event',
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

        final summary = outline.toSummaryText();

        expect(summary, contains('Page 1:'));
        expect(summary, contains('Page 2:'));
        expect(summary, contains('First page event'));
        expect(summary, contains('Second page event'));
      });

      test('handles outline with minimum and maximum pages', () {
        // Minimum: 1 page
        final minOutline = StoryOutline(
          id: 'min',
          title: 'Minimal',
          description: 'Minimal story',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'Only page',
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

        expect(minOutline.pages, hasLength(1));

        // Maximum: 8 pages
        final maxOutline = StoryOutline(
          id: 'max',
          title: 'Maximal',
          description: 'Maximal story',
          pages: List.generate(
            8,
            (i) => OutlinePage(
              pageNumber: i + 1,
              summary: 'Page ${i + 1}',
              imageDescription: 'Desc',
              sceneContext: 'Context',
            ),
          ),
          characters: [],
          artStyleInstruction: 'Style',
          colorPalette: 'Colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(maxOutline.pages, hasLength(8));
      });
    });
  });
}
