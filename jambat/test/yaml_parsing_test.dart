import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JSON Parsing for Story Generation (Structured Output)', () {
    test('Parse JSON outline with Malay characters', () {
      // Simulates direct JSON response from Gemini structured output
      final jsonResponse = jsonEncode({
        'title': 'Ali dan Pintu Bersinar',
        'description':
            'Seorang pemuda menemukan pintu mistis yang berkilau dengan cahaya keemasan',
        'art_style_instruction':
            'Gaya buku cerita anak-anak dengan warna cerah',
        'color_palette':
            'coklat hangat, biru langit, hijau hutan, oranye matahari terbenam',
        'characters': [
          {
            'name': 'Ali',
            'appearance':
                'Anak laki-laki berusia 7 tahun dengan kulit coklat, mata coklat besar, rambut keriting pendek hitam, mengenakan kaos polo merah dan celana pendek biru',
            'personality': 'penasaran, berani, baik hati',
            'role': 'protagonist',
            'visual_reference':
                'Ekspresi ramah, mata bersinar dengan keingintahuan',
          },
        ],
        'pages': [
          {
            'page_number': 1,
            'summary':
                'Ali menemukan pintu misterius yang bersinar di taman pada sore hari',
            'image_description':
                'Seorang anak laki-laki berdiri di depan pintu kayu berornamen yang bersinar dengan cahaya keemasan di taman matahari terbenam',
            'scene_context':
                'Taman saat matahari terbenam, suasana penuh keajaiban',
          },
          {
            'page_number': 2,
            'summary':
                'Dia dengan hati-hati membuka pintu dan melihat dunia ajaib di baliknya',
            'image_description':
                'Pintu terbuka menampilkan lanskap fantasi dengan pohon berkilau dan makhluk ramah',
            'scene_context': 'Portal magis, cahaya yang bersinar dari pintu',
          },
        ],
      });

      // No extraction needed — structured output is already valid JSON
      final decoded = jsonDecode(jsonResponse) as Map<String, dynamic>;

      expect(decoded['title'], equals('Ali dan Pintu Bersinar'));
      expect(
        decoded['description'],
        contains('Seorang pemuda menemukan pintu mistis'),
      );

      // Verify characters parsed correctly (Malay text preserved)
      final characters = decoded['characters'] as List;
      expect(characters.length, equals(1));

      final ali = characters[0] as Map<String, dynamic>;
      expect(ali['name'], equals('Ali'));
      expect(ali['appearance'], contains('coklat'));
      expect(ali['personality'], contains('penasaran'));

      // Verify pages parsed correctly
      final pages = decoded['pages'] as List;
      expect(pages.length, equals(2));

      final page1 = pages[0] as Map<String, dynamic>;
      expect(page1['page_number'], equals(1));
      expect(page1['summary'], contains('pintu misterius'));
      expect(page1['scene_context'], contains('matahari terbenam'));

      print('✓ JSON parsing with Malay text works correctly!');
    });

    test('Handles non-ASCII characters in narrative JSON', () {
      final jsonResponse = jsonEncode({
        'pages': [
          {
            'page_number': 1,
            'text':
                'Ali berlari ke taman dengan semangat. Matahari mula terbenam, mewarnai langit dengan jingga dan merah. Sebuah pintu kayu berornamen muncul di antara pohon-pohon, memancarkan cahaya emas yang aneh dan mempesona.',
          },
          {
            'page_number': 2,
            'text':
                'Dengan hati-hati, Ali mendekati pintu tersebut. Cahayanya semakin terang, dan Ali dapat mendengarkan suara merdu seperti musik dari dunia lain. Dia meraih gagangnya, yang terasa hangat dan lembut.',
          },
        ],
        'vocabulary_words': [],
      });

      final decoded = jsonDecode(jsonResponse) as Map<String, dynamic>;
      final pages = decoded['pages'] as List;

      expect(pages.length, equals(2));

      final text1 = (pages[0] as Map<String, dynamic>)['text'] as String;
      expect(text1, contains('Matahari'));
      expect(text1, contains('terbenam'));
      expect(text1, contains('jingga'));

      final text2 = (pages[1] as Map<String, dynamic>)['text'] as String;
      expect(text2, contains('Dengan hati-hati'));

      print('✓ Non-ASCII narrative text in JSON parsed correctly!');
    });

    test('Handles embedded quotes and special characters in JSON', () {
      // JSON natively handles embedded quotes and special characters
      final jsonResponse = jsonEncode({
        'pages': [
          {
            'page_number': 1,
            'text':
                '"Hai!" seru Kiko riang, ekornya yang lebat bergoyang.\n"Siapa kamu? Kamu kelihatan seperti baru di sini."\nAli, yang sedikit pemalu, memperkenalkan dirinya.',
          },
          {
            'page_number': 2,
            'text':
                '"Kamu nampak seperti sedang mencari sesuatu," katanya.\n"Kita boleh cari \'Jantung Hutan\' yang hilang."',
          },
        ],
        'vocabulary_words': [
          {
            'word': 'bersinar',
            'definition': 'Memancarkan cahaya yang terang',
            'example_sentence': 'Pintu itu bersinar dengan cahaya emas.',
            'difficulty_level': 2,
          },
        ],
      });

      final decoded = jsonDecode(jsonResponse) as Map<String, dynamic>;
      final pages = decoded['pages'] as List;

      final text1 = (pages[0] as Map<String, dynamic>)['text'] as String;
      expect(text1, contains('"Hai!"'));
      expect(text1, contains('Kiko riang'));

      final text2 = (pages[1] as Map<String, dynamic>)['text'] as String;
      expect(text2, contains('"Kamu nampak'));
      expect(text2, contains("'Jantung Hutan'"));

      final vocab = decoded['vocabulary_words'] as List;
      final word = vocab[0] as Map<String, dynamic>;
      expect(word['word'], equals('bersinar'));
      expect(word['difficulty_level'], equals(2));

      print(
        '✓ Embedded quotes and special characters in JSON handled correctly!',
      );
    });

    test('Validates structured output schema fields for outline', () {
      final outlineJson = jsonEncode({
        'title': 'The Magic Forest',
        'description': 'A child discovers a magical forest.',
        'art_style_instruction': 'Watercolor children\'s book style',
        'color_palette': 'bright greens, warm yellows',
        'characters': [
          {
            'name': 'Maya',
            'appearance': '8-year-old girl with brown hair',
            'personality': 'curious and kind',
            'role': 'protagonist',
            'visual_reference': 'Round face, bright eyes',
          },
        ],
        'pages': [
          {
            'page_number': 1,
            'summary': 'Maya enters the forest for the first time.',
            'image_description':
                'A girl stands at the edge of a glowing forest.',
            'scene_context': 'Daytime, forest entrance, sense of wonder',
          },
        ],
      });

      final decoded = jsonDecode(outlineJson) as Map<String, dynamic>;

      // All required schema fields present
      expect(decoded.containsKey('title'), isTrue);
      expect(decoded.containsKey('description'), isTrue);
      expect(decoded.containsKey('art_style_instruction'), isTrue);
      expect(decoded.containsKey('color_palette'), isTrue);
      expect(decoded.containsKey('characters'), isTrue);
      expect(decoded.containsKey('pages'), isTrue);

      // Character fields
      final char = (decoded['characters'] as List)[0] as Map<String, dynamic>;
      expect(char.containsKey('name'), isTrue);
      expect(char.containsKey('appearance'), isTrue);
      expect(char.containsKey('personality'), isTrue);
      expect(char.containsKey('role'), isTrue);
      expect(char.containsKey('visual_reference'), isTrue);

      // Page fields
      final page = (decoded['pages'] as List)[0] as Map<String, dynamic>;
      expect(page['page_number'], isA<int>());
      expect(page.containsKey('summary'), isTrue);
      expect(page.containsKey('image_description'), isTrue);
      expect(page.containsKey('scene_context'), isTrue);

      print('✓ Outline JSON schema fields validated correctly!');
    });

    test('Validates structured output schema fields for narrative', () {
      final narrativeJson = jsonEncode({
        'pages': [
          {'page_number': 1, 'text': 'Maya stepped into the glowing forest.'},
          {'page_number': 2, 'text': 'The trees shimmered with golden light.'},
        ],
        'vocabulary_words': [
          {
            'word': 'shimmer',
            'definition': 'To shine with a soft trembling light',
            'example_sentence': 'The trees shimmered in the sunlight.',
            'difficulty_level': 2,
          },
        ],
      });

      final decoded = jsonDecode(narrativeJson) as Map<String, dynamic>;

      expect(decoded.containsKey('pages'), isTrue);
      expect(decoded.containsKey('vocabulary_words'), isTrue);

      final pages = decoded['pages'] as List;
      expect(pages.length, equals(2));
      final page = pages[0] as Map<String, dynamic>;
      expect(page['page_number'], isA<int>());
      expect(page.containsKey('text'), isTrue);

      final vocab = decoded['vocabulary_words'] as List;
      final word = vocab[0] as Map<String, dynamic>;
      expect(word['difficulty_level'], isA<int>());

      print('✓ Narrative JSON schema fields validated correctly!');
    });

    test('Validates structured output schema fields for game summary', () {
      final summaryJson = jsonEncode({
        'performance_stats':
            'Zain completed 5 games with 78% average accuracy, demonstrating consistent improvement.',
        'recommendations':
            'Focus on action verbs. Practice medium difficulty words. Session 3x per week recommended.',
        'narrative':
            'Zain, kamu telah melakukan kerja yang luar biasa minggu ini! Teruskan!',
      });

      final decoded = jsonDecode(summaryJson) as Map<String, dynamic>;

      expect(decoded.containsKey('performance_stats'), isTrue);
      expect(decoded.containsKey('recommendations'), isTrue);
      expect(decoded.containsKey('narrative'), isTrue);

      expect(decoded['performance_stats'], isA<String>());
      expect(decoded['recommendations'], isA<String>());
      expect(decoded['narrative'], isA<String>());
      expect(
        decoded['narrative'],
        contains('Zain'),
        reason: 'Narrative should be addressed to the child by name',
      );

      print('✓ Game summary JSON schema fields validated correctly!');
    });
  });
}
