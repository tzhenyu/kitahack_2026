import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:yaml/yaml.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../models/character_description.dart';
import '../models/outline_page.dart';
import '../models/story_outline.dart';
import '../models/word_timing.dart';
import '../models/vocabulary_word.dart';
import 'logger_service.dart';
import 'remote_config_service.dart';
import 'word_timing_service.dart';

class GenerativeAIService {
  final String _apiKey;
  final List<String> _imageApiKeys;
  final RemoteConfigService? _remoteConfig;
  static const String _geminiApiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  GenerativeAIService({
    required String apiKey,
    List<String>? imageApiKeys,
    RemoteConfigService? remoteConfig,
  }) : _apiKey = apiKey,
       _imageApiKeys = (imageApiKeys != null && imageApiKeys.isNotEmpty)
           ? imageApiKeys
           : [apiKey],
       _remoteConfig = remoteConfig;

  // Remote Config-backed parameter accessors with static defaults

  String get _geminiTextModel =>
      _remoteConfig?.geminiTextModel ?? 'gemini-2.5-flash-lite';

  String get _imagenModel =>
      _remoteConfig?.imagenModel ?? 'imagen-4.0-fast-generate-001';

  String get _geminiTtsModel =>
      _remoteConfig?.geminiTtsModel ?? 'gemini-2.5-flash-preview-tts';

  double get _temperature => _remoteConfig?.generationTemperature ?? 0.7;

  double get _topP => _remoteConfig?.generationTopP ?? 0.95;

  int get _textMaxTokens => _remoteConfig?.textGenerationMaxTokens ?? 2048;

  int get _narrativeMaxTokens =>
      _remoteConfig?.narrativeGenerationMaxTokens ?? 3000;

  int get _summaryMaxTokens =>
      _remoteConfig?.summaryGenerationMaxTokens ?? 1024;

  int get _audioMaxConcurrent => _remoteConfig?.audioMaxConcurrent ?? 3;

  int get _audioMaxRetries => _remoteConfig?.audioMaxRetries ?? 3;

  String get _audioVoiceName => _remoteConfig?.ttsVoiceName ?? 'Puck';

  /// Replaces `{key}` placeholders in [template] with values from [vars].
  String _applyTemplate(String template, Map<String, String> vars) {
    var result = template;
    for (final entry in vars.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }

  /// Convert YAML-parsed object to JSON-compatible map/list
  dynamic _convertYamlToDart(dynamic yamlValue) {
    if (yamlValue is YamlMap) {
      return Map<String, dynamic>.from(
        yamlValue.map((k, v) => MapEntry(k.toString(), _convertYamlToDart(v))),
      );
    } else if (yamlValue is YamlList) {
      return yamlValue.map(_convertYamlToDart).toList();
    }
    return yamlValue;
  }

  /// Parse YAML content and convert to JSON-compatible map
  Map<String, dynamic> _parseYamlToMap(String yamlContent) {
    try {
      final doc = loadYaml(yamlContent);
      if (doc is YamlMap) {
        return _convertYamlToDart(doc) as Map<String, dynamic>;
      }
      return {};
    } catch (e) {
      Logger.error('Failed to parse YAML: $e');
      return {};
    }
  }

  /// Extract YAML content from markdown code block
  String? _extractYamlFromResponse(String response) {
    // Try multiple patterns for code block extraction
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
  }

  /// Generate story outline with character descriptions and page structure.
  ///
  /// This creates a template for story consistency before narrative expansion.
  /// The outline includes character details that will be used across all images.
  Future<StoryOutline?> generateStoryOutline(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Generating story outline for ${preferences.name}...');

      final prompt = _buildOutlinePrompt(preferences, contextTag);

      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$_geminiTextModel:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': _temperature,
            'topP': _topP,
            'maxOutputTokens': _textMaxTokens,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';

      if (text.isEmpty) {
        Logger.error('Empty response from Gemini outline generation');
        return null;
      }

      // Parse the structured JSON response
      final outline = _parseOutlineResponse(text, preferences);
      if (outline != null) {
        Logger.success(
          'Outline created with ${outline.characters.length} characters',
        );
      }
      return outline;
    } catch (e) {
      Logger.error('Failed to generate story outline: $e');
      return null;
    }
  }

  /// Generate story narrative by expanding the outline into full page text.
  ///
  /// Uses character descriptions from outline to maintain consistency.
  Future<StoryModel?> generateStoryNarrative(
    StoryOutline outline,
    GamePreferences preferences,
  ) async {
    try {
      Logger.info('Generating narrative for ${outline.title}...');

      final prompt = _buildNarrativePrompt(outline, preferences);

      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$_geminiTextModel:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': _temperature,
            'topP': _topP,
            'maxOutputTokens': _narrativeMaxTokens,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';

      if (text.isEmpty) {
        Logger.error('Empty response from Gemini narrative generation');
        return null;
      }

      // Parse the structured JSON response
      final story = _parseNarrativeResponse(text, outline, preferences);
      if (story != null) {
        Logger.success('Narrative generated for ${story.pageCount} pages');
      } else {
        Logger.error('Failed to parse narrative response - returned null');
      }
      return story;
    } catch (e) {
      Logger.error('Failed to generate story narrative: $e');
      return null;
    }
  }

  /// Generate images in parallel using multiple API keys for speed.
  ///
  /// Splits pages into 2 batches and processes them concurrently using
  /// different API keys for parallelization. Returns images in page order.
  Future<List<String?>> generateStoryImagesParallel(
    StoryOutline outline,
  ) async {
    try {
      Logger.info('Preparing parallel image generation...');

      // Extract image descriptions in page order
      final sortedPages = List<OutlinePage>.from(outline.pages)
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

      final descriptions = sortedPages.map((p) => p.imageDescription).toList();

      // Validate page order
      for (int i = 0; i < sortedPages.length; i++) {
        if (sortedPages[i].pageNumber != i + 1) {
          Logger.warning(
            'Page number mismatch at index $i: expected ${i + 1}, got ${sortedPages[i].pageNumber}',
          );
        }
      }

      // Split into 2 batches
      final midpoint = (descriptions.length / 2).ceil();
      Logger.info(
        'Splitting ${descriptions.length} pages into 2 batches: Batch 1 (${midpoint} pages), Batch 2 (${descriptions.length - midpoint} pages)',
      );

      // Generate batches in parallel
      final results = await Future.wait([
        _generateImageBatch(
          descriptions.sublist(0, midpoint),
          _imageApiKeys[0],
          startPageNumber: 1,
          batchName: 'Batch 1',
          outline: outline,
        ),
        _generateImageBatch(
          descriptions.sublist(midpoint),
          _imageApiKeys.length > 1 ? _imageApiKeys[1] : _imageApiKeys[0],
          startPageNumber: midpoint + 1,
          batchName: 'Batch 2',
          outline: outline,
        ),
      ]);

      // Combine results preserving order
      final imageUrls = [...results[0], ...results[1]];

      if (imageUrls.length != descriptions.length) {
        Logger.warning(
          'Image count mismatch: expected ${descriptions.length}, got ${imageUrls.length}',
        );
      }

      Logger.success(
        'Parallel image generation complete: ${imageUrls.length} images',
      );
      return imageUrls;
    } catch (e) {
      Logger.error('Failed to generate images in parallel: $e');
      return [];
    }
  }

  /// Generate a batch of images sequentially within this batch.
  ///
  /// Processes images one at a time to preserve order within the batch.
  /// Results are returned in the same order as input descriptions.
  Future<List<String?>> _generateImageBatch(
    List<String> descriptions,
    String apiKey, {
    required int startPageNumber,
    required String batchName,
    required StoryOutline outline,
  }) async {
    try {
      Logger.info(
        '$batchName: Starting generation of ${descriptions.length} images...',
      );

      final results = <String?>[];

      for (int i = 0; i < descriptions.length; i++) {
        final pageNumber = startPageNumber + i;
        try {
          final prompt = _buildConsistentImagePrompt(
            descriptions[i],
            outline,
            pageNumber,
          );

          final imageData = await _generateSingleImage(prompt, apiKey);
          results.add(imageData);

          if (imageData != null) {
            Logger.info('$batchName: Page $pageNumber generated successfully');
          } else {
            Logger.warning('$batchName: Page $pageNumber returned null');
          }
        } catch (e) {
          Logger.error('$batchName: Page $pageNumber failed: $e');
          results.add(null);
        }
      }

      Logger.info(
        '$batchName: Complete (${results.where((r) => r != null).length}/${descriptions.length} successful)',
      );
      return results;
    } catch (e) {
      Logger.error('$batchName: Batch processing failed: $e');
      return List<String?>.filled(descriptions.length, null);
    }
  }

  /// Generate a single image with consistent character descriptions.
  Future<String?> _generateSingleImage(String prompt, String apiKey) async {
    try {
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$_imagenModel:predict',
        ),
        headers: {'x-goog-api-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'instances': [
            {'prompt': prompt},
          ],
          'parameters': {'sampleCount': 1},
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Imagen API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final predictions = data['predictions'] as List? ?? [];

      if (predictions.isEmpty) {
        Logger.error('No predictions in Imagen response');
        return null;
      }

      final prediction = predictions[0] as Map<String, dynamic>;
      final bytesBase64 = prediction['bytesBase64Encoded'] as String?;

      if (bytesBase64 == null) {
        Logger.error('No image data in Imagen response');
        return null;
      }

      return bytesBase64;
    } catch (e) {
      Logger.error('Failed to generate single image: $e');
      return null;
    }
  }

  /// Build a prompt that includes character descriptions for consistency.
  String _buildConsistentImagePrompt(
    String sceneDescription,
    StoryOutline outline,
    int pageNumber,
  ) {
    final characterBlock = outline.characters
        .map((c) => '${c.name}: ${c.appearance}')
        .join('\n');

    final template = _remoteConfig?.imagePromptTemplate ?? '';
    if (template.isNotEmpty) {
      return _applyTemplate(template, {
        'art_style_instruction': outline.artStyleInstruction,
        'characters': characterBlock,
        'color_palette': outline.colorPalette,
        'page_number': pageNumber.toString(),
        'scene_description': sceneDescription,
        'visual_seed': outline.visualSeed,
      });
    }

    return '''${outline.artStyleInstruction}

MAINTAIN THESE CHARACTERS EXACTLY (same appearance in every image):
$characterBlock

COLOR PALETTE: ${outline.colorPalette}

SCENE (Page $pageNumber): $sceneDescription

VISUAL SEED: ${outline.visualSeed}

INSTRUCTIONS:
- Keep character appearances IDENTICAL across all scenes
- Use consistent art style and color palette
- High quality children's illustration
- No text in image
- 16:9 aspect ratio
''';
  }

  /// Build the prompt for story outline generation
  String _buildOutlinePrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final contextLine = contextTag != null ? '- Context: $contextTag' : '';

    final template = _remoteConfig?.outlinePromptTemplate ?? '';
    if (template.isNotEmpty) {
      return _applyTemplate(template, {
        'child_name': preferences.name,
        'language': preferences.motherTongue ?? 'English',
        'themes': themes,
        'values': values,
        'difficulty': preferences.difficulty.toString(),
        'context_line': contextLine,
      });
    }

    return '''You are a creative children's story architect. Create a story outline for ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Themes: $themes
- Values: $values
- Difficulty: ${preferences.difficulty}
- Pages: 5-8 pages
$contextLine

INSTRUCTIONS:
1. Create a compelling title and description
2. Define characters with EXTREMELY detailed physical descriptions for visual consistency
3. Include protagonist, supporting characters, and optionally a mentor/sidekick
4. Specify art style and color palette for image generation
5. Create 5-8 page outlines with plot summaries and detailed scene descriptions
6. Each page should advance the story with clear visual moments
7. End with a positive moral or lesson about $values

IMPORTANT: Describe character appearance in extreme detail (age, skin tone, hair style and color, clothing, distinctive features) so images can maintain consistency.

RESPONSE FORMAT (YAML in code block):
Use literal block scalar (|) for longer text fields:
```yaml
title: Story Title Here
description: One sentence summary
art_style_instruction: |
  Watercolor children's book style, bright colors,
  soft edges, whimsical characters
color_palette: warm browns, sky blue, forest green, sunset orange
characters:
  - name: Character Name
    appearance: |
      Detailed physical description including age, skin tone,
      hair style and color, clothing, distinctive features
    personality: Key personality traits
    role: protagonist
    visual_reference: Art style notes
pages:
  - page_number: 1
    summary: Brief plot summary (15-30 words)
    image_description: |
      Detailed scene description for illustration
      including colors, mood, key visual elements
    scene_context: Location, time, mood
  - page_number: 2
    summary: Page 2 summary
    image_description: |
      Page 2 detailed scene description
    scene_context: Page 2 context
```''';
  }

  /// Build the prompt for narrative expansion
  String _buildNarrativePrompt(
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    final characterBlock = outline.characters
        .map((c) => '${c.name}: ${c.appearance}, ${c.personality}')
        .join('\n');

    final pageSummaries = outline.pages
        .map((p) => 'Page ${p.pageNumber}: ${p.summary}')
        .join('\n');

    final values = preferences.values?.join(', ') ?? 'kindness';

    final template = _remoteConfig?.narrativePromptTemplate ?? '';
    if (template.isNotEmpty) {
      return _applyTemplate(template, {
        'story_title': outline.title,
        'story_description': outline.description,
        'characters': characterBlock,
        'page_summaries': pageSummaries,
        'language': preferences.motherTongue ?? 'English',
        'values': values,
      });
    }

    return '''Expand this story outline into full narrative text.

OUTLINE:
Title: ${outline.title}
Description: ${outline.description}

CHARACTERS (maintain these exactly):
$characterBlock

PAGES TO EXPAND:
$pageSummaries

INSTRUCTIONS:
1. Expand each page summary to 50-100 words of engaging narrative
2. Use character names and traits consistently
3. Language: ${preferences.motherTongue}
4. Keep age-appropriate and fun
5. Create smooth transitions between pages
6. Build toward the story's lesson about $values
7. Extract 8-12 vocabulary words from the story for learning

VOCABULARY EXTRACTION CRITERIA:
- Select meaningful nouns, verbs, or adjectives from the narrative
- Word length: Easy (4-6 chars, level 1), Medium (7-9 chars, level 2), Hard (10+ chars, level 3)
- Exclude common words (the, and, is, a, etc.)
- Include diverse difficulty levels
- Provide definition in ${preferences.motherTongue}
- Use example sentence from the actual story text

RESPONSE FORMAT (YAML in code block):
Use literal block scalar (|) syntax for text to safely handle quotes and special characters:
```yaml
pages:
  - page_number: 1
    text: |
      Full narrative text for page 1 (50-100 words).
      Can contain quotes like "dialog", dashes, and special characters.
  - page_number: 2
    text: |
      Full narrative text for page 2 (50-100 words).
vocabulary_words:
  - word: example
    definition: A thing used to illustrate something
    example_sentence: "This is an example sentence from the story."
    difficulty_level: 2
  - word: forest
    definition: A large area with many trees
    example_sentence: "They walked through the forest together."
    difficulty_level: 1
```''';
  }

  /// Parse outline response from Gemini (YAML format)
  StoryOutline? _parseOutlineResponse(
    String response,
    GamePreferences preferences,
  ) {
    try {
      // Extract YAML from response
      final yamlContent = _extractYamlFromResponse(response);
      if (yamlContent == null || yamlContent.isEmpty) {
        Logger.error('No YAML found in outline response');
        Logger.error(
          'Response preview: ${response.length > 150 ? response.substring(0, 150) : response}',
        );
        return null;
      }

      Logger.info(
        'Extracted YAML (${yamlContent.length} chars): ${yamlContent.length > 100 ? yamlContent.substring(0, 100) : yamlContent}...',
      );

      // Parse YAML to map
      final decoded = _parseYamlToMap(yamlContent);

      if (decoded.isEmpty) {
        Logger.error('Failed to decode YAML outline response');
        return null;
      }

      Logger.info('Decoded outline keys: ${decoded.keys.toList()}');

      // Parse characters
      final characters = <CharacterDescription>[];
      final charactersData = decoded['characters'];
      if (charactersData != null) {
        if (charactersData is! List) {
          Logger.error(
            'Expected characters to be a List, got ${charactersData.runtimeType}',
          );
          return null;
        }
        for (var charData in charactersData) {
          final char = charData as Map<String, dynamic>;
          characters.add(
            CharacterDescription(
              name: char['name'] as String? ?? 'Unknown',
              appearance: char['appearance'] as String? ?? '',
              personality: char['personality'] as String? ?? '',
              role: char['role'] as String? ?? 'character',
              visualReference: char['visual_reference'] as String? ?? '',
            ),
          );
        }
      }

      // Parse pages
      final pages = <OutlinePage>[];
      final pagesData = decoded['pages'];
      if (pagesData != null) {
        if (pagesData is! List) {
          Logger.error(
            'Expected pages to be a List, got ${pagesData.runtimeType}',
          );
          return null;
        }
        for (var pageData in pagesData) {
          final page = pageData as Map<String, dynamic>;
          pages.add(
            OutlinePage(
              pageNumber: page['page_number'] as int? ?? pages.length + 1,
              summary: page['summary'] as String? ?? '',
              imageDescription: page['image_description'] as String? ?? '',
              sceneContext: page['scene_context'] as String? ?? '',
            ),
          );
        }
      }

      if (pages.isEmpty) {
        Logger.error('No pages found in outline response');
        return null;
      }

      // Generate random visual seed
      final visualSeed = Random().nextInt(999999);

      return StoryOutline(
        id: 'outline_${DateTime.now().millisecondsSinceEpoch}',
        title: decoded['title'] as String? ?? 'Untitled',
        description: decoded['description'] as String? ?? '',
        pages: pages,
        characters: characters,
        vocabularyWords: [], // Will be filled during narrative generation
        artStyleInstruction:
            decoded['art_style_instruction'] as String? ??
            'children\'s book style',
        colorPalette: decoded['color_palette'] as String? ?? 'bright colors',
        visualSeed: visualSeed,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Failed to parse outline response: $e');
      Logger.error(
        'Response preview: ${response.length > 200 ? response.substring(0, 200) : response}',
      );
      return null;
    }
  }

  /// Parse narrative response from Gemini (YAML format)
  StoryModel? _parseNarrativeResponse(
    String response,
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    try {
      // Extract YAML from response
      final yamlContent = _extractYamlFromResponse(response);
      if (yamlContent == null || yamlContent.isEmpty) {
        Logger.error('No YAML found in narrative response');
        Logger.error(
          'Response preview: ${response.length > 150 ? response.substring(0, 150) : response}',
        );
        return null;
      }

      Logger.info(
        'Extracted YAML (${yamlContent.length} chars): ${yamlContent.length > 100 ? yamlContent.substring(0, 100) : yamlContent}...',
      );

      // Parse YAML to map
      final decoded = _parseYamlToMap(yamlContent);

      if (decoded.isEmpty) {
        Logger.error('Failed to decode YAML narrative response');
        return null;
      }

      Logger.info('Narrative response decoded, keys: ${decoded.keys.toList()}');

      final pages = <StoryPage>[];
      final pagesData = decoded['pages'];
      if (pagesData != null) {
        if (pagesData is! List) {
          Logger.error(
            'Expected pages to be a List, got ${pagesData.runtimeType}',
          );
          return null;
        }
        Logger.info('Found ${pagesData.length} pages in narrative response');

        for (var pageData in pagesData) {
          final page = pageData as Map<String, dynamic>;
          pages.add(
            StoryPage(
              pageNumber: page['page_number'] as int? ?? pages.length + 1,
              text: page['text'] as String? ?? '',
              imageUrl: null, // Will be set from generated images
              audioUrl: null, // Will be set from generated audio
              createdAt: DateTime.now(),
            ),
          );
        }
      }

      if (pages.isEmpty) {
        Logger.error('No pages parsed from narrative response');
        return null;
      }

      // Parse vocabulary words
      final vocabularyWords = <VocabularyWord>[];
      final vocabularyData = decoded['vocabulary_words'];
      if (vocabularyData != null) {
        if (vocabularyData is! List) {
          Logger.warning(
            'Expected vocabulary_words to be a List, got ${vocabularyData.runtimeType}',
          );
        } else {
          Logger.info(
            'Found ${vocabularyData.length} vocabulary words in narrative response',
          );
          for (var wordData in vocabularyData) {
            final word = wordData as Map<String, dynamic>;
            try {
              vocabularyWords.add(
                VocabularyWord.create(
                  word: word['word'] as String? ?? '',
                  definition: word['definition'] as String? ?? '',
                  exampleSentence: word['example_sentence'] as String? ?? '',
                  difficultyLevel: word['difficulty_level'] as int? ?? 2,
                ),
              );
            } catch (e) {
              Logger.warning('Failed to parse vocabulary word: $e');
            }
          }
        }
      }

      if (vocabularyWords.length < 8) {
        Logger.warning(
          'Only ${vocabularyWords.length} vocabulary words extracted (expected 8-12)',
        );
      } else {
        Logger.success(
          'Extracted ${vocabularyWords.length} vocabulary words from narrative',
        );
      }

      // Update outline with vocabulary words
      final updatedOutline = StoryOutline(
        id: outline.id,
        title: outline.title,
        description: outline.description,
        pages: outline.pages,
        characters: outline.characters,
        vocabularyWords: vocabularyWords,
        artStyleInstruction: outline.artStyleInstruction,
        colorPalette: outline.colorPalette,
        visualSeed: outline.visualSeed,
        createdAt: outline.createdAt,
      );

      return StoryModel(
        id: 'story_${DateTime.now().millisecondsSinceEpoch}',
        title: outline.title,
        description: outline.description,
        pages: pages,
        sessionType: 'storybook',
        metadata: {
          'child_id': preferences.id,
          'generation_method': 'outline_first_parallel',
          'outline_id': outline.id,
          'language_code': preferences.motherTongue ?? 'en',
        },
        ready: false,
        priority: 2,
        createdAt: DateTime.now(),
        outline: updatedOutline,
      );
    } catch (e) {
      Logger.error('Failed to parse narrative response: $e');
      Logger.error(
        'Response preview: ${response.length > 200 ? response.substring(0, 200) : response}',
      );
      return null;
    }
  }

  /// Generate a complete story with text and audio narration.
  ///
  /// Orchestrates the story generation pipeline:
  /// 1. First generates story text and structure
  /// 2. Then generates audio narration for each page
  /// Returns the complete story with audio URLs populated.
  Future<StoryModel?> generateStoryWithAudio(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Starting full story generation with audio...');

      // Step 1: Generate story text
      final story = await generateStoryText(
        preferences,
        contextTag: contextTag,
      );

      if (story == null) {
        Logger.error('Failed to generate story text');
        return null;
      }

      Logger.info('Story text generated, now generating audio...');

      // Step 2: Generate audio for all pages
      final storyWithAudio = await generateAudioForStory(story, story.id);

      if (storyWithAudio == null) {
        Logger.error('Failed to generate audio for story');
        return null;
      }

      Logger.success('Complete story with audio generated successfully');
      return storyWithAudio;
    } catch (e) {
      Logger.error('Failed to generate story with audio: $e');
      return null;
    }
  }

  /// Generate story content with text and structured pages
  Future<StoryModel?> generateStoryText(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Generating story for ${preferences.name}...');

      final prompt = _buildStoryPrompt(preferences, contextTag);
      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$_geminiTextModel:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': _temperature,
            'topP': _topP,
            'maxOutputTokens': _textMaxTokens,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';

      if (text.isEmpty) {
        Logger.error('Empty response from Gemini text generation');
        return null;
      }

      // Parse the JSON response into StoryModel
      final story = _parseStoryResponse(text, preferences);
      Logger.info(
        'Story generated successfully with ${story?.pageCount ?? 0} pages',
      );
      return story;
    } catch (e) {
      Logger.error('Failed to generate story: $e');
      return null;
    }
  }

  /// Generate image for a story page (returns base64 data, not a URL)
  Future<String?> generateStoryImage(String description) async {
    try {
      Logger.info('Generating image for: $description');

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$_imagenModel:predict',
        ),
        headers: {
          'x-goog-api-key': _apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'instances': [
            {'prompt': description},
          ],
          'parameters': {'sampleCount': 1},
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Imagen API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final predictions = data['predictions'] as List? ?? [];

      if (predictions.isEmpty) {
        Logger.error('No predictions in Imagen response');
        return null;
      }

      final prediction = predictions[0] as Map<String, dynamic>;
      final bytesBase64 = prediction['bytesBase64Encoded'] as String?;

      if (bytesBase64 == null) {
        Logger.error('No image data in Imagen response');
        return null;
      }

      Logger.info('Image generated successfully');
      return bytesBase64; // Return raw base64 data
    } catch (e) {
      Logger.error('Failed to generate image: $e');
      return null;
    }
  }

  /// Generate audio using Gemini TTS and store to Firebase Cloud Storage
  /// Returns tuple of (audioUrl, wordTimings)
  Future<({String? audioUrl, List<WordTiming>? wordTimings})?> generateAudio(
    String text, {
    String? storyId,
    int? pageNumber,
  }) async {
    try {
      Logger.info('Generating audio for text (${text.length} chars)...');

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$_geminiTtsModel:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': text},
              ],
            },
          ],
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': _audioVoiceName},
              },
            },
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini TTS API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final audioBase64 =
          data['candidates']?[0]?['content']?['parts']?[0]?['inlineData']?['data']
              as String?;

      if (audioBase64 == null) {
        Logger.error('No audio data in Gemini TTS response');
        return null;
      }

      Logger.info(
        'Audio generated successfully, uploading to Cloud Storage...',
      );

      // Ensure user is authenticated before upload
      await _ensureAuthenticated();

      // Convert base64 to bytes (raw PCM data)
      final pcmBytes = base64Decode(audioBase64);

      // Calculate audio duration from PCM data
      // Gemini TTS outputs: s16le 24000Hz mono (2 bytes per sample)
      final sampleCount = pcmBytes.length ~/ 2; // 16-bit = 2 bytes per sample
      final durationMs = (sampleCount / 24000 * 1000).round();

      Logger.info('Audio duration: ${durationMs}ms');

      // Calculate word timings
      final wordTimings = WordTimingService.calculateWordTimings(
        text,
        durationMs,
      );
      Logger.info('Generated ${wordTimings.length} word timings');

      // Wrap raw PCM data in WAV container
      // Gemini TTS outputs: s16le 24000Hz mono
      final wavBytes = _wrapPcmInWav(pcmBytes, sampleRate: 24000, channels: 1);

      // Generate storage path
      final storagePath = storyId != null && pageNumber != null
          ? 'stories/$storyId/audio/page_$pageNumber.wav'
          : 'audio/${DateTime.now().millisecondsSinceEpoch}.wav';

      // Upload to Firebase Cloud Storage
      final storageRef = FirebaseStorage.instance.ref().child(storagePath);
      await storageRef.putData(wavBytes);

      final downloadUrl = await storageRef.getDownloadURL();
      Logger.info('Audio uploaded to Cloud Storage: $downloadUrl');

      return (audioUrl: downloadUrl, wordTimings: wordTimings);
    } catch (e) {
      Logger.error('Failed to generate audio: $e');
      return null;
    }
  }

  /// Generate audio for all pages in a story with parallel processing.
  ///
  /// Processes up to 3 pages concurrently using Future.wait() for faster
  /// generation. Includes exponential backoff retry logic for rate limits.
  /// Returns updated story with audio URLs and word timings for all pages.
  Future<StoryModel?> generateAudioForStory(
    StoryModel story,
    String storyId,
  ) async {
    try {
      Logger.info(
        'Generating audio for ${story.pageCount} pages (parallel, max $_audioMaxConcurrent concurrent)...',
      );

      final maxConcurrent = _audioMaxConcurrent;
      final updatedPages = <StoryPage?>[];

      // Process pages in batches of 3 for parallel generation
      for (int i = 0; i < story.pages.length; i += maxConcurrent) {
        final batch = story.pages.skip(i).take(maxConcurrent).toList();

        Logger.info(
          'Processing audio batch ${i ~/ maxConcurrent + 1}: pages ${batch.map((p) => p.pageNumber).join(", ")}',
        );

        // Process batch in parallel with Future.wait()
        final batchResults = await Future.wait(
          batch.map(
            (page) => _generateAudioWithRetry(
              page,
              storyId: storyId,
              maxRetries: _audioMaxRetries,
            ),
          ),
        );

        updatedPages.addAll(batchResults);
      }

      // Graceful degradation: keep successful pages, skip failed ones
      final successCount = updatedPages.whereType<StoryPage>().length;
      final failedCount = updatedPages.whereType<Null>().length;

      if (failedCount > 0) {
        Logger.warning(
          'Audio generation: $successCount/${story.pageCount} pages succeeded, $failedCount page(s) failed - continuing with available audio',
        );
      } else {
        Logger.success(
          'Audio generation complete: $successCount/${story.pageCount} pages',
        );
      }

      // Return updated story with audio URLs (only for successful pages)
      // Failed pages will not have audio but story continues
      return StoryModel(
        id: story.id,
        title: story.title,
        description: story.description,
        pages: updatedPages.whereType<StoryPage>().toList(),
        sessionType: story.sessionType,
        metadata: story.metadata,
        ready: story.ready,
        priority: story.priority,
        createdAt: story.createdAt,
        outline: story.outline,
      );
    } catch (e) {
      Logger.error('Failed to generate audio for story: $e');
      return null;
    }
  }

  /// Generate audio for a single page with exponential backoff retry logic.
  ///
  /// Retries up to 3 times on rate limit (429) errors with exponential backoff.
  /// Returns the updated page with audio URL and word timings, or null on failure.
  Future<StoryPage?> _generateAudioWithRetry(
    StoryPage page, {
    required String storyId,
    int maxRetries = 3,
  }) async {
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        final audioResult = await generateAudio(
          page.text,
          storyId: storyId,
          pageNumber: page.pageNumber,
        );

        if (audioResult?.audioUrl != null) {
          Logger.success('Audio generated for page ${page.pageNumber}');
          if (audioResult!.wordTimings != null) {
            Logger.info(
              'Page ${page.pageNumber}: ${audioResult.wordTimings!.length} word timings',
            );
          }

          return StoryPage(
            pageNumber: page.pageNumber,
            text: page.text,
            imageUrl: page.imageUrl,
            audioUrl: audioResult.audioUrl,
            wordTimings: audioResult.wordTimings,
            createdAt: page.createdAt,
          );
        } else {
          Logger.error('Audio result was null for page ${page.pageNumber}');
          return null;
        }
      } catch (e) {
        retryCount++;

        if (retryCount >= maxRetries) {
          Logger.error(
            'Failed to generate audio for page ${page.pageNumber} after $maxRetries retries: $e',
          );
          return null;
        }

        // Exponential backoff: 1s, 2s, 4s
        final backoffMs = Duration(seconds: 1 << (retryCount - 1));
        Logger.warning(
          'Audio generation failed for page ${page.pageNumber}, retrying in ${backoffMs.inSeconds}s (attempt $retryCount/$maxRetries)',
        );
        await Future.delayed(backoffMs);
      }
    }

    return null;
  }

  /// Ensure user is authenticated for Firebase operations
  Future<void> _ensureAuthenticated() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        Logger.info('User already authenticated: ${user.uid}');
        return;
      }

      // Sign in anonymously if not authenticated
      Logger.info('No authenticated user, signing in anonymously...');
      await FirebaseAuth.instance.signInAnonymously();
      Logger.info('Anonymous authentication successful');
    } catch (e) {
      Logger.error('Authentication error: $e');
      rethrow;
    }
  }

  /// Wrap raw PCM audio data in WAV file format
  /// Gemini TTS returns raw PCM (s16le format)
  Uint8List _wrapPcmInWav(
    List<int> pcmData, {
    int sampleRate = 24000,
    int channels = 1,
    int bitsPerSample = 16,
  }) {
    final byteRate = sampleRate * channels * (bitsPerSample ~/ 8);
    final blockAlign = channels * (bitsPerSample ~/ 8);
    final subchunk2Size = pcmData.length;
    final chunkSize = 36 + subchunk2Size;

    final wavHeader = <int>[
      // "RIFF" chunk descriptor
      0x52, 0x49, 0x46, 0x46, // "RIFF"
      chunkSize & 0xff,
      (chunkSize >> 8) & 0xff,
      (chunkSize >> 16) & 0xff,
      (chunkSize >> 24) & 0xff,
      0x57, 0x41, 0x56, 0x45, // "WAVE"
      // "fmt " sub-chunk
      0x66, 0x6d, 0x74, 0x20, // "fmt "
      0x10, 0x00, 0x00, 0x00, // Subchunk1Size (16 for PCM)
      0x01, 0x00, // AudioFormat (1 for PCM)
      channels & 0xff, 0x00, // NumChannels
      sampleRate & 0xff,
      (sampleRate >> 8) & 0xff,
      (sampleRate >> 16) & 0xff,
      (sampleRate >> 24) & 0xff,
      byteRate & 0xff,
      (byteRate >> 8) & 0xff,
      (byteRate >> 16) & 0xff,
      (byteRate >> 24) & 0xff,
      blockAlign & 0xff, 0x00, // BlockAlign
      bitsPerSample & 0xff, 0x00, // BitsPerSample
      // "data" sub-chunk
      0x64, 0x61, 0x74, 0x61, // "data"
      subchunk2Size & 0xff,
      (subchunk2Size >> 8) & 0xff,
      (subchunk2Size >> 16) & 0xff,
      (subchunk2Size >> 24) & 0xff,
    ];

    Logger.info(
      'Creating WAV file: ${pcmData.length} bytes PCM, '
      '${sampleRate}Hz, $channels ch, ${bitsPerSample}bit',
    );

    return Uint8List.fromList([...wavHeader, ...pcmData]);
  }

  /// Build the prompt for story generation
  String _buildStoryPrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final difficulty = preferences.difficulty;
    final contextLine = contextTag != null ? '- Context: $contextTag' : '';

    final template = _remoteConfig?.storyPromptTemplate ?? '';
    if (template.isNotEmpty) {
      return _applyTemplate(template, {
        'child_name': preferences.name,
        'language': preferences.motherTongue ?? 'English',
        'difficulty': difficulty.toString(),
        'themes': themes,
        'values': values,
        'duration_minutes': (preferences.preferredDurationMinutes ?? 15)
            .toString(),
        'context_line': contextLine,
      });
    }

    return '''
You are a creative children's story writer. Generate an engaging story for a child named ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Child's Age: Approximately 5-10 years old
- Difficulty Level: $difficulty
- Story Themes: $themes
- Core Values to Highlight: $values
- Story Duration: ${preferences.preferredDurationMinutes ?? 15} minutes reading time
$contextLine

INSTRUCTIONS:
1. Create a 5-8 page story with text and illustrations descriptions
2. Each page should have 50-100 words of engaging narrative
3. Make it age-appropriate, fun, and educational
4. End with a positive moral or lesson

RESPONSE FORMAT (IMPORTANT - must be valid JSON):
{
  "title": "Story Title Here",
  "description": "One sentence summary",
  "pages": [
    {
      "page_number": 1,
      "text": "Page 1 narrative text...",
      "image_description": "Description for illustration (be specific and colorful)"
    },
    {
      "page_number": 2,
      "text": "Page 2 narrative text...",
      "image_description": "Description for illustration..."
    }
  ]
}

Generate the story now:
    ''';
  }

  /// Parse the story response from Gemini into a StoryModel
  StoryModel? _parseStoryResponse(
    String response,
    GamePreferences preferences,
  ) {
    try {
      // Extract JSON from response (in case there's extra text)
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        Logger.warning('No JSON found in response');
        return null;
      }

      final jsonStr = jsonMatch.group(0)!;
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;

      final pages = <StoryPage>[];
      final pagesData = decoded['pages'] as List? ?? [];

      for (var pageData in pagesData) {
        final page = pageData as Map<String, dynamic>;
        pages.add(
          StoryPage(
            pageNumber: page['page_number'] as int? ?? pages.length,
            text: page['text'] as String? ?? '',
            imageUrl: null, // Will be generated separately
            audioUrl: null, // Will be generated separately
            createdAt: DateTime.now(),
          ),
        );
      }

      return StoryModel(
        id: 'story_${DateTime.now().millisecondsSinceEpoch}',
        title: decoded['title'] as String? ?? 'Untitled',
        description: decoded['description'] as String? ?? '',
        pages: pages,
        sessionType: 'storybook',
        metadata: {
          'child_id': preferences.id,
          'language_code': preferences.motherTongue ?? 'en',
          'image_descriptions': (decoded['pages'] as List?)
              ?.map((p) => (p as Map)['image_description'] ?? '')
              .toList(),
        },
        ready: false,
        priority: 2,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Failed to parse story response: $e');
      return null;
    }
  }

  /// Generate AI summary of child's vocabulary game performance.
  ///
  /// Analyzes game metrics and returns structured summary with:
  /// - Performance stats (accuracy, difficulty progression, time spent)
  /// - Learning recommendations (focus areas, next steps)
  /// - Narrative summary (personalized story of child's progress)
  ///
  /// Returns YAML-parsed map with keys: 'performance_stats', 'recommendations', 'narrative'
  Future<Map<String, dynamic>?> generateGameSummary({
    required String childName,
    required List<Map<String, dynamic>> gameMetrics,
    required String language,
  }) async {
    if (gameMetrics.isEmpty) {
      Logger.warning('No game metrics provided for summary generation');
      return null;
    }

    // Calculate aggregated metrics
    int totalWords = 0;
    int correctWords = 0;
    double totalAccuracy = 0;
    int minDifficulty = 3;
    int maxDifficulty = 1;
    int totalTimeSeconds = 0;

    for (final metric in gameMetrics) {
      totalWords += metric['total_words'] as int? ?? 0;
      correctWords += metric['correct_words'] as int? ?? 0;
      totalAccuracy += metric['accuracy_percentage'] as double? ?? 0;
      totalTimeSeconds += metric['total_duration_seconds'] as int? ?? 0;

      final startLevel = metric['session_difficulty_start_level'] as int? ?? 2;
      final endLevel = metric['session_difficulty_end_level'] as int? ?? 2;

      minDifficulty = startLevel < minDifficulty ? startLevel : minDifficulty;
      maxDifficulty = endLevel > maxDifficulty ? endLevel : maxDifficulty;
    }

    final avgAccuracy = gameMetrics.isNotEmpty
        ? totalAccuracy / gameMetrics.length
        : 0;
    final difficultyProgression = maxDifficulty > minDifficulty
        ? 'improving'
        : maxDifficulty < minDifficulty
        ? 'decreasing'
        : 'stable';

    final rcTemplate = _remoteConfig?.summaryPromptTemplate ?? '';
    final prompt = rcTemplate.isNotEmpty
        ? _applyTemplate(rcTemplate, {
            'child_name': childName,
            'language': language,
            'games_played': gameMetrics.length.toString(),
            'total_words': totalWords.toString(),
            'correct_words': correctWords.toString(),
            'avg_accuracy': avgAccuracy.toStringAsFixed(1),
            'difficulty_progression': difficultyProgression,
            'min_difficulty': minDifficulty.toString(),
            'max_difficulty': maxDifficulty.toString(),
            'practice_time_minutes':
                (totalTimeSeconds / 60).toStringAsFixed(1),
          })
        : '''
Analyze this child's vocabulary learning performance and provide structured feedback.

Child's Name: $childName
Language: $language
Games Played: ${gameMetrics.length}
Total Words Learned: $totalWords
Correct Answers: $correctWords
Average Accuracy: ${avgAccuracy.toStringAsFixed(1)}%
Difficulty Progression: $difficultyProgression (from level $minDifficulty to $maxDifficulty)
Total Practice Time: ${(totalTimeSeconds / 60).toStringAsFixed(1)} minutes

IMPORTANT: Respond ONLY with YAML format, no markdown code blocks. Include these sections:

performance_stats: |
  - Summarize the child's demonstrated performance (accuracy, word count, time investment)
  - Highlight any improvements or patterns observed
  - Compare difficulty levels achieved

recommendations: |
  - List 2-3 specific focus areas based on performance gaps
  - Suggest types of words to practice next (e.g., "technical terms", "action verbs")
  - Recommend practice frequency or difficulty adjustments
  
narrative: |
  Write 2-3 sentences in $language as a warm, encouraging message celebrating the child's progress.
  Address them by their name and reference specific improvements.
  Keep tone age-appropriate and motivating.

Response (YAML only, no code blocks):
''';

    try {
      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$_geminiTextModel:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': _temperature,
            'topP': _topP,
            'maxOutputTokens': _summaryMaxTokens,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';

      if (text.isEmpty) {
        Logger.error('Empty response from Gemini for game summary');
        return null;
      }

      // Extract YAML from response
      final yamlContent = _extractYamlFromResponse(text);
      if (yamlContent == null) {
        Logger.error('Failed to extract YAML from summary response');
        return null;
      }

      // Parse YAML to map
      final summaryMap = _parseYamlToMap(yamlContent);
      if (summaryMap.isEmpty) {
        Logger.error('Failed to parse summary YAML');
        return null;
      }

      Logger.info(
        'Generated game summary for $childName with sections: '
        '${summaryMap.keys.join(", ")}',
      );

      return summaryMap;
    } catch (e) {
      Logger.error('Error generating game summary: $e');
      return null;
    }
  }
}
