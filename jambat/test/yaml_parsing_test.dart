import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('YAML Parsing for Story Generation', () {
    test('Parse YAML outline with Malay/Arabic characters', () {
      // Simulates response from Gemini with Malay text
      final yamlResponse = '''```yaml
title: Ali dan Pintu Bersinar
description: Seorang pemuda menemukan pintu mistis yang berkilau dengan cahaya keemasan
art_style_instruction: Gaya buku cerita anak-anak dengan warna cerah
color_palette: coklat hangat, biru langit, hijau hutan, oranye matahari terbenam
characters:
  - name: Ali
    appearance: Anak laki-laki berusia 7 tahun dengan kulit coklat, mata coklat besar, rambut keriting pendek hitam, mengenakan kaos polo merah dan celana pendek biru
    personality: penasaran, berani, baik hati
    role: protagonist
    visual_reference: Ekspresi ramah, mata bersinar dengan keingintahuan
pages:
  - page_number: 1
    summary: Ali menemukan pintu misterius yang bersinar di taman pada sore hari
    image_description: Seorang anak laki-laki berdiri di depan pintu kayu berornamen yang bersinar dengan cahaya keemasan di taman matahari terbenam
    scene_context: Taman saat matahari terbenam, suasana penuh keajaiban
  - page_number: 2
    summary: Dia dengan hati-hati membuka pintu dan melihat dunia ajaib di baliknya
    image_description: Pintu terbuka menampilkan lanskap fantasi dengan pohon berkilau dan makhluk ramah
    scene_context: Portal magis, cahaya yang bersinar dari pintu
```''';

      // Extract YAML from code block
      final yamlMatch = RegExp(
        r'```yaml\s*([\s\S]*?)\s*```',
      ).firstMatch(yamlResponse);
      expect(yamlMatch, isNotNull, reason: 'Should find YAML code block');

      final yamlContent = yamlMatch!.group(1)!;
      expect(yamlContent.isNotEmpty, true);
      expect(yamlContent.contains('title:'), true);
      expect(yamlContent.contains('Ali dan Pintu Bersinar'), true);

      // Parse YAML
      final doc = loadYaml(yamlContent);
      expect(doc, isNotNull);
      expect(doc is YamlMap, true);

      final decoded = doc as YamlMap;
      expect(decoded['title'], equals('Ali dan Pintu Bersinar'));
      expect(
        decoded['description'],
        contains('Seorang pemuda menemukan pintu mistis'),
      );

      // Verify characters parsed correctly (Malay text included)
      final characters = decoded['characters'] as YamlList;
      expect(characters.length, equals(1), reason: 'Should have 1 character');

      final ali = characters[0] as YamlMap;
      expect(ali['name'], equals('Ali'));
      expect(ali['appearance'], contains('coklat'));
      expect(ali['personality'], contains('penasaran'));

      // Verify pages parsed correctly (with Malay text)
      final pages = decoded['pages'] as YamlList;
      expect(pages.length, equals(2));

      final page1 = pages[0] as YamlMap;
      expect(page1['page_number'], equals(1));
      expect(page1['summary'], contains('pintu misterius'));
      expect(page1['scene_context'], contains('matahari terbenam'));

      print('✓ YAML parsing with Malay text works perfectly!');
    });

    test('Handles non-ASCII characters in narrative', () {
      final yamlNarrative = '''```yaml
pages:
  - page_number: 1
    text: Ali berlari ke taman dengan semangat. Matahari mula terbenam, mewarnai langit dengan jingga dan merah. Sebuah pintu kayu berornamen muncul di antara pohon-pohon, memancarkan cahaya emas yang aneh dan mempesona.
  - page_number: 2
    text: Dengan hati-hati, Ali mendekati pintu tersebut. Cahayanya semakin terang, dan Ali dapat mendengarkan suara merdu seperti musik dari dunia lain. Dia meraih gagangnya, yang terasa hangat dan lembut.
```''';

      final yamlMatch = RegExp(
        r'```yaml\s*([\s\S]*?)\s*```',
      ).firstMatch(yamlNarrative);
      final yamlContent = yamlMatch!.group(1)!;

      final doc = loadYaml(yamlContent) as YamlMap;
      final pages = doc['pages'] as YamlList;

      expect(pages.length, equals(2));

      final page1 = pages[0] as YamlMap;
      final text1 = page1['text'] as String;
      expect(text1, contains('Matahari'));
      expect(text1, contains('terbenam'));
      expect(text1, contains('jingga'));

      final page2 = pages[1] as YamlMap;
      final text2 = page2['text'] as String;
      expect(text2, contains('Dengan hati-hati'));

      print('✓ Non-ASCII narrative text parsed correctly!');
    });

    test('Handles YAML literal block scalars with quotes', () {
      // Test YAML with literal block scalars (|) - the new format
      final yamlWithLiterals = '''```yaml
pages:
  - page_number: 1
    text: |
      "Hai!" seru Kiko riang, ekornya yang lebat bergoyang. 
      "Siapa kamu? Kamu kelihatan seperti baru di sini." 
      Ali, yang sedikit pemalu, memperkenalkan dirinya. 
      Kiko, dengan sifatnya yang nakal tetapi baik hati, segera menawarkan bantuan.
  - page_number: 2
    text: |
      "Kamu nampak seperti sedang mencari sesuatu," katanya sambil mengusap beg daun kecilnya. 
      "Mungkin aku boleh bantu! Kita boleh cari 'Jantung Hutan' yang hilang. 
      Ia sangat penting untuk kesejahteraan hutan ini."
```''';

      final yamlMatch = RegExp(
        r'```yaml\s*([\s\S]*?)\s*```',
      ).firstMatch(yamlWithLiterals);
      final yamlContent = yamlMatch!.group(1)!;

      final doc = loadYaml(yamlContent) as YamlMap;
      final pages = doc['pages'] as YamlList;

      expect(pages.length, equals(2));

      final page1 = pages[0] as YamlMap;
      final text1 = page1['text'] as String;
      expect(text1, contains('"Hai!"'));
      expect(text1, contains('Kiko riang'));
      expect(text1, contains('Ali'));

      final page2 = pages[1] as YamlMap;
      final text2 = page2['text'] as String;
      expect(text2, contains('"Kamu nampak'));
      expect(text2, contains("'Jantung Hutan'"));

      print('✓ YAML literal block scalars with quotes parsed correctly!');
    });

    test('Handles edge cases in YAML extraction', () {
      // Simulate the _extractYamlFromResponse function
      final extractYaml = (String response) {
        // Pattern 1: Standard ```yaml...``` fence
        var match = RegExp(
          r'```+\s*ya?ml\s*([\s\S]*?)\s*```+',
          caseSensitive: false,
        ).firstMatch(response);

        if (match != null) {
          var content = match.group(1)?.trim() ?? '';
          if (content.isNotEmpty) {
            return content;
          }
        }

        // Pattern 2: Content between any backtick fences
        match = RegExp(r'```([\s\S]*?)```').firstMatch(response);
        if (match != null) {
          var content = match.group(1)?.trim() ?? '';
          // Remove 'yaml' language specifier if present
          if (content.startsWith('yaml\n')) {
            content = content.substring(5).trim();
          } else if (content.startsWith('yaml')) {
            content = content.substring(4).trim();
          }
          if (content.isNotEmpty) {
            return content;
          }
        }

        // Pattern 3: Clean response by removing fence markers if present
        var cleaned = response
            .replaceAll(RegExp(r'^```+\s*ya?ml?\s*', multiLine: false), '')
            .replaceAll(RegExp(r'\s*```+\s*$'), '')
            .trim();

        if (cleaned.isNotEmpty && !cleaned.startsWith('```')) {
          return cleaned;
        }

        return null;
      };

      // Test Case 1: Standard fence
      var extracted = extractYaml('```yaml\ntitle: Test\n```');
      expect(extracted, isNotNull);
      expect(extracted, contains('title'));

      // Test Case 2: Extra backticks
      extracted = extractYaml('````yaml\ntitle: Test\n````');
      expect(extracted, isNotNull);
      expect(extracted, contains('title'));

      // Test Case 3: No yaml marker
      extracted = extractYaml('```\ntitle: Test\n```');
      expect(extracted, isNotNull);
      expect(extracted, contains('title'));

      // Test Case 4: Extra spaces
      extracted = extractYaml('```  yaml  \ntitle: Test\n```');
      expect(extracted, isNotNull);
      expect(extracted, contains('title'));

      // Test Case 5: Uppercase YAML
      extracted = extractYaml('```YAML\ntitle: Test\n```');
      expect(extracted, isNotNull);
      expect(extracted, contains('title'));

      print('✓ YAML extraction edge cases handled correctly!');
    });
  });
}
