import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
  int _currentApiKeyIndex = 0;
  int _currentImageKeyIndex = 0;
  static const String _geminiApiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  GenerativeAIService({required String apiKey, List<String>? imageApiKeys})
    : _apiKeys = [apiKey],
      _imageApiKeys = (imageApiKeys != null && imageApiKeys.isNotEmpty)
          ? imageApiKeys
          : [apiKey];

  /// Constructor for multiple API keys with round-robin rotation
  GenerativeAIService.withKeys({
    required List<String> apiKeys,
    List<String>? imageApiKeys,
  }) : assert(apiKeys.isNotEmpty, 'At least one API key is required'),
       _apiKeys = apiKeys,
       _imageApiKeys = (imageApiKeys != null && imageApiKeys.isNotEmpty)
           ? imageApiKeys
           : apiKeys;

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
    'required': [
      'performance_stats',
      'recommendations',
      'narrative',
      'domain_insights',
    ],
    'properties': {
      'performance_stats': {'type': 'string'},
      'recommendations': {'type': 'string'},
      'narrative': {'type': 'string'},
      'domain_insights': {'type': 'string'},
    },
  };

  // ─────────────────────────────────────────────────────────────────────────────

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
            'maxOutputTokens': 8192,
            'responseMimeType': 'application/json',
            'responseSchema': _outlineSchema,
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
  Future<StoryModel?> _generateStoryNarrativeInternal(
    StoryOutline outline,
    GamePreferences preferences,
  ) async {
    try {
      Logger.info('Generating narrative for ${outline.title}...');

      final prompt = _buildNarrativePrompt(outline, preferences);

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
            'maxOutputTokens': 8192,
            'responseMimeType': 'application/json',
            'responseSchema': _narrativeSchema,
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
  /// different API keys for parallelization. Uses full narrative text to ensure
  /// images match the story content, not just outline summaries.
  /// Returns images in page order.
  Future<List<String?>> generateStoryImagesParallel(
    StoryOutline outline,
    StoryModel narrative,
    GamePreferences preferences,
  ) async {
    try {
      Logger.info(
        'Preparing parallel image generation with full narrative context...',
      );

      // Sort outline and narrative pages by page number
      final sortedOutlinePages = List<OutlinePage>.from(outline.pages)
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
      final sortedNarrativePages = List<StoryPage>.from(narrative.pages)
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

      // Validate page count match
      if (sortedOutlinePages.length != sortedNarrativePages.length) {
        Logger.warning(
          'Page count mismatch: outline has ${sortedOutlinePages.length} pages, narrative has ${sortedNarrativePages.length} pages',
        );
      }

      // Split into 2 batches
      final pageCount = sortedOutlinePages.length;
      final midpoint = (pageCount / 2).ceil();
      Logger.info(
        'Splitting $pageCount pages into 2 batches: Batch 1 ($midpoint pages), Batch 2 (${pageCount - midpoint} pages)',
      );

      final culturalSetting = _inferCulturalSetting(
        preferences.deviceCountry,
        preferences.motherTongue,
      );

      // Generate batches in parallel - pass both outline and narrative pages
      final results = await Future.wait([
        _generateImageBatch(
          sortedOutlinePages.sublist(0, midpoint),
          sortedNarrativePages.sublist(0, midpoint),
          _imageApiKeys[0],
          startPageNumber: 1,
          batchName: 'Batch 1',
          outline: outline,
          culturalSetting: culturalSetting,
        ),
        _generateImageBatch(
          sortedOutlinePages.sublist(midpoint),
          sortedNarrativePages.sublist(midpoint),
          _imageApiKeys.length > 1 ? _imageApiKeys[1] : _imageApiKeys[0],
          startPageNumber: midpoint + 1,
          batchName: 'Batch 2',
          outline: outline,
          culturalSetting: culturalSetting,
        ),
      ]);

      // Combine results preserving order
      final imageUrls = [...results[0], ...results[1]];

      if (imageUrls.length != pageCount) {
        Logger.warning(
          'Image count mismatch: expected $pageCount, got ${imageUrls.length}',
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
  /// Uses both outline pages (for structure) and narrative pages (for actual content).
  /// Results are returned in the same order as input pages.
  Future<List<String?>> _generateImageBatch(
    List<OutlinePage> outlinePages,
    List<StoryPage> narrativePages,
    String apiKey, {
    required int startPageNumber,
    required String batchName,
    required StoryOutline outline,
    required String culturalSetting,
  }) async {
    try {
      Logger.info(
        '$batchName: Starting generation of ${outlinePages.length} images with narrative context...',
      );

      final results = <String?>[];

      for (int i = 0; i < outlinePages.length; i++) {
        final pageNumber = startPageNumber + i;
        try {
          final outlinePage = outlinePages[i];
          final narrativePage = i < narrativePages.length
              ? narrativePages[i]
              : null;

          if (narrativePage == null) {
            Logger.warning(
              '$batchName: Page $pageNumber has no narrative text - skipping',
            );
            results.add(null);
            continue;
          }

          final prompt = _buildConsistentImagePrompt(
            narrativePage,
            outlinePage,
            outline,
            pageNumber,
            culturalSetting,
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
        '$batchName: Complete (${results.where((r) => r != null).length}/${outlinePages.length} successful)',
      );
      return results;
    } catch (e) {
      Logger.error('$batchName: Batch processing failed: $e');
      return List<String?>.filled(outlinePages.length, null);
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
            'aspectRatio': '16:9',
            'outputPixelRatio': '1280x896',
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

  /// Build a prompt optimized for Imagen 4.0 with character consistency.
  /// Uses full narrative text instead of outline summary for accurate scene rendering.
  String _buildConsistentImagePrompt(
    StoryPage narrativePage,
    OutlinePage outlinePage,
    StoryOutline outline,
    int pageNumber,
    String culturalSetting,
  ) {
    // ALL characters with full descriptions (for neural consistency)
    final allCharactersBlock = outline.characters
        .map(
          (c) =>
              '''${c.name}:
  - Appearance: ${c.appearance}
  - Personality: ${c.personality}
  - Role: ${c.role}''',
        )
        .join('\n\n');

    // Find which characters appear in this narrative
    final narrativeText = narrativePage.text.toLowerCase();
    final charactersOnThisPage = outline.characters
        .where((c) => narrativeText.contains(c.name.toLowerCase()))
        .toList();

    final featuredCharactersBlock = charactersOnThisPage.isEmpty
        ? 'All characters as they appear in the narrative'
        : charactersOnThisPage
              .map((c) => '- ${c.name}: ${c.appearance}')
              .join('\n');

    return '''${outline.artStyleInstruction}

=== STORY UNIVERSE ===
All characters introduced in this story (maintain their appearance consistently):
$allCharactersBlock

=== THIS PAGE (PAGE $pageNumber) ===
NARRATIVE TEXT (what is happening):
"${narrativePage.text}"

FEATURED CHARACTERS ON THIS PAGE:
$featuredCharactersBlock

SCENE CONTEXT & ATMOSPHERE:
${outlinePage.sceneContext}

PAGE FOCUS/SUMMARY:
${outlinePage.summary}

VISUAL STYLE SEED: ${outline.visualSeed}

=== CRITICAL INSTRUCTIONS ===
1. NARRATIVE FIRST: Illustrate EXACTLY what is described in the narrative text above
2. CHARACTER CONSISTENCY: Each character MUST look identical to how they appeared on all previous pages
3. CHARACTER INTERACTIONS: Show characters actively engaging as described in the narrative
   - Their emotions and body language MUST match their actions in the text
   - If two characters interact (e.g., "Kiko hugs Putri"), show that embrace/interaction clearly
4. MESSAGE CLARITY: The visual narrative should be 100% clear to a child - what's happening, who's involved, what emotion/action
5. SINGLE SCENE: Show ONE clear moment in time from this narrative, not multiple moments
6. OBJECT & ACTION ACCURACY: Include all objects, animals, or actions mentioned in the narrative
7. DO NOT INCLUDE: Characters not mentioned in the narrative, dialogue text, letters, or numbers
8. COMPOSITION: Landscape (16:9 aspect ratio), children's book illustration style, ages 3-8 appropriate
9. COLOR PALETTE: ${outline.colorPalette}
10. CULTURAL AUTHENTICITY: Render the scene as a genuine $culturalSetting setting with culturally accurate details, architecture, clothing, food, and objects that reflect the local environment

REMINDER: If a character is NOT mentioned in the narrative above, DO NOT render them on this page.
''';
  }

  /// Build the prompt for story outline generation
  String _buildOutlinePrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final culturalSetting = _inferCulturalSetting(
      preferences.deviceCountry,
      preferences.motherTongue,
    );

    return '''You are a creative children's story architect. Create a story outline for ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Themes: $themes
- Values: $values
- Difficulty: ${preferences.difficulty}
- Cultural Setting: $culturalSetting
- Pages: 5-8 pages
${contextTag != null ? '- Context: $contextTag' : ''}

INSTRUCTIONS:
1. Create a compelling title and description
2. Define characters with EXTREMELY detailed physical descriptions for visual consistency
3. Include protagonist, supporting characters, and optionally a mentor/sidekick
4. Specify art style and color palette for image generation
5. Create 5-8 page outlines with plot summaries and detailed scene descriptions
6. Each page should advance the story with clear visual moments
7. Set the story authentically in the specified cultural setting with recognizable places, culturally familiar objects, food, and customs
8. End with a positive moral or lesson about $values

IMPORTANT: Describe character appearance in extreme detail (age, skin tone, hair style and color, clothing, distinctive features) so images can maintain consistency. Ensure all cultural details feel authentic and locally recognizable.

Generate the story outline now.''';
  }

  // ─── Age group helpers ────────────────────────────────────────────────────

  /// Calculate the child's current age in whole years from their date of birth.
  ///
  /// Returns null when [dob] is null.
  int? _calculateAge(DateTime? dob) {
    if (dob == null) return null;
    return DateTime.now().difference(dob).inDays ~/ 365;
  }

  /// Resolve the age group string used to select the narrative prompt variant.
  ///
  /// Returns `'toddler'` for ages under 5 (or when DOB is unavailable) and
  /// `'early_childhood'` for ages 5 and above.
  String _extractAgeGroup(GamePreferences preferences) {
    final age = _calculateAge(preferences.dob);
    if (age == null || age < 5) return 'toddler';
    return 'early_childhood';
  }

  /// Infer cultural setting from device country code and language.
  ///
  /// Maps (countryCode, language) pairs to culturally-specific descriptions
  /// used to ground stories in local environments. Falls back to generic
  /// contemporary environment if country is unknown.
  ///
  /// Examples:
  /// - (MY, Malay) → "Malaysian urban (kopitiam, markets, modern homes)"
  /// - (MY, English) → "Modern Malaysian environment"
  /// - (SG, Tamil) → "Singapore Tamil community setting"
  /// - (ID, Indonesian) → "Indonesian village and urban"
  /// - (null, any) → "Contemporary, general environment"
  String _inferCulturalSetting(String? countryCode, String? language) {
    if (countryCode == null || countryCode.isEmpty) {
      return 'Contemporary, general environment';
    }

    final country = countryCode.toUpperCase();
    final lang = language?.toLowerCase() ?? '';

    // Southeast Asian mappings
    if (country == 'MY') {
      // Malaysia
      if (lang.contains('malay')) {
        return 'Malaysian urban (kopitiam, markets, modern homes) with authentic Malay cultural details';
      }
      return 'Modern Malaysian environment';
    }
    if (country == 'SG') {
      // Singapore
      if (lang.contains('tamil')) {
        return 'Singapore Tamil community setting with multicultural urban elements';
      }
      if (lang.contains('malay')) {
        return 'Singapore with Malay cultural elements';
      }
      if (lang.contains('mandarin') || lang.contains('chinese')) {
        return 'Singapore with Chinese cultural elements';
      }
      return 'Modern Singapore urban environment';
    }
    if (country == 'ID') {
      // Indonesia
      if (lang.contains('indonesian') || lang.contains('indonesisch')) {
        return 'Indonesian village and urban environment with traditional culture';
      }
      return 'Contemporary Indonesian environment';
    }
    if (country == 'TH') {
      // Thailand
      if (lang.contains('thai')) {
        return 'Thai rural and urban environments with authentic Thai cultural details';
      }
      return 'Contemporary Thai environment';
    }
    if (country == 'PH') {
      // Philippines
      if (lang.contains('tagalog') || lang.contains('filipino')) {
        return 'Philippine urban and provincial environment with Filipino culture';
      }
      return 'Contemporary Philippine environment';
    }
    if (country == 'VN') {
      // Vietnam
      if (lang.contains('vietnamese')) {
        return 'Vietnamese street markets, villages, and urban settings with local details';
      }
      return 'Contemporary Vietnamese environment';
    }
    if (country == 'IN') {
      // India
      if (lang.contains('hindi')) {
        return 'Indian urban and rural settings with authentic Hindi cultural elements';
      }
      if (lang.contains('tamil')) {
        return 'South Indian Tamil environment with local cultural elements';
      }
      return 'Contemporary Indian environment';
    }
    if (country == 'PK') {
      // Pakistan
      if (lang.contains('urdu')) {
        return 'Pakistani urban and village settings with authentic Urdu culture';
      }
      return 'Contemporary Pakistani environment';
    }
    if (country == 'BD') {
      // Bangladesh
      if (lang.contains('bengali')) {
        return 'Bangladeshi urban and rural environment with authentic Bengali culture';
      }
      return 'Contemporary Bangladeshi environment';
    }
    if (country == 'AE') {
      // United Arab Emirates
      if (lang.contains('arabic')) {
        return 'UAE modern urban setting with authentic Arabic cultural elements';
      }
      return 'Contemporary UAE environment';
    }
    if (country == 'SA') {
      // Saudi Arabia
      if (lang.contains('arabic')) {
        return 'Saudi Arabian environment with authentic Arabic cultural details';
      }
      return 'Contemporary Saudi Arabian environment';
    }
    if (country == 'EG') {
      // Egypt
      if (lang.contains('arabic')) {
        return 'Egyptian urban and village settings with authentic Arabic culture';
      }
      return 'Contemporary Egyptian environment';
    }

    // Default fallback for unmapped countries
    return 'Contemporary, general environment';
  }

  // ─────────────────────────────────────────────────────────────────────────────

  /// Build the prompt for narrative expansion.
  ///
  /// Dispatches to the appropriate age-group variant based on the child's DOB
  /// stored in [preferences].
  String _buildNarrativePrompt(
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    final ageGroup = _extractAgeGroup(preferences);
    Logger.info('Narrative prompt: age group = $ageGroup');
    if (ageGroup == 'toddler') {
      return _buildNarrativePromptForToddlers(outline, preferences);
    }
    return _buildNarrativePromptForEarlyChildhood(outline, preferences);
  }

  /// Narrative prompt for toddlers (ages 2–4).
  ///
  /// Uses very short sentences, repetitive patterns, and simple concepts.
  /// Requests 20–40 words per page and limits vocabulary to 3–5 easy words.
  String _buildNarrativePromptForToddlers(
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    final characterBlock = outline.characters
        .map((c) => '${c.name}: ${c.appearance}, ${c.personality}')
        .join('\n');

    final pageSummaries = outline.pages
        .map((p) => 'Page ${p.pageNumber}: ${p.summary}')
        .join('\n');

    final culturalSetting = _inferCulturalSetting(
      preferences.deviceCountry,
      preferences.motherTongue,
    );

    return '''Expand this story outline into a simple picture-book narrative for toddlers (ages 2-4).

OUTLINE:
Title: ${outline.title}
Description: ${outline.description}

CHARACTERS (maintain these exactly):
$characterBlock

PAGES TO EXPAND:
$pageSummaries

INSTRUCTIONS:
1. Write 20-40 words per page only — short and sweet
2. Use very short sentences of 3-5 words each
3. Repeat key words and phrases across pages to build familiarity
4. Focus on concrete, familiar concepts: colors, animals, simple emotions, basic actions
5. Language: ${preferences.motherTongue}
6. Make it playful, warm, and reassuring
7. Set the story authentically in a $culturalSetting environment with locally-recognizable objects, places, and cultural references a child might see
8. Build toward a simple lesson about ${preferences.values?.join(", ") ?? "kindness"}
9. Extract 3-5 vocabulary words from the story for learning

VOCABULARY EXTRACTION CRITERIA:
- Select only simple, concrete nouns or basic verbs (e.g., jump, red, bird)
- Easy level only: 4-6 characters (level 1)
- Exclude common words (the, and, is, a, etc.)
- Provide a very simple definition in ${preferences.motherTongue}
- Use the exact sentence from the story text as the example

Expand the story now.''';
  }

  /// Narrative prompt for early childhood (ages 5–7).
  ///
  /// Uses richer language, fuller sentences, and a wider vocabulary range.
  /// Requests 50–100 words per page and vocabulary across all difficulty tiers.
  String _buildNarrativePromptForEarlyChildhood(
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    final characterBlock = outline.characters
        .map((c) => '${c.name}: ${c.appearance}, ${c.personality}')
        .join('\n');

    final pageSummaries = outline.pages
        .map((p) => 'Page ${p.pageNumber}: ${p.summary}')
        .join('\n');

    final culturalSetting = _inferCulturalSetting(
      preferences.deviceCountry,
      preferences.motherTongue,
    );

    return '''Expand this story outline into full narrative text for early readers (ages 5-7).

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
4. Keep age-appropriate (5-7 years) and fun
5. Create smooth transitions between pages
6. Set the story authentically in a $culturalSetting environment with locally-recognizable places, food, objects, and cultural customs
7. Build toward the story's lesson about ${preferences.values?.join(", ") ?? "kindness"}
8. Extract 8-12 vocabulary words from the story for learning

VOCABULARY EXTRACTION CRITERIA:
- Select meaningful nouns, verbs, or adjectives from the narrative
- Word length: Easy (4-6 chars, level 1), Medium (7-9 chars, level 2), Hard (10+ chars, level 3)
- Exclude common words (the, and, is, a, etc.)
- Include diverse difficulty levels
- Provide definition in ${preferences.motherTongue}
- Use example sentence from the actual story text

Expand the story now.''';
  }

  /// Parse outline response from Gemini (JSON structured output)
  StoryOutline? _parseOutlineResponse(
    String response,
    GamePreferences preferences,
  ) {
    try {
      // Decode JSON response directly (structured output enforces valid JSON)
      final Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(response) as Map<String, dynamic>;
      } catch (e) {
        Logger.error('Failed to decode JSON outline response: $e');
        Logger.error(
          'Response preview: ${response.length > 150 ? response.substring(0, 150) : response}',
        );
        return null;
      }

      if (decoded.isEmpty) {
        Logger.error('Empty JSON outline response');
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

  /// Parse narrative response from Gemini (JSON structured output)
  StoryModel? _parseNarrativeResponse(
    String response,
    StoryOutline outline,
    GamePreferences preferences,
  ) {
    try {
      // Decode JSON response directly (structured output enforces valid JSON)
      final Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(response) as Map<String, dynamic>;
      } catch (e) {
        Logger.error('Failed to decode JSON narrative response: $e');
        Logger.error(
          'Response preview: ${response.length > 150 ? response.substring(0, 150) : response}',
        );
        return null;
      }

      if (decoded.isEmpty) {
        Logger.error('Empty JSON narrative response');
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

  /// Build the prompt for story generation
  String _buildStoryPrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final difficulty = preferences.difficulty;

    return '''
You are a creative children's story writer. Generate an engaging story for a child named ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Child's Age: Approximately 5-10 years old
- Difficulty Level: $difficulty
- Story Themes: $themes
- Core Values to Highlight: $values
- Story Duration: ${preferences.preferredDurationMinutes ?? 15} minutes reading time
${contextTag != null ? '- Context: $contextTag' : ''}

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
    double totalTracingCompletion = 0;
    int tracingMetricsCount = 0;
    int tapCorrectCount = 0;
    int tapTotalCount = 0;

    for (final metric in gameMetrics) {
      totalWords += metric['total_words'] as int? ?? 0;
      correctWords += metric['correct_words'] as int? ?? 0;
      totalAccuracy += metric['accuracy_percentage'] as double? ?? 0;
      totalTimeSeconds += metric['total_duration_seconds'] as int? ?? 0;

      final startLevel = metric['session_difficulty_start_level'] as int? ?? 2;
      final endLevel = metric['session_difficulty_end_level'] as int? ?? 2;

      minDifficulty = startLevel < minDifficulty ? startLevel : minDifficulty;
      maxDifficulty = endLevel > maxDifficulty ? endLevel : maxDifficulty;

      // Aggregate new tracing metrics
      final wordsDetail = metric['words_detail'] as List<dynamic>? ?? [];
      for (final word in wordsDetail) {
        final tracingCompletion =
            word['tracing_completion_percentage'] as double? ?? 0;
        if (tracingCompletion > 0) {
          totalTracingCompletion += tracingCompletion;
          tracingMetricsCount++;
        }

        final tapCorrect = word['tap_answer_correct'] as bool? ?? false;
        if (tapCorrect) {
          tapCorrectCount++;
        }
        tapTotalCount++;
      }
    }

    final avgAccuracy = gameMetrics.isNotEmpty
        ? totalAccuracy / gameMetrics.length
        : 0;
    final avgTracingCompletion = tracingMetricsCount > 0
        ? totalTracingCompletion / tracingMetricsCount
        : 0;
    final tapAccuracy = tapTotalCount > 0
        ? (tapCorrectCount / tapTotalCount) * 100
        : 0;
    final difficultyProgression = maxDifficulty > minDifficulty
        ? 'improving'
        : maxDifficulty < minDifficulty
        ? 'decreasing'
        : 'stable';

    // Compute domain scores summary string for the prompt
    final languageLiteracy = avgAccuracy;
    final fineMotorScore = avgTracingCompletion;
    final comprehensionScore = tapAccuracy;
    final domainScoresSummary =
        '''
Development Domain Scores (0–100, derived from game data):
- Language & Literacy: ${languageLiteracy.toStringAsFixed(0)}/100  (word accuracy — recognising, reading, decoding)
- Fine Motor Skills:   ${fineMotorScore.toStringAsFixed(0)}/100  (tracing completion — pencil grip, hand-eye coordination)
- Comprehension:       ${comprehensionScore.toStringAsFixed(0)}/100  (tap-question accuracy — understanding meaning, not just recall)
- Persistence & Grit: (see retry behaviour in data — not pre-computed; infer from accuracy vs difficulty)
- Attention Span:      (infer from pace and session completion)
- Learning Growth:     (infer from difficulty progression: $difficultyProgression, level $minDifficulty → $maxDifficulty)''';

    final prompt =
        '''
You are an early-childhood development specialist producing a parent dashboard report.

Child: $childName
Game: Vocabulary Trace + Confirm (child traces dotted words, then selects correct meaning from 3 options)
Sessions analysed: ${gameMetrics.length}
Total words practised: $totalWords | Correct: $correctWords | Accuracy: ${avgAccuracy.toStringAsFixed(1)}%
Difficulty: Level $minDifficulty → $maxDifficulty ($difficultyProgression)
Practice time: ${(totalTimeSeconds / 60).toStringAsFixed(1)} minutes

$domainScoresSummary

Generate FOUR fields. ALL sections except narrative must be in ENGLISH.

performance_stats:
  Plain-language 3–5 sentence summary of the child\'s performance.
  Reference the domain scores. Highlight both strengths and areas to grow.
  No bullet points. Suitable for a parent with no educational background.

recommendations:
  Provide 3–4 concrete digital parenting guidance actions.
  Grounded in positive parenting, responsive parenting, and early-literacy research.
  Each action should be practical and offline (not just "play more games").
  Reference which domain score motivates each action.
  Use a clear bullet or numbered format.
  Example tone: "Because fine motor scores are below 60, try 10 minutes of playdough
  or dot-to-dot drawing together before a screen session."

domain_insights:
  One sentence per domain (max 6 domains) explaining what that score means for
  the child\'s real-world learning in plain parent language.
  Format: "Domain Name (score/100): what it means."
  Example: "Fine Motor Skills (72/100): Your child traces letters with good
  control — this skill supports handwriting readiness."

narrative:
  2–3 warm, encouraging sentences written in $language, addressed directly to
  $childName by name. Celebrate a specific strength from the data. No parenting
  advice here — this is for the child to hear.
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
            'maxOutputTokens': 1536,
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
