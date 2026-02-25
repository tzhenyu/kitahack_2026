import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:yaml/yaml.dart';

import 'remote_config_service.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../models/character_description.dart';
import '../models/outline_page.dart';
import '../models/story_outline.dart';
import '../models/word_timing.dart';
import '../models/vocabulary_word.dart';
import 'logger_service.dart';
import 'word_timing_service.dart';
import 'rate_limiter_service.dart';

class GenerativeAIService {
  final List<String> _apiKeys;
  final List<String> _imageApiKeys;
  final RemoteConfigService _remoteConfig;
  int _currentApiKeyIndex = 0;
  int _currentImageKeyIndex = 0;
  static const String _geminiApiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  GenerativeAIService({
    required String apiKey,
    List<String>? imageApiKeys,
    RemoteConfigService? remoteConfig,
  }) : _apiKeys = [apiKey],
       _imageApiKeys = (imageApiKeys != null && imageApiKeys.isNotEmpty)
           ? imageApiKeys
           : [apiKey],
       _remoteConfig = remoteConfig ?? RemoteConfigService();

  /// Constructor for multiple API keys with round-robin rotation
  GenerativeAIService.withKeys({
    required List<String> apiKeys,
    List<String>? imageApiKeys,
    RemoteConfigService? remoteConfig,
  }) : assert(apiKeys.isNotEmpty, 'At least one API key is required'),
       _apiKeys = apiKeys,
       _imageApiKeys = (imageApiKeys != null && imageApiKeys.isNotEmpty)
           ? imageApiKeys
           : apiKeys,
       _remoteConfig = remoteConfig ?? RemoteConfigService();

  /// Get next API key for text/narrative generation (round-robin)
  String _getNextApiKey() {
    final key = _apiKeys[_currentApiKeyIndex];
    _currentApiKeyIndex = (_currentApiKeyIndex + 1) % _apiKeys.length;
    return key;
  }

  /// Get next image API key (round-robin)
  String _getNextImageKey() {
    final key = _imageApiKeys[_currentImageKeyIndex];
    _currentImageKeyIndex = (_currentImageKeyIndex + 1) % _imageApiKeys.length;
    return key;
  }

  /// Compute child's age in years from date of birth.
  ///
  /// Returns 5 if dob is null (safe default for early childhood).
  /// Clamped to [2, 7] to match the app's target age range.
  int _computeAge(DateTime? dob) {
    if (dob == null) return 5;
    final today = DateTime.now();
    int age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    return age.clamp(2, 7);
  }

  // ─── JSON schemas for Gemini structured output ─────────────────────────────

  static final Map<String, dynamic> _outlineSchema = {
    'type': 'object',
    'required': [
      'title',
      'description',
      'art_style_instruction',
      'color_palette',
      'characters',
      'pages',
    ],
    'properties': {
      'title': {'type': 'string'},
      'description': {'type': 'string'},
      'art_style_instruction': {'type': 'string'},
      'color_palette': {'type': 'string'},
      'characters': {
        'type': 'array',
        'items': {
          'type': 'object',
          'required': [
            'name',
            'appearance',
            'personality',
            'role',
            'visual_reference',
          ],
          'properties': {
            'name': {'type': 'string'},
            'appearance': {'type': 'string'},
            'personality': {'type': 'string'},
            'role': {'type': 'string'},
            'visual_reference': {'type': 'string'},
          },
        },
      },
      'pages': {
        'type': 'array',
        'items': {
          'type': 'object',
          'required': [
            'page_number',
            'summary',
            'image_description',
            'scene_context',
          ],
          'properties': {
            'page_number': {'type': 'integer'},
            'summary': {'type': 'string'},
            'image_description': {'type': 'string'},
            'scene_context': {'type': 'string'},
          },
        },
      },
    },
  };

  static final Map<String, dynamic> _narrativeSchema = {
    'type': 'object',
    'required': ['pages', 'vocabulary_words'],
    'properties': {
      'pages': {
        'type': 'array',
        'items': {
          'type': 'object',
          'required': ['page_number', 'text'],
          'properties': {
            'page_number': {'type': 'integer'},
            'text': {'type': 'string'},
          },
        },
      },
      'vocabulary_words': {
        'type': 'array',
        'items': {
          'type': 'object',
          'required': [
            'word',
            'definition',
            'example_sentence',
            'difficulty_level',
          ],
          'properties': {
            'word': {'type': 'string'},
            'definition': {'type': 'string'},
            'example_sentence': {'type': 'string'},
            'difficulty_level': {'type': 'integer'},
          },
        },
      },
    },
  };

  static final Map<String, dynamic> _gameSummarySchema = {
    'type': 'object',
    'required': ['performance_stats', 'recommendations', 'narrative'],
    'properties': {
      'performance_stats': {'type': 'string'},
      'recommendations': {'type': 'string'},
      'narrative': {'type': 'string'},
    },
  };

  // ─────────────────────────────────────────────────────────────────────────────

  /// Generate story outline with character descriptions and page structure.
  ///
  /// This creates a template for story consistency before narrative expansion.
  /// The outline includes character details that will be used across all images.
  ///
  /// Uses remote config for model selection and generation parameters to allow
  /// runtime changes without redeploy.
  Future<StoryOutline?> generateStoryOutline(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Generating story outline for ${preferences.name}...');

      // Get configuration from remote config
      final outlineModel = _remoteConfig.getOutlineModel();
      final temperature = _remoteConfig.getGenerationTemperature();
      final maxTokens = _remoteConfig.getOutlineMaxTokens();

      if (_remoteConfig.isDetailedLoggingEnabled()) {
        Logger.info(
          'Outline generation config: model=$outlineModel, temp=$temperature, maxTokens=$maxTokens',
        );
      }

      final prompt = _buildOutlinePrompt(preferences, contextTag);

      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$outlineModel:generateContent?key=${_getNextApiKey()}',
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
            'temperature': temperature,
            'topP': 0.95,
            'maxOutputTokens': maxTokens,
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
    // Apply rate limiting to prevent quota exceeded
    return geminiRateLimiter.execute(
      () => _generateStoryNarrativeInternal(outline, preferences),
    );
  }

  /// Internal implementation of story narrative generation.
  ///
  /// Uses remote config for model selection and generation parameters.
  Future<StoryModel?> _generateStoryNarrativeInternal(
    StoryOutline outline,
    GamePreferences preferences,
  ) async {
    try {
      Logger.info('Generating narrative for ${outline.title}...');

      // Get configuration from remote config
      final narrativeModel = _remoteConfig.getNarrativeModel();
      final temperature = _remoteConfig.getGenerationTemperature();
      final maxTokens = _remoteConfig.getNarrativeMaxTokens();

      if (_remoteConfig.isDetailedLoggingEnabled()) {
        Logger.info(
          'Narrative generation config: model=$narrativeModel, temp=$temperature, maxTokens=$maxTokens',
        );
      }

      final prompt = _buildNarrativePrompt(outline, preferences);

      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/$narrativeModel:generateContent?key=${_getNextApiKey()}',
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
            'temperature': temperature,
            'topP': 0.95,
            'maxOutputTokens': maxTokens,
            // NOTE: No structured output - using YAML for Unicode safety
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
    StoryOutline outline, {
    int childAge = 5,
  }) async {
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
        'Splitting ${descriptions.length} pages into 2 batches: Batch 1 ($midpoint pages), Batch 2 (${descriptions.length - midpoint} pages)',
      );

      // Generate batches in parallel
      final results = await Future.wait([
        _generateImageBatch(
          descriptions.sublist(0, midpoint),
          _imageApiKeys[0],
          startPageNumber: 1,
          batchName: 'Batch 1',
          outline: outline,
          childAge: childAge,
        ),
        _generateImageBatch(
          descriptions.sublist(midpoint),
          _imageApiKeys.length > 1 ? _imageApiKeys[1] : _imageApiKeys[0],
          startPageNumber: midpoint + 1,
          batchName: 'Batch 2',
          outline: outline,
          childAge: childAge,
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
    int childAge = 5,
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
            childAge: childAge,
          );

          // Rate limit image generation to prevent 429 errors
          final imageData = await imageRateLimiter.execute(
            () => _generateSingleImage(prompt, apiKey),
          );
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

  /// Generate a single image using Imagen 4.0 fast model API.
  /// Reference: https://firebase.google.com/docs/ai-logic/generate-images-imagen
  Future<String?> _generateSingleImage(String prompt, String apiKey) async {
    try {
      Logger.info('Generating image with Imagen 4.0...');

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/imagen-4.0-fast-generate-001:predict',
        ),
        headers: {'x-goog-api-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'instances': [
            {'prompt': prompt},
          ],
          'parameters': {
            'sampleCount': 1,
            'aspectRatio': '1:1',
            'outputPixelRatio': '512x512',
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Imagen 4.0 API error: ${response.statusCode} - ${response.body}',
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

      if (bytesBase64 == null || bytesBase64.isEmpty) {
        Logger.error('No image data in Imagen response');
        return null;
      }

      Logger.success('Image generated successfully with Imagen 4.0');
      return bytesBase64; // Return raw base64 data for storage upload
    } catch (e) {
      Logger.error('Failed to generate image with Imagen 4.0: $e');
      return null;
    }
  }

  /// Build a prompt optimised for Imagen 4.0 with a fixed Pixar-style anchor
  /// and character consistency. The style prefix overrides the AI-generated
  /// artStyleInstruction to enforce a coherent picture-book aesthetic.
  String _buildConsistentImagePrompt(
    String sceneDescription,
    StoryOutline outline,
    int pageNumber, {
    int childAge = 5,
  }) {
    final characterBlock = outline.characters
        .map((c) => '${c.name}: ${c.appearance}')
        .join('\n');

    // Fixed Pixar-inspired style prefix — takes precedence over the
    // AI-generated artStyleInstruction so every image looks consistent.
    final stylePrefix =
        'Soft 3D Pixar-inspired children\'s picture book illustration. '
        'Rounded, cute, expressive characters with wide eyes and warm friendly '
        'expressions. Vibrant lighting with soft natural shadows. Clean, simple, '
        'uncluttered backgrounds. Cheerful primary and pastel colour palette. '
        'Designed for a $childAge-year-old child\'s storybook.';

    return '''$stylePrefix
ART DIRECTION (secondary): ${outline.artStyleInstruction}

CHARACTERS (maintain identical appearance):
$characterBlock

COLOR PALETTE: ${outline.colorPalette}

PAGE $pageNumber SCENE:
$sceneDescription

VISUAL SEED: ${outline.visualSeed}

REQUIREMENTS:
- Render characters with EXACT same appearance as all previous scenes
- Maintain Soft 3D Pixar-inspired art style consistently throughout
- Single clear scene: one main action, maximum 2 characters visible, uncluttered background
- Characters show clear readable emotion suited to a $childAge-year-old audience
- Warm, friendly, inviting atmosphere — nothing scary or visually complex
- No text, letters, numbers, or symbols anywhere in the image
- Square format (1:1 aspect ratio)
''';
  }

  /// Build the prompt for story outline generation
  ///
  /// Requests YAML format to support non-ASCII scripts (Indonesian, Malay, Arabic)
  /// without escaping issues. Uses literal block scalars (|) for text fields.
  String _buildOutlinePrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final age = _computeAge(preferences.dob);

    // Age-appropriate page count
    final pageRange = age <= 3 ? '4-5' : (age <= 5 ? '5-6' : '6-8');

    // Age-appropriate plot complexity guidance
    final complexityGuide = age <= 3
        ? 'VERY simple plot: 1 main character, 1 simple action per page, '
              'repetitive rhythm (e.g. "First X, then Y, then Z"). No sub-plots.'
        : age <= 5
        ? 'Simple 3-act structure: 1-2 characters, one clear problem and '
              'satisfying resolution. No sub-plots.'
        : 'Simple story with 2-3 characters. Mild conflict and a clear, '
              'positive resolution within the story.';

    return '''You are a creative children's picture book architect. Create a story outline for ${preferences.name}, a $age-year-old child.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Child Age: $age years old (early childhood, ages 2-7)
- Themes: $themes
- Values: $values
- Difficulty: ${preferences.difficulty}
- Pages: $pageRange pages total
${contextTag != null ? '- Context: $contextTag' : ''}

STORY COMPLEXITY:
$complexityGuide

INSTRUCTIONS:
1. Create a simple, memorable title and a one-sentence description
2. Define 1-2 main characters maximum with EXTREMELY detailed physical descriptions for visual consistency (age, skin tone, hair style and colour, clothing, distinctive features, expression)
3. Art style MUST be: Soft 3D Pixar-inspired children's picture book. Rounded 3D characters with expressive wide eyes and friendly faces. Vibrant warm lighting. Clean uncluttered backgrounds. Cheerful primary and pastel palette.
4. Choose a bright, cheerful colour palette appropriate for a $age-year-old
5. Create $pageRange page outlines — each page has ONE clear visual moment and ONE simple story beat
6. Each image_description must depict a SINGLE simple scene: one main action with 1-2 characters in a clear, uncrowded setting — no complex compositions
7. End with a gentle positive lesson about $values

IMPORTANT: Describe character appearance in extreme detail so images stay perfectly consistent across all pages.

IMPORTANT: Respond ONLY with YAML format (no markdown code blocks or fences). Use literal block scalars (|) for text fields.

Generate the story outline now in this YAML format:

format: yaml
title: [story title]
description: [one sentence]
art_style_instruction: [style details]
color_palette: [color names]
characters:
  - name: [character name]
    appearance: [detailed physical description]
    personality: [personality traits]
    role: [protagonist/supporting/mentor]
    visual_reference: [visual reference]
pages:
  - page_number: 1
    summary: |\n      [simple one-sentence page summary]
    image_description: |\n      [detailed scene description]
    scene_context: |\n      [context about the scene]
''';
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

    final age = _computeAge(preferences.dob);

    // Age-bucketed text constraints
    final textGuide = age <= 3
        ? '10-20 words per page. 2-3 very short sentences. '
              'Use ONLY simple concrete words a toddler knows (e.g. cat, run, big, red, happy). '
              'Repetitive, rhythmic language is ideal.'
        : age <= 5
        ? '20-35 words per page. 4-6 short sentences. '
              'Simple subject-verb-object structure. Basic descriptive words. '
              'One clear idea per sentence.'
        : '35-55 words per page. 5-8 sentences. '
              'May include simple connectors (because, so, then, but). '
              'Slightly richer descriptions are fine.';

    // Age-bucketed vocabulary count
    final vocabCount = age <= 3 ? '3-5' : (age <= 5 ? '4-6' : '6-9');

    return '''Expand this story outline into full picture book narrative text for a $age-year-old child.

OUTLINE:
Title: ${outline.title}
Description: ${outline.description}

CHARACTERS (maintain these exactly):
$characterBlock

PAGES TO EXPAND:
$pageSummaries

INSTRUCTIONS:
1. TEXT LENGTH: $textGuide
2. Use character names and traits consistently
3. Language: ${preferences.motherTongue}
4. Every sentence must be short and punchy — no long compound sentences
5. Create smooth, simple transitions between pages
6. Build gently toward the story's lesson about ${preferences.values?.join(", ") ?? "kindness"}
7. Extract $vocabCount vocabulary words from the story for learning

VOCABULARY EXTRACTION CRITERIA:
- Select words that appear naturally in the narrative and are slightly above everyday vocabulary for a $age-year-old
- Prefer vivid concrete nouns and action verbs over abstract words
- Exclude common sight words (the, and, is, a, to, go, etc.)
- Provide a simple definition a $age-year-old can understand — no complex grammar
- Use an example sentence taken directly from the story text
- difficulty_level: 1 (easy, short concrete words), 2 (medium), 3 (harder, longer words)

OUTPUT FORMAT:
Respond ONLY with YAML (no markdown code blocks or fences). Use literal block scalars (|) for text fields.

pages:
  - page_number: 1
    text: |\n      [narrative text in ${preferences.motherTongue}]
vocabulary_words:
  - word: [word]
    definition: [definition]
    example_sentence: [sentence from story]
    difficulty_level: [1-3]

Expand the story now.''';
  }

  /// Extract YAML content from Gemini response
  ///
  /// Handles multiple fence formats:
  /// - Standard: ```yaml...```
  /// - Generic: ```...```
  /// - Regex fence removal
  /// - Returns null if no YAML found (never returns fence markers)
  /// - No fences (raw YAML)
  /// - With or without language tag (case-insensitive)
  String? _extractYamlFromResponse(String response) {
    // Pattern 1: Standard ```yaml fence (case-insensitive, handles extra backticks)
    final yamlFence = RegExp(
      r'^```+\s*ya?ml?\s*\n?([\s\S]*?)^```+\s*$',
      multiLine: true,
    );
    final yamlMatch = yamlFence.firstMatch(response);
    if (yamlMatch != null) {
      return yamlMatch.group(1)?.trim();
    }

    // Pattern 2: Generic ``` fence (try to clean JSON-like output)
    final genericFence = RegExp(
      r'^```\s*\n?([\s\S]*?)^```\s*$',
      multiLine: true,
    );
    final genericMatch = genericFence.firstMatch(response);
    if (genericMatch != null) {
      var content = genericMatch.group(1)?.trim() ?? '';
      // Clean JSON-style opening if fence captured JSON
      if (content.startsWith('{')) {
        return null; // This is JSON, not YAML
      }
      return content;
    }

    // Pattern 3: Clean response by removing fence markers if present
    var cleaned = response
        .replaceAll(RegExp(r'^```+\s*ya?ml?\s*', multiLine: false), '')
        .replaceAll(RegExp(r'\s*```+\s*\$'), '')
        .trim();

    if (cleaned.isNotEmpty && !cleaned.startsWith('```')) {
      return cleaned;
    }

    return null;
  }

  /// Convert YAML/dynamic types to pure Dart types
  ///
  /// Handles YamlMap, YamlList, and scalar values from yaml package.
  /// Returns null-safe Map<String, dynamic> and List<dynamic>.
  dynamic _convertYamlToDart(dynamic value) {
    if (value is YamlMap) {
      return Map<String, dynamic>.from(
        value.map((k, v) => MapEntry(k.toString(), _convertYamlToDart(v))),
      );
    } else if (value is YamlList) {
      return List<dynamic>.from(value.map((item) => _convertYamlToDart(item)));
    } else if (value is List) {
      return List<dynamic>.from(value.map((item) => _convertYamlToDart(item)));
    } else if (value is Map) {
      return Map<String, dynamic>.from(
        (value as Map).cast<String, dynamic>().map(
          (k, v) => MapEntry(k, _convertYamlToDart(v)),
        ),
      );
    }
    return value;
  }

  /// Parse YAML string to Dart Map
  ///
  /// Returns null if parsing fails. Converts all YAML types to Dart equivalents.
  Map<String, dynamic>? _parseYamlToMap(String yamlContent) {
    try {
      // Remove duplicate keys before parsing (Gemini sometimes duplicates keys)
      final deduplicated = _deduplicateYamlKeys(yamlContent);

      final yamlData = loadYaml(deduplicated);
      if (yamlData == null) {
        Logger.error('YAML parser returned null');
        return null;
      }
      final converted = _convertYamlToDart(yamlData);
      if (converted is! Map<String, dynamic>) {
        Logger.error('YAML root must be a map, got ${converted.runtimeType}');
        return null;
      }
      return converted;
    } catch (e) {
      Logger.error('Failed to parse YAML: $e');
      return null;
    }
  }

  /// Removes duplicate top-level keys from YAML by keeping only the last occurrence.
  /// Handles multi-line values by tracking indentation.
  String _deduplicateYamlKeys(String yamlContent) {
    final lines = yamlContent.split('\n');
    final keyToLines = <String, List<int>>{}; // key -> line indices

    // First pass: find all occurrences of each top-level key
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];

      // Check if this is a top-level key (no indentation, ends with colon)
      if (line.isNotEmpty &&
          !line.startsWith(' ') &&
          !line.startsWith('\t') &&
          !line.startsWith('-') &&
          line.contains(':')) {
        final colonIndex = line.indexOf(':');
        final key = line.substring(0, colonIndex).trim();

        if (!keyToLines.containsKey(key)) {
          keyToLines[key] = [];
        }
        keyToLines[key]!.add(i);
      }
    }

    // Find keys that appear more than once
    final duplicateKeys = keyToLines.entries
        .where((entry) => entry.value.length > 1)
        .map((entry) => entry.key)
        .toSet();

    if (duplicateKeys.isEmpty) {
      return yamlContent; // No duplicates, return as-is
    }

    // For each duplicate key, mark earlier occurrences for removal
    final linesToRemove = <int>{};

    for (final key in duplicateKeys) {
      final occurrences = keyToLines[key]!;
      Logger.warning(
        'Duplicate YAML key "$key" at lines ${occurrences.map((i) => i + 1).join(", ")} - keeping last',
      );

      // Keep the last occurrence, remove all earlier ones
      final lastOccurrence = occurrences.last;

      for (final lineIndex in occurrences) {
        if (lineIndex != lastOccurrence) {
          // Mark this line and all indented lines below it for removal
          linesToRemove.add(lineIndex);

          // Find all lines below this that are indented (belong to this key)
          for (int j = lineIndex + 1; j < lines.length; j++) {
            final nextLine = lines[j];
            if (nextLine.trim().isEmpty) {
              continue; // Skip empty lines
            }
            if (nextLine.startsWith(' ') || nextLine.startsWith('\t')) {
              // This line is indented, belongs to the current key
              linesToRemove.add(j);
            } else {
              // Found a non-indented line, stop
              break;
            }
          }
        }
      }
    }

    // Build cleaned YAML by excluding marked lines
    final cleanedLines = <String>[];
    for (int i = 0; i < lines.length; i++) {
      if (!linesToRemove.contains(i)) {
        cleanedLines.add(lines[i]);
      }
    }

    Logger.info(
      'Removed ${linesToRemove.length} lines to fix ${duplicateKeys.length} duplicate key(s)',
    );
    return cleanedLines.join('\n');
  }

  /// Convert a field value that could be String or List to String
  ///
  /// Gemini sometimes returns multi-line YAML fields as Lists.
  /// This normalizes both types to String format.
  String _normalizeToString(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    if (value is List) {
      // Join list items with newlines or spaces depending on length
      return value.map((item) => item.toString()).join('\n');
    }
    return value.toString();
  }

  /// Parse outline response from Gemini (YAML format)
  ///
  /// Handles non-ASCII scripts (Indonesian, Malay, Arabic) via YAML literal
  /// block scalars without JSON escaping issues.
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

      // Parse YAML to map
      final decoded = _parseYamlToMap(yamlContent);
      if (decoded == null || decoded.isEmpty) {
        Logger.error('Failed to parse YAML outline response');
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
          // Type check before casting
          if (charData is! Map<String, dynamic>) {
            Logger.warning(
              'Skipping invalid character entry: ${charData.runtimeType}',
            );
            continue;
          }
          final char = charData;
          characters.add(
            CharacterDescription(
              name: _normalizeToString(char['name'], 'Unknown'),
              appearance: _normalizeToString(char['appearance'], ''),
              personality: _normalizeToString(char['personality'], ''),
              role: _normalizeToString(char['role'], 'character'),
              visualReference: _normalizeToString(char['visual_reference'], ''),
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
          // Type check before casting
          if (pageData is! Map<String, dynamic>) {
            Logger.warning(
              'Skipping invalid page entry: ${pageData.runtimeType}',
            );
            continue;
          }
          final page = pageData;
          final pageNumber = page['page_number'];
          pages.add(
            OutlinePage(
              pageNumber: pageNumber is int
                  ? pageNumber
                  : (int.tryParse(pageNumber.toString()) ?? pages.length + 1),
              summary: _normalizeToString(page['summary'], ''),
              imageDescription: _normalizeToString(
                page['image_description'],
                '',
              ),
              sceneContext: _normalizeToString(page['scene_context'], ''),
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
        title: _normalizeToString(decoded['title'], 'Untitled'),
        description: _normalizeToString(decoded['description'], ''),
        pages: pages,
        characters: characters,
        vocabularyWords: [], // Will be filled during narrative generation
        artStyleInstruction: _normalizeToString(
          decoded['art_style_instruction'],
          'children\'s book style',
        ),
        colorPalette: _normalizeToString(
          decoded['color_palette'],
          'bright colors',
        ),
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

  /// Parse narrative response from Gemini (JSON structured output)
  StoryModel? _parseNarrativeResponse(
    String response,
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    try {
      // Extract YAML from response (Unicode-safe, no escaping issues)
      final yamlContent = _extractYamlFromResponse(response);
      if (yamlContent == null || yamlContent.isEmpty) {
        Logger.error('No YAML found in narrative response');
        Logger.error(
          'Response preview: ${response.length > 150 ? response.substring(0, 150) : response}',
        );
        return null;
      }

      // Parse YAML to map
      final decoded = _parseYamlToMap(yamlContent);
      if (decoded == null || decoded.isEmpty) {
        Logger.error('Failed to parse YAML narrative response');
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
          // Type check before casting
          if (pageData is! Map<String, dynamic>) {
            Logger.warning(
              'Skipping invalid page entry: ${pageData.runtimeType}',
            );
            continue;
          }
          final page = pageData;
          final pageNumber = page['page_number'];
          pages.add(
            StoryPage(
              pageNumber: pageNumber is int
                  ? pageNumber
                  : (int.tryParse(pageNumber.toString()) ?? pages.length + 1),
              text: _normalizeToString(page['text'], ''),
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
            // Type check before casting
            if (wordData is! Map<String, dynamic>) {
              Logger.warning(
                'Skipping invalid vocabulary word entry: ${wordData.runtimeType}',
              );
              continue;
            }
            final word = wordData;
            try {
              final difficultyValue = word['difficulty_level'];
              final difficultyLevel = difficultyValue is int
                  ? difficultyValue
                  : (int.tryParse(difficultyValue.toString()) ?? 2);

              vocabularyWords.add(
                VocabularyWord.create(
                  word: _normalizeToString(word['word'], ''),
                  definition: _normalizeToString(word['definition'], ''),
                  exampleSentence: _normalizeToString(
                    word['example_sentence'],
                    '',
                  ),
                  difficultyLevel: difficultyLevel,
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

  // ============================================================================
  // LEGACY METHODS (DEPRECATED - Not used by outline-first approach)
  // These methods are commented out to avoid compilation errors.
  // The app uses generateStoryOutline() + generateStoryNarrative() instead.
  // ============================================================================

  /*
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
          '$_geminiApiUrl/gemini-2.5-flash-lite:generateContent?key=${_getNextApiKey()}',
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
            'temperature': 0.7,
            'topP': 0.95,
            'maxOutputTokens': 2048,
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
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${_getNextImageKey()}',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': description},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 1.0,
            'topP': 0.95,
            'topK': 40,
            'maxOutputTokens': 2048,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Image generation API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List? ?? [];

      if (candidates.isEmpty) {
        Logger.error('No candidates in image generation response');
        return null;
      }

      final candidate = candidates[0] as Map<String, dynamic>;
      final content = candidate['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List? ?? [];

      if (parts.isEmpty) {
        Logger.error('No image parts in response');
        return null;
      }

      // Extract the first image from response parts
      for (final part in parts) {
        final partMap = part as Map<String, dynamic>?;
        if (partMap == null) continue;

        if (partMap.containsKey('inline_data')) {
          final inlineData = partMap['inline_data'] as Map<String, dynamic>?;
          if (inlineData != null) {
            final bytesBase64 = inlineData['data'] as String?;
            if (bytesBase64 != null && bytesBase64.isNotEmpty) {
              return bytesBase64;
            }
          }
        }
      }

      Logger.error('No inline image data in response');
      return null;
    } catch (e) {
      Logger.error('Failed to generate story image: $e');
      return null;
    }
  }
  */

  // ============================================================================
  // AUDIO GENERATION METHODS (Used for optional audio narration)
  // ============================================================================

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
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=${_getNextApiKey()}',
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
                'prebuiltVoiceConfig': {'voiceName': 'Puck'},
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
        'Generating audio for ${story.pageCount} pages (parallel, max 3 concurrent)...',
      );

      const maxConcurrent = 3;
      final updatedPages = <StoryPage?>[];

      // Process pages in batches of 3 for parallel generation
      for (int i = 0; i < story.pages.length; i += maxConcurrent) {
        final batch = story.pages.skip(i).take(maxConcurrent).toList();

        Logger.info(
          'Processing audio batch ${i ~/ maxConcurrent + 1}: pages ${batch.map((p) => p.pageNumber).join(", ")}',
        );

        // Process batch in parallel with Future.wait()
        final batchResults = await Future.wait(
          batch.map((page) => _generateAudioWithRetry(page, storyId: storyId)),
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

  // ============================================================================
  // RESUME LEGACY METHODS (Deprecated - not used by outline-first approach)
  // ============================================================================

  /*
  /// Build the prompt for story generation
  String _buildStoryPrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final difficulty = preferences.difficulty;

    final age = _computeAge(preferences.dob);
    final pageLengthGuide = age <= 3
        ? '10-20 words per page, 2-3 very short sentences, simple concrete words'
        : age <= 5
        ? '20-35 words per page, 4-6 short sentences, simple vocabulary'
        : '35-55 words per page, 5-8 sentences';
    final pageRange = age <= 3 ? '4-5' : (age <= 5 ? '5-6' : '6-8');

    return '''
You are a creative children's picture book writer. Generate an engaging story for a child named ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Child's Age: $age years old (early childhood picture book, ages 2-7)
- Difficulty Level: $difficulty
- Story Themes: $themes
- Core Values to Highlight: $values
- Story Duration: ${preferences.preferredDurationMinutes ?? 10} minutes reading time
${contextTag != null ? '- Context: $contextTag' : ''}

INSTRUCTIONS:
1. Create a $pageRange page story with text and illustration descriptions
2. Each page: $pageLengthGuide
3. Art style: Soft 3D Pixar-inspired picture book — describe simple, clear scenes with 1-2 characters
4. Make it age-appropriate for a $age-year-old, fun, and gently educational
5. End with a positive moral or lesson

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
  */

  // ============================================================================
  // END LEGACY METHODS
  // ============================================================================

  /// Generate AI summary of child's vocabulary game performance.
  ///
  /// Analyzes game metrics and returns structured summary with:
  /// - Performance stats (accuracy, difficulty progression, time spent)
  /// - Learning recommendations (focus areas, next steps)
  /// - Narrative summary (personalized story of child's progress)
  ///
  /// Returns JSON-decoded map with keys: 'performance_stats', 'recommendations', 'narrative'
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

    final prompt =
        '''
Analyze this child's vocabulary learning performance and provide structured feedback.

Child's Name: $childName
Language: $language
Games Played: ${gameMetrics.length}
Total Words Learned: $totalWords
Correct Answers: $correctWords
Average Accuracy: ${avgAccuracy.toStringAsFixed(1)}%
Difficulty Progression: $difficultyProgression (from level $minDifficulty to $maxDifficulty)
Total Practice Time: ${(totalTimeSeconds / 60).toStringAsFixed(1)} minutes

Generate structured feedback with three fields:
- performance_stats: Summary of the child's performance (accuracy, word count, time investment), improvements observed, and difficulty levels achieved
- recommendations: 2-3 specific focus areas based on performance gaps, suggested word types to practice, frequency or difficulty adjustments
- narrative: 2-3 warm encouraging sentences in $language addressed to $childName by name, referencing specific improvements
''';

    try {
      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/gemini-2.5-flash-lite:generateContent?key=${_getNextApiKey()}',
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
            'temperature': 0.7,
            'topP': 0.95,
            'maxOutputTokens': 1024,
            'responseMimeType': 'application/json',
            'responseSchema': _gameSummarySchema,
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

      // Decode JSON response directly (structured output enforces valid JSON)
      final Map<String, dynamic> summaryMap;
      try {
        summaryMap = jsonDecode(text) as Map<String, dynamic>;
      } catch (e) {
        Logger.error('Failed to decode JSON summary response: $e');
        return null;
      }

      if (summaryMap.isEmpty) {
        Logger.error('Empty JSON summary response');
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
