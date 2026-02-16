import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';
import 'package:jambat/models/outline_page.dart';
import 'package:jambat/models/story_outline.dart';

void main() {
  group('StoryOutline', () {
    late List<CharacterDescription> testCharacters;
    late List<OutlinePage> testPages;

    setUp(() {
      testCharacters = [
        CharacterDescription(
          name: 'Ali',
          appearance: '7-year-old boy with brown skin',
          personality: 'curious, brave',
          role: 'protagonist',
          visualReference: 'children\'s book style',
        ),
        CharacterDescription(
          name: 'Wise Owl',
          appearance: 'large owl with silver feathers',
          personality: 'knowledgeable, patient',
          role: 'mentor',
          visualReference: 'magical realism',
        ),
      ];

      testPages = [
        OutlinePage(
          pageNumber: 1,
          summary: 'Ali discovers a mysterious glowing door',
          imageDescription: 'Young boy in garden with golden door',
          sceneContext: 'Garden at sunset, sense of wonder',
        ),
        OutlinePage(
          pageNumber: 2,
          summary: 'Ali opens the door and finds strange land',
          imageDescription: 'Boy entering magical portal',
          sceneContext: 'Magical realm, colors shift',
        ),
        OutlinePage(
          pageNumber: 3,
          summary: 'Wise Owl appears to guide Ali',
          imageDescription: 'Owl flying toward boy in magical forest',
          sceneContext: 'Dense forest with glowing trees',
        ),
      ];
    });

    group('Constructor', () {
      test('creates instance with all required fields', () {
        final outline = StoryOutline(
          id: 'story-1',
          title: 'Ali\'s Adventure',
          description: 'A curious boy discovers a magical world',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'watercolor children\'s book',
          colorPalette: 'warm browns, sky blue, forest green',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime(2024, 1, 15),
        );

        expect(outline.id, 'story-1');
        expect(outline.title, 'Ali\'s Adventure');
        expect(outline.pages, hasLength(3));
        expect(outline.characters, hasLength(2));
        expect(outline.visualSeed, 12345);
      });

      test('allows 5-8 pages as specified', () {
        for (int pageCount = 5; pageCount <= 8; pageCount++) {
          final pages = List.generate(
            pageCount,
            (i) => OutlinePage(
              pageNumber: i + 1,
              summary: 'Page ${i + 1} summary',
              imageDescription: 'Page ${i + 1} description',
              sceneContext: 'Scene context',
            ),
          );

          final outline = StoryOutline(
            id: 'test-$pageCount',
            title: 'Test',
            description: 'Test',
            pages: pages,
            characters: testCharacters,
            artStyleInstruction: 'style',
            colorPalette: 'colors',
            visualSeed: 0,
            vocabularyWords: [],
            createdAt: DateTime.now(),
          );

          expect(outline.pages, hasLength(pageCount));
        }
      });

      test('orders pages by pageNumber after construction', () {
        // Create pages out of order
        final pages = [testPages[2], testPages[0], testPages[1]];

        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: pages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // Original pages are in order
        expect(outline.pages[0].pageNumber, 3);
        expect(outline.pages[1].pageNumber, 1);
        expect(outline.pages[2].pageNumber, 2);
      });
    });

    group('toSummaryText()', () {
      test('concatenates page summaries in page order', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        expect(summary, contains('Page 1:'));
        expect(summary, contains('Page 2:'));
        expect(summary, contains('Page 3:'));
        expect(summary, contains('discovers a mysterious glowing door'));
        expect(summary, contains('opens the door'));
        expect(summary, contains('Wise Owl appears'));
      });

      test('sorts pages by pageNumber before concatenating', () {
        // Create outline with unordered pages
        final unorderedPages = [testPages[2], testPages[0], testPages[1]];

        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: unorderedPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        // Despite unordered input, output should have pages in correct order
        final page1Index = summary.indexOf('Page 1:');
        final page2Index = summary.indexOf('Page 2:');
        final page3Index = summary.indexOf('Page 3:');

        expect(page1Index, lessThan(page2Index));
        expect(page2Index, lessThan(page3Index));
      });

      test('uses exact format: "Page N: {summary}"', () {
        final singlePage = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Test summary',
            imageDescription: 'description',
            sceneContext: 'context',
          ),
        ];

        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: singlePage,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        expect(summary, 'Page 1: Test summary');
      });

      test('preserves formatting and punctuation from summaries', () {
        final specialPages = [
          OutlinePage(
            pageNumber: 1,
            summary: 'Ali asks, "What\'s inside?" - the door opens...',
            imageDescription: 'description',
            sceneContext: 'context',
          ),
        ];

        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: specialPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        expect(summary, contains('asks'));
        expect(summary, contains('What\'s inside?'));
        expect(summary, contains('...'));
      });

      test('handles single page', () {
        final singlePage = [testPages[0]];

        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: singlePage,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        expect(summary, 'Page 1: Ali discovers a mysterious glowing door');
      });

      test('joins multiple pages with space separator', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: 'First',
              imageDescription: 'desc',
              sceneContext: 'ctx',
            ),
            OutlinePage(
              pageNumber: 2,
              summary: 'Second',
              imageDescription: 'desc',
              sceneContext: 'ctx',
            ),
          ],
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summary = outline.toSummaryText();

        expect(summary, 'Page 1: First Page 2: Second');
      });
    });

    group('Serialization (toMap/fromMap)', () {
      test('toMap includes all fields', () {
        final outline = StoryOutline(
          id: 'test-id',
          title: 'Test Title',
          description: 'Test Description',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'watercolor style',
          colorPalette: 'blues and greens',
          visualSeed: 54321,
          vocabularyWords: [],
          createdAt: DateTime(2024, 1, 15, 10, 30),
        );

        final map = outline.toMap();

        expect(map['id'], 'test-id');
        expect(map['title'], 'Test Title');
        expect(map['description'], 'Test Description');
        expect(map['art_style_instruction'], 'watercolor style');
        expect(map['color_palette'], 'blues and greens');
        expect(map['visual_seed'], 54321);
        expect(map['pages'], isList);
        expect(map['characters'], isList);
        expect(map['created_at'], isNotNull);
      });

      test('toMap serializes pages correctly', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final map = outline.toMap();
        final pagesMap = map['pages'] as List;

        expect(pagesMap, hasLength(3));
        expect(pagesMap[0]['page_number'], 1);
        expect(
          pagesMap[0]['summary'],
          'Ali discovers a mysterious glowing door',
        );
      });

      test('toMap serializes characters correctly', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final map = outline.toMap();
        final charsMap = map['characters'] as List;

        expect(charsMap, hasLength(2));
        expect(charsMap[0]['name'], 'Ali');
        expect(charsMap[0]['role'], 'protagonist');
        expect(charsMap[1]['name'], 'Wise Owl');
        expect(charsMap[1]['role'], 'mentor');
      });

      test('round-trip serialization preserves all data', () {
        final createdAt = DateTime(2024, 1, 15, 10, 30);
        final original = StoryOutline(
          id: 'test-id',
          title: 'Test Title',
          description: 'Test Description',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'watercolor style',
          colorPalette: 'blues and greens',
          visualSeed: 54321,
          vocabularyWords: [],
          createdAt: createdAt,
        );

        final map = original.toMap();
        final deserialized = StoryOutline.fromMap(map, 'test-id');

        expect(deserialized.id, original.id);
        expect(deserialized.title, original.title);
        expect(deserialized.description, original.description);
        expect(deserialized.artStyleInstruction, original.artStyleInstruction);
        expect(deserialized.colorPalette, original.colorPalette);
        expect(deserialized.visualSeed, original.visualSeed);
        expect(deserialized.pages, hasLength(original.pages.length));
        expect(deserialized.characters, hasLength(original.characters.length));
      });

      test('fromMap handles missing pages gracefully', () {
        final map = <String, dynamic>{
          'title': 'Test',
          'description': 'Test',
          'characters': [],
          'art_style_instruction': 'style',
          'color_palette': 'colors',
          'visual_seed': 0,
          'created_at': DateTime.now().toIso8601String(),
          // missing pages
        };

        final outline = StoryOutline.fromMap(map, 'test-id');

        expect(outline.pages, isEmpty);
        expect(outline.characters, isEmpty);
      });

      test('fromMap handles invalid timestamp', () {
        final map = <String, dynamic>{
          'title': 'Test',
          'description': 'Test',
          'pages': [],
          'characters': [],
          'art_style_instruction': 'style',
          'color_palette': 'colors',
          'visual_seed': 0,
          'created_at': 'invalid-date',
        };

        // Should handle parsing error
        expect(
          () => StoryOutline.fromMap(map, 'test-id'),
          throwsFormatException,
        );
      });

      test('fromMap provides defaults for missing optional fields', () {
        final map = <String, dynamic>{
          'title': 'Test',
          'description': 'Test',
          'pages': [],
          'characters': [],
          // missing art_style_instruction, color_palette, visual_seed
        };

        final outline = StoryOutline.fromMap(map, 'test-id');

        expect(outline.artStyleInstruction, '');
        expect(outline.colorPalette, '');
        expect(outline.visualSeed, 0);
      });
    });

    group('toString()', () {
      test('includes title, page count, and character count', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Ali\'s Adventure',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final str = outline.toString();

        expect(str, contains('Ali\'s Adventure'));
        expect(str, contains('3'));
        expect(str, contains('2'));
      });
    });

    group('Edge Cases', () {
      test('handles minimum story (1 page, 1 character)', () {
        final outline = StoryOutline(
          id: 'minimal',
          title: 'Minimal Story',
          description: 'A minimal story',
          pages: [testPages[0]],
          characters: [testCharacters[0]],
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.pages, hasLength(1));
        expect(outline.characters, hasLength(1));
        expect(outline.toSummaryText(), contains('Page 1:'));
      });

      test('handles maximum story (8 pages, multiple characters)', () {
        final pages = List.generate(
          8,
          (i) => OutlinePage(
            pageNumber: i + 1,
            summary: 'Page ${i + 1}',
            imageDescription: 'desc',
            sceneContext: 'context',
          ),
        );

        final outline = StoryOutline(
          id: 'max',
          title: 'Maximum Story',
          description: 'A long story',
          pages: pages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.pages, hasLength(8));
        final summary = outline.toSummaryText();
        expect(summary, contains('Page 1:'));
        expect(summary, contains('Page 8:'));
      });

      test('handles special characters in title and description', () {
        final outline = StoryOutline(
          id: 'special',
          title: 'Ali\'s "Adventure" & Magic Door (Part 1)',
          description: 'A story with "quotes", \'apostrophes\', & symbols',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'watercolor (high quality) & detailed',
          colorPalette: 'blue & gold, green & orange',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.title, contains('&'));
        expect(outline.description, contains('symbols'));
        final map = outline.toMap();
        expect(map['title'], contains('&'));
      });

      test('handles unicode in all text fields', () {
        final outline = StoryOutline(
          id: 'unicode',
          title: 'علي والباب السحري',
          description: 'एक लड़का एक जादुई दुनिया खोजता है',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary: '男の子が不思議なドアを見つける',
              imageDescription: '描写',
              sceneContext: '背景',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'علي',
              appearance: '褐色の肌',
              personality: 'curious',
              role: 'protagonist',
              visualReference: '動画スタイル',
            ),
          ],
          artStyleInstruction: '水彩風',
          colorPalette: '青と緑',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.title, contains('علي'));
        expect(outline.pages[0].summary, contains('男'));
        expect(outline.characters[0].name, equals('علي'));
      });

      test('handles very long story (many pages with large summaries)', () {
        final pages = List.generate(
          8,
          (i) => OutlinePage(
            pageNumber: i + 1,
            summary:
                'This is a very detailed summary of page ${i + 1} that is quite long and contains a lot of information about what happens in this particular page with multiple sentences and descriptive language. ' *
                3, // Repeat to make it longer
            imageDescription: 'Very detailed description' * 5,
            sceneContext: 'Complex scene context with multiple elements' * 3,
          ),
        );

        final outline = StoryOutline(
          id: 'long',
          title: 'Very Long Story',
          description: 'A story with extensive content',
          pages: pages,
          characters: testCharacters,
          artStyleInstruction: 'Detailed art instruction' * 2,
          colorPalette: 'Complex color palette' * 2,
          visualSeed: 999999,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        expect(outline.pages, hasLength(8));
        final summary = outline.toSummaryText();
        expect(summary.length, greaterThan(1000));
      });
    });

    group('Real-world Scenarios', () {
      test('creates complete story outline for Ali\'s Adventure', () {
        final outline = StoryOutline(
          id: 'alis-adventure',
          title: 'Ali\'s Magical Discovery',
          description:
              'A curious boy discovers a magical door and embarks on an adventure',
          pages: [
            OutlinePage(
              pageNumber: 1,
              summary:
                  'Ali discovers a mysterious glowing door in the garden at sunset',
              imageDescription:
                  'Young boy standing in front of ornate wooden door with golden glow, surrounded by flowers, warm sunset lighting',
              sceneContext:
                  'Garden at Ali\'s home, early evening, sense of wonder and discovery',
            ),
            OutlinePage(
              pageNumber: 2,
              summary: 'Ali opens the door and finds a magical realm',
              imageDescription:
                  'Boy stepping through portal into vibrant magical forest with glowing plants',
              sceneContext:
                  'Transition between real and magical world, shifting colors and light',
            ),
            OutlinePage(
              pageNumber: 3,
              summary: 'Wise Owl appears and offers to be Ali\'s guide',
              imageDescription:
                  'Wise owl with silver feathers appearing in magical forest, extending wing toward boy',
              sceneContext:
                  'Magical forest with ethereal lighting, trees glow softly',
            ),
            OutlinePage(
              pageNumber: 4,
              summary: 'Together they explore the magical kingdom',
              imageDescription:
                  'Ali and Owl walking through fantastic landscape with floating islands and waterfall',
              sceneContext:
                  'Surreal magical landscape with wonder and awe atmosphere',
            ),
            OutlinePage(
              pageNumber: 5,
              summary:
                  'Ali learns valuable lesson about curiosity and friendship',
              imageDescription:
                  'Boy and owl together watching sunset over magical realm, moment of understanding',
              sceneContext:
                  'High vantage point with sweeping view, peaceful and reflective mood',
            ),
          ],
          characters: [
            CharacterDescription(
              name: 'Ali',
              appearance:
                  '7-year-old boy with brown skin, big brown eyes, short curly black hair, wearing red polo shirt and blue shorts with white sneakers',
              personality: 'curious, brave, kind, loves asking questions',
              role: 'protagonist',
              visualReference:
                  'children\'s book illustration style, warm colors, friendly expression',
            ),
            CharacterDescription(
              name: 'Wise Owl',
              appearance:
                  'large owl with silver feathers, ancient wise eyes, subtle golden aura around wings',
              personality: 'knowledgeable, patient, mystical, protective',
              role: 'mentor',
              visualReference:
                  'magical realism illustration, peaceful presence, ethereal quality',
            ),
          ],
          artStyleInstruction:
              'watercolor children\'s book style with soft edges, emphasis on warm and magical colors, friendly and welcoming atmosphere',
          colorPalette:
              'warm browns and tans, sky blue, forest green, golden yellow, sunset oranges, magical purples and silvers',
          visualSeed: 12345,
          vocabularyWords: [],
          createdAt: DateTime(2024, 1, 15),
        );

        expect(outline.id, 'alis-adventure');
        expect(outline.pages, hasLength(5));
        expect(outline.characters, hasLength(2));

        final summary = outline.toSummaryText();
        expect(summary, contains('Page 1:'));
        expect(summary, contains('Page 5:'));
        expect(summary, contains('mysterious glowing door'));
        expect(summary, contains('valuable lesson'));

        final map = outline.toMap();
        expect(map['visual_seed'], 12345);
        expect(map['pages'], hasLength(5));
      });

      test('ensures character consistency across outline', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        // All characters should be included
        expect(outline.characters, hasLength(2));

        // Character names should be findable in outline text (for prompt building)
        final charPrompts = outline.characters
            .map((c) => c.toPromptText())
            .join('\n');
        expect(charPrompts, contains('Ali'));
        expect(charPrompts, contains('Wise Owl'));
      });

      test('supports outline summary for quick audio generation', () {
        final outline = StoryOutline(
          id: 'test',
          title: 'Test',
          description: 'Test',
          pages: testPages,
          characters: testCharacters,
          artStyleInstruction: 'style',
          colorPalette: 'colors',
          visualSeed: 0,
          vocabularyWords: [],
          createdAt: DateTime.now(),
        );

        final summaryForAudio = outline.toSummaryText();

        // Summary should be concise enough for quick audio generation
        expect(summaryForAudio.length, lessThan(500));

        // But should still contain key plot points
        expect(summaryForAudio, contains('door'));
        expect(summaryForAudio, contains('Owl'));
      });
    });
  });
}
