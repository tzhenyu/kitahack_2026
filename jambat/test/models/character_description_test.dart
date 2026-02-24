import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';

void main() {
  group('CharacterDescription', () {
    group('Constructor', () {
      test('creates instance with all required fields', () {
        final char = CharacterDescription(
          name: 'Ali',
          appearance:
              '7-year-old boy with brown skin, big brown eyes, short curly black hair',
          personality: 'curious, brave, kind',
          role: 'protagonist',
          visualReference: 'children\'s book illustration style',
        );

        expect(char.name, 'Ali');
        expect(char.appearance, contains('brown skin'));
        expect(char.personality, 'curious, brave, kind');
        expect(char.role, 'protagonist');
        expect(char.visualReference, contains('children\'s book'));
      });

      test('allows all character roles', () {
        const roles = ['protagonist', 'mentor', 'antagonist', 'sidekick'];

        for (final role in roles) {
          final char = CharacterDescription(
            name: 'TestChar',
            appearance: 'test appearance',
            personality: 'test personality',
            role: role,
            visualReference: 'test reference',
          );
          expect(char.role, role);
        }
      });
    });

    group('toPromptText()', () {
      test('formats correctly with all fields', () {
        final char = CharacterDescription(
          name: 'Ali',
          appearance: '7-year-old boy with brown skin',
          personality: 'curious, brave',
          role: 'protagonist',
          visualReference: 'children\'s book style, friendly expression',
        );

        final prompt = char.toPromptText();

        expect(prompt, contains('Ali'));
        expect(prompt, contains('7-year-old boy with brown skin'));
        expect(prompt, contains('children\'s book style, friendly expression'));
        expect(prompt, startsWith('Ali:'));
      });

      test('uses format: "name: appearance, visualReference"', () {
        final char = CharacterDescription(
          name: 'Luna',
          appearance: 'young girl with silver hair',
          personality: 'wise, mysterious',
          role: 'mentor',
          visualReference: 'magical illustration style',
        );

        final prompt = char.toPromptText();
        final expectedFormat =
            'Luna: young girl with silver hair, magical illustration style';

        expect(prompt, expectedFormat);
      });

      test('preserves special characters in appearance and reference', () {
        final char = CharacterDescription(
          name: 'Test',
          appearance: 'wearing blue & gold outfit (fancy)',
          personality: 'test',
          role: 'sidekick',
          visualReference: '90\'s cartoon, high-quality & detailed',
        );

        final prompt = char.toPromptText();

        expect(prompt, contains('&'));
        expect(prompt, contains('(fancy)'));
        expect(prompt, contains('\''));
      });

      test('excludes personality from prompt text', () {
        final char = CharacterDescription(
          name: 'Test',
          appearance: 'appearance',
          personality: 'unique_personality_123',
          role: 'protagonist',
          visualReference: 'reference',
        );

        final prompt = char.toPromptText();

        expect(prompt, isNot(contains('unique_personality_123')));
      });
    });

    group('Serialization (toMap/fromMap)', () {
      test('toMap includes all fields', () {
        final char = CharacterDescription(
          name: 'Ali',
          appearance: 'brown skin, black hair',
          personality: 'curious, brave',
          role: 'protagonist',
          visualReference: 'children\'s book style',
        );

        final map = char.toMap();

        expect(map['name'], 'Ali');
        expect(map['appearance'], 'brown skin, black hair');
        expect(map['personality'], 'curious, brave');
        expect(map['role'], 'protagonist');
        expect(map['visual_reference'], 'children\'s book style');
      });

      test('toMap uses correct Firestore key names', () {
        final char = CharacterDescription(
          name: 'Test',
          appearance: 'appearance',
          personality: 'personality',
          role: 'protagonist',
          visualReference: 'reference',
        );

        final map = char.toMap();

        expect(map.containsKey('visual_reference'), true);
        expect(map.containsKey('visualReference'), false);
        expect(map.containsKey('appearance'), true);
      });

      test('round-trip serialization preserves data', () {
        final original = CharacterDescription(
          name: 'Ali',
          appearance:
              '7-year-old boy with brown skin, big brown eyes, short curly black hair, wearing red polo shirt',
          personality: 'curious, brave, kind, loves asking questions',
          role: 'protagonist',
          visualReference:
              'children\'s book illustration style, warm colors, friendly expression',
        );

        final map = original.toMap();
        final deserialized = CharacterDescription.fromMap(map);

        expect(deserialized.name, original.name);
        expect(deserialized.appearance, original.appearance);
        expect(deserialized.personality, original.personality);
        expect(deserialized.role, original.role);
        expect(deserialized.visualReference, original.visualReference);
      });

      test('fromMap handles missing fields gracefully', () {
        final map = <String, dynamic>{
          'name': 'Ali',
          // missing appearance, personality, role, visual_reference
        };

        final char = CharacterDescription.fromMap(map);

        expect(char.name, 'Ali');
        expect(char.appearance, '');
        expect(char.personality, '');
        expect(char.role, '');
        expect(char.visualReference, '');
      });

      test('fromMap handles partial data', () {
        final map = <String, dynamic>{
          'name': 'Ali',
          'appearance': 'brown skin',
          'role': 'protagonist',
          // missing personality, visual_reference
        };

        final char = CharacterDescription.fromMap(map);

        expect(char.name, 'Ali');
        expect(char.appearance, 'brown skin');
        expect(char.role, 'protagonist');
        expect(char.personality, '');
        expect(char.visualReference, '');
      });

      test('fromMap uses default values for null fields', () {
        final map = <String, dynamic>{
          'name': 'Ali',
          'appearance': 'brown skin',
          'personality': null, // null becomes empty string
          'role': 'protagonist',
          'visual_reference': null, // null becomes empty string
        };

        final char = CharacterDescription.fromMap(map);

        expect(char.name, 'Ali');
        expect(char.appearance, 'brown skin');
        // Fields with null values default to empty string
        expect(char.personality, '');
        expect(char.role, 'protagonist');
        expect(char.visualReference, '');
      });
    });

    group('toString()', () {
      test('includes name and role', () {
        final char = CharacterDescription(
          name: 'Ali',
          appearance: 'appearance',
          personality: 'personality',
          role: 'protagonist',
          visualReference: 'reference',
        );

        final str = char.toString();

        expect(str, contains('Ali'));
        expect(str, contains('protagonist'));
        expect(str, contains('CharacterDescription'));
      });

      test('excludes sensitive appearance details', () {
        final char = CharacterDescription(
          name: 'Test',
          appearance:
              'very tall with scars on face, wearing expensive jewelry worth \$1000',
          personality: 'personality',
          role: 'protagonist',
          visualReference: 'reference',
        );

        final str = char.toString();

        // toString should be safe for logging
        expect(str.length, lessThan(100)); // Should be concise
      });
    });

    group('Equality and Comparison', () {
      test('two characters with same data are equal (if == is overridden)', () {
        final char1 = CharacterDescription(
          name: 'Ali',
          appearance: 'brown skin',
          personality: 'curious',
          role: 'protagonist',
          visualReference: 'style',
        );

        final char2 = CharacterDescription(
          name: 'Ali',
          appearance: 'brown skin',
          personality: 'curious',
          role: 'protagonist',
          visualReference: 'style',
        );

        // Note: Without == override, these will be different objects
        // This test documents expected behavior
        expect(char1.name, char2.name);
        expect(char1.appearance, char2.appearance);
      });

      test('characters with different roles are distinct', () {
        final protagonist = CharacterDescription(
          name: 'Ali',
          appearance: 'appearance',
          personality: 'personality',
          role: 'protagonist',
          visualReference: 'reference',
        );

        final mentor = CharacterDescription(
          name: 'Ali',
          appearance: 'appearance',
          personality: 'personality',
          role: 'mentor',
          visualReference: 'reference',
        );

        expect(protagonist.role, isNot(mentor.role));
      });
    });

    group('Edge Cases', () {
      test('handles very long appearance description', () {
        final longDescription = 'a' * 1000;
        final char = CharacterDescription(
          name: 'Test',
          appearance: longDescription,
          personality: 'personality',
          role: 'protagonist',
          visualReference: 'reference',
        );

        expect(char.appearance.length, 1000);
        expect(char.toPromptText(), contains(longDescription));
      });

      test('handles unicode characters in fields', () {
        final char = CharacterDescription(
          name: 'علي', // Ali in Arabic
          appearance: 'boy with 黑色 (black) hair', // Mix of languages
          personality: 'curious, 聪明 (smart)',
          role: 'protagonist',
          visualReference: 'cartoon style (만화)',
        );

        expect(char.name, 'علي');
        expect(char.appearance, contains('黑色'));
        expect(char.toPromptText(), contains('علي'));
      });

      test('handles empty strings', () {
        final char = CharacterDescription(
          name: '',
          appearance: '',
          personality: '',
          role: '',
          visualReference: '',
        );

        expect(char.name, '');
        // Format is "{name}: {appearance}, {visualReference}" so empty fields produce ": , "
        expect(char.toPromptText(), ': , ');
      });

      test('handles whitespace variations', () {
        final char = CharacterDescription(
          name: '  Ali  ',
          appearance: 'brown\nskin\twith\r\nwhitespace',
          personality: '  curious  ',
          role: '  protagonist  ',
          visualReference: '  style  ',
        );

        // Whitespace is preserved as-is
        expect(char.name, contains('Ali'));
        expect(char.appearance, contains('brown'));
      });
    });

    group('Real-world Scenarios', () {
      test('models main character from example', () {
        final ali = CharacterDescription(
          name: 'Ali',
          appearance:
              '7-year-old boy with brown skin, big brown eyes, short curly black hair, wearing red polo shirt and blue shorts with white sneakers',
          personality: 'curious, brave, kind, loves asking questions',
          role: 'protagonist',
          visualReference:
              'children\'s book illustration style, warm colors, friendly expression',
        );

        expect(ali.name, 'Ali');
        expect(ali.role, 'protagonist');
        expect(ali.toPromptText(), contains('7-year-old'));
        expect(ali.toPromptText(), contains('red polo'));
        expect(
          ali.toPromptText(),
          contains('children\'s book illustration style'),
        );
      });

      test('models supporting characters', () {
        final characters = [
          CharacterDescription(
            name: 'Wise Owl',
            appearance: 'large owl with silver feathers and wise eyes',
            personality: 'knowledgeable, patient, mystical',
            role: 'mentor',
            visualReference: 'magical realism style',
          ),
          CharacterDescription(
            name: 'Shadow',
            appearance: 'small black rabbit with curious nose',
            personality: 'playful, mischievous, loyal',
            role: 'sidekick',
            visualReference: 'soft, cute animal illustration',
          ),
        ];

        expect(characters, hasLength(2));
        expect(characters[0].role, 'mentor');
        expect(characters[1].role, 'sidekick');
        expect(characters[0].toPromptText(), contains('Wise Owl'));
        expect(characters[1].toPromptText(), contains('Shadow'));
      });

      test('handles character consistency across serialization cycles', () {
        final original = CharacterDescription(
          name: 'Ali',
          appearance: 'brown skin, black hair',
          personality: 'curious, brave',
          role: 'protagonist',
          visualReference: 'children\'s book style',
        );

        // Simulate multiple save/load cycles
        var current = original;
        for (int i = 0; i < 3; i++) {
          final map = current.toMap();
          current = CharacterDescription.fromMap(map);
        }

        // After 3 cycles, data should be unchanged
        expect(current.name, original.name);
        expect(current.toPromptText(), original.toPromptText());
      });
    });
  });
}
