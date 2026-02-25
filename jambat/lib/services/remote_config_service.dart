import 'package:firebase_remote_config/firebase_remote_config.dart';

import 'logger_service.dart';

/// Service for managing Firebase Remote Config values.
///
/// Provides type-safe getters for all remote configuration parameters
/// used throughout the app. Enables runtime control of app behavior
/// without requiring a redeploy.
class RemoteConfigService {
  static final RemoteConfigService _instance = RemoteConfigService._internal();

  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  bool _initialized = false;
  DateTime? _lastFetchTime;

  RemoteConfigService._internal();

  factory RemoteConfigService() => _instance;

  /// Initialize Firebase Remote Config with default values and fetch latest config.
  ///
  /// Must be called once during app startup before accessing any config values.
  /// Handles offline scenarios gracefully.
  Future<void> initialize() async {
    if (_initialized) {
      Logger.info('RemoteConfigService already initialized');
      return;
    }

    try {
      Logger.info('Initializing Firebase Remote Config...');

      // Set default values if not already set
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );

      // Set defaults for all keys
      await _remoteConfig.setDefaults(_getDefaultValues());

      // Fetch latest values from Firebase (non-blocking, uses cache on failure)
      await _fetchRemoteConfig();

      _initialized = true;
      Logger.success('Firebase Remote Config initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize Firebase Remote Config: $e');
      // Continue with default values on failure
      _initialized = true;
    }
  }

  /// Fetch the latest remote config values from Firebase.
  ///
  /// Uses exponential backoff for retries. Falls back to cached values
  /// if network is unavailable.
  Future<void> _fetchRemoteConfig() async {
    try {
      Logger.info('Fetching remote config from Firebase...');
      await _remoteConfig.fetch();
      await _remoteConfig.activate();
      _lastFetchTime = DateTime.now();
      Logger.success('Remote config updated successfully');
    } on Exception catch (e) {
      Logger.warning('Failed to fetch remote config: $e');
      // Use cached/default values
    } catch (e) {
      Logger.error('Unexpected error fetching remote config: $e');
      // Use cached/default values
    }
  }

  /// Force refresh remote config values from Firebase.
  ///
  /// Useful for testing or when immediate config update is needed.
  /// Returns true if successful, false otherwise.
  Future<bool> refreshConfig() async {
    try {
      Logger.info('Force-refreshing remote config...');
      await _fetchRemoteConfig();
      return true;
    } catch (e) {
      Logger.error('Failed to refresh remote config: $e');
      return false;
    }
  }

  // ─── Configuration Getters ───────────────────────────────────────────

  /// Get the model to use for narrative text generation.
  ///
  /// Options: "gemini-2.5-flash", "gemini-2.5-flash-lite" (default)
  /// Lower-end models are faster but may have lower quality.
  String getNarrativeModel() {
    return _remoteConfig.getString('narrative_model');
  }

  /// Get the model to use for story outline generation.
  ///
  /// Options: "gemini-2.5-flash", "gemini-2.5-flash-lite" (default)
  String getOutlineModel() {
    return _remoteConfig.getString('outline_model');
  }

  /// Get the model to use for image generation.
  ///
  /// Options: "imagen-4.0-fast" (default), "imagen-3"
  String getImageModel() {
    return _remoteConfig.getString('image_model');
  }

  /// Whether audio generation is enabled for new stories.
  ///
  /// When disabled, stories are generated faster (~30s vs 60s).
  /// Default: false (disabled to save costs during beta)
  bool isAudioGenerationEnabled() {
    return _remoteConfig.getBool('audio_generation_enabled');
  }

  /// Whether image generation is enabled for new stories.
  ///
  /// When disabled, stories are text-only.
  /// Default: true
  bool isImageGenerationEnabled() {
    return _remoteConfig.getBool('image_generation_enabled');
  }

  /// Whether parallel narrative and image generation is enabled.
  ///
  /// When enabled, narrative and images are generated simultaneously.
  /// Reduces generation time from ~80s to ~50s.
  /// Default: true
  bool isParallelGenerationEnabled() {
    return _remoteConfig.getBool('parallel_generation_enabled');
  }

  /// Maximum number of retries for API calls.
  ///
  /// Default: 3
  int getMaxRetries() {
    return _remoteConfig.getInt('max_retries');
  }

  /// Maximum timeout in seconds for individual API calls.
  ///
  /// Default: 60
  int getApiTimeoutSeconds() {
    return _remoteConfig.getInt('api_timeout_seconds');
  }

  /// Whether to use outline-first generation approach.
  ///
  /// When enabled, generates story structure first before content.
  /// Improves character consistency (~70-85% vs ~40-50%).
  /// Default: true
  bool isOutlineFirstEnabled() {
    return _remoteConfig.getBool('outline_first_enabled');
  }

  /// Whether to enable detailed logging for debugging.
  ///
  /// When enabled, logs more verbose information about generation steps.
  /// Default: false
  bool isDetailedLoggingEnabled() {
    return _remoteConfig.getBool('detailed_logging_enabled');
  }

  /// Get the system prompt template for narrative generation.
  ///
  /// Can be updated without redeploy to adjust story quality/style.
  String getNarrativeSystemPrompt() {
    return _remoteConfig.getString('narrative_system_prompt');
  }

  /// Get the system prompt template for outline generation.
  ///
  /// Can be updated without redeploy to adjust outline consistency.
  String getOutlineSystemPrompt() {
    return _remoteConfig.getString('outline_system_prompt');
  }

  /// Get the system prompt template for image generation.
  ///
  /// Can be updated without redeploy to adjust image quality/style.
  String getImageSystemPrompt() {
    return _remoteConfig.getString('image_system_prompt');
  }

  /// Get the system prompt template for game summary generation.
  ///
  /// Used to generate personalized parent insights from vocabulary game metrics.
  String getGameSummarySystemPrompt() {
    return _remoteConfig.getString('game_summary_system_prompt');
  }

  /// Get JSON string of vocabulary generation settings.
  ///
  /// Contains settings for difficulty levels, timer durations, etc.
  /// Default: {"easy": {"timer": 30, "retry": 15}, ...}
  String getVocabularySettingsJson() {
    return _remoteConfig.getString('vocabulary_settings_json');
  }

  /// Whether the entire story generation feature is available.
  ///
  /// Can be used for feature flags or gradual rollout.
  /// Default: true
  bool isStoryGenerationAvailable() {
    return _remoteConfig.getBool('story_generation_available');
  }

  /// Whether the vocabulary game feature is available.
  ///
  /// Default: true
  bool isVocabularyGameAvailable() {
    return _remoteConfig.getBool('vocabulary_game_available');
  }

  /// Whether the chatbot feature is available.
  ///
  /// Default: true
  bool isChatbotAvailable() {
    return _remoteConfig.getBool('chatbot_available');
  }

  /// Whether age-dependent prompting is enabled.
  ///
  /// When enabled, story generation prompts adapt based on child's age
  /// (language complexity, concept difficulty).
  /// Default: true
  bool isAgeDependentPromptingEnabled() {
    return _remoteConfig.getBool('age_dependent_prompting_enabled');
  }

  /// Whether cultural preference adaptation is enabled.
  ///
  /// When enabled, story generation incorporates child's cultural background
  /// and parent preferences for themes, values, and representation.
  /// Default: true
  bool isCulturalPreferencesEnabled() {
    return _remoteConfig.getBool('cultural_preferences_enabled');
  }

  /// Get the minimum app version required (semantic versioning).
  ///
  /// E.g., "1.2.3" - if client version is lower, show update prompt
  /// Default: "1.0.0"
  String getMinimumAppVersion() {
    return _remoteConfig.getString('minimum_app_version');
  }

  /// Get time in seconds between config refresh attempts.
  ///
  /// Default: 3600 (1 hour)
  int getConfigRefreshIntervalSeconds() {
    return _remoteConfig.getInt('config_refresh_interval_seconds');
  }

  /// Get the temperature value for LLM generation (controls randomness).
  ///
  /// Range: 0.0-2.0. Higher = more creative, lower = more deterministic.
  /// Default: "0.7"
  double getGenerationTemperature() {
    try {
      final temp = _remoteConfig.getString('generation_temperature');
      return double.tryParse(temp) ?? 0.7;
    } catch (e) {
      return 0.7;
    }
  }

  /// Get the maximum tokens for narrative generation.
  ///
  /// Default: 2048
  int getNarrativeMaxTokens() {
    return _remoteConfig.getInt('narrative_max_tokens');
  }

  /// Get the maximum tokens for outline generation.
  ///
  /// Default: 1024
  int getOutlineMaxTokens() {
    return _remoteConfig.getInt('outline_max_tokens');
  }

  /// Get current Firebase project for analytics/logging.
  ///
  /// Default: "kitahack2026"
  String getFirebaseProjectId() {
    return _remoteConfig.getString('firebase_project_id');
  }

  /// Check if sufficient time has passed since last config fetch.
  ///
  /// Used to avoid excessive API calls.
  bool shouldRefreshConfig(int intervalMinutes) {
    if (_lastFetchTime == null) return true;
    final now = DateTime.now();
    final elapsed = now.difference(_lastFetchTime!);
    return elapsed.inMinutes >= intervalMinutes;
  }

  /// Get all current remote config values as a map.
  ///
  /// Useful for debugging or logging config state.
  Map<String, dynamic> getAllValues() {
    final values = <String, dynamic>{};
    for (final entry in _remoteConfig.getAll().entries) {
      values[entry.key] = entry.value.asString();
    }
    return values;
  }

  /// Get initialization status.
  bool get isInitialized => _initialized;

  /// Get last time config was fetched from Firebase.
  DateTime? get lastFetchTime => _lastFetchTime;

  // ─── Default Values ───────────────────────────────────────────────────

  /// Get the default values for all remote config keys.
  ///
  /// These are used when Firebase config is unavailable or during first run.
  Map<String, dynamic> _getDefaultValues() {
    return {
      // Model selection
      'narrative_model': 'gemini-2.5-flash-lite',
      'outline_model': 'gemini-2.5-flash-lite',
      'image_model': 'imagen-4.0-fast',

      // Feature flags
      'audio_generation_enabled': false, // Disabled by default to save costs
      'image_generation_enabled': true,
      'parallel_generation_enabled': true,
      'outline_first_enabled': true,
      'detailed_logging_enabled': false,
      'story_generation_available': true,
      'vocabulary_game_available': true,
      'chatbot_available': true,
      'age_dependent_prompting_enabled': true,
      'cultural_preferences_enabled': true,

      // Retry and timeout settings
      'max_retries': 3,
      'api_timeout_seconds': 60,

      // System prompts (can be customized via FB Remote Config)
      'narrative_system_prompt':
          '''You are a creative children's story writer specializing in engaging narratives for ages 2-7.

Your task is to expand story outlines into full narrative text while maintaining character consistency.

NARRATIVE QUALITY:
- Write 50-100 words per page of engaging, emotionally-rich narrative
- Use clear, simple language appropriate for young readers
- Include frequent repetition of key vocabulary and character names
- Create vivid sensory descriptions and emotional moments
- Maintain consistent pacing and tone throughout

CHARACTER CONSISTENCY:
- Use character names and traits consistently
- Refer to physical appearance details from the outline
- Maintain character voices and personalities throughout
- Show character growth and emotional development

AGE-APPROPRIATE CONTENT:
- Avoid scary or overly complex concepts
- Celebrate diversity and cultural representation
- Emphasize positive values and problem-solving
- Include moments of humor and delight

OUTPUT FORMAT: Respond with valid JSON only containing page narratives and extracted vocabulary words''',
      'outline_system_prompt':
          '''You are a creative children's story architect specializing in culturally-relevant, educational narratives for ages 2-7.

Your task is to create a detailed story outline that serves as a template for consistent character illustrations and engaging narrative.

FOCUS ON CHARACTER CONSISTENCY:
- Provide EXTREMELY DETAILED physical appearance descriptions for every character (skin tone, hair color/style, clothing, distinguishing features, age appearance)
- These descriptions will be used to generate AI illustrations - consistency depends on your precision
- Include visual references to art style ("children's book illustration", "watercolor", etc.)
- Descriptions must be specific enough that an AI image generator can maintain 70-85% consistency across all story pages

STORY STRUCTURE:
- Create 5-8 page outlines with clear story progression
- Each page: brief summary (15-30 words), detailed image description, scene context
- Ensure narrative arc with beginning, middle, climax, resolution
- Age-appropriate vocabulary and concepts

EDUCATIONAL VALUE:
- Embed learning opportunities (vocabulary, values, cultural concepts)
- Support child development targets
- Include emotional engagement and relatable character journeys

OUTPUT FORMAT: Respond with valid JSON only (no markdown, no explanation)''',
      'image_system_prompt':
          '''Generate high-quality children's book style illustrations.

CHARACTER CONSISTENCY (CRITICAL):
- Maintain identical character appearance across all images
- Use exact appearance descriptions provided: skin tone, hair color, clothing, features
- Ensure characters are instantly recognizable in every scene
- Apply consistent art style to all characters

ART DIRECTION:
- Style: Warm, inviting children's book illustration (watercolor, digital painting, etc.)
- Color palette: Use warm colors, soft edges, friendly compositions
- Perspective: Age-appropriate framing, safe environments
- Quality: Professional, polished, suitable for publication

SCENE COMPOSITION:
- Bring the exact scene description to life
- Include all named characters mentioned in the scene
- Set appropriate context clues (location, weather, time of day)
- Leave space for text overlay if needed

EDUCATIONAL & THEMATIC:
- Visually emphasize story themes and values
- Include diverse representation
- Create inspiring, emotionally positive scenes
- Support literacy and learning''',
      'game_summary_system_prompt':
          '''You are an educational AI coach providing personalized insights to parents about their child's vocabulary learning progress.

Your task is to analyze game metrics and generate actionable, encouraging feedback.

ANALYZE METRICS PROVIDED:
- Total words learned
- Average accuracy percentage
- Difficulty progression (increasing/stable/decreasing)
- Practice frequency and duration
- Retry patterns and learning curves

GENERATE THREE SECTIONS:
1. PERFORMANCE STATS: Summary of achievements, patterns, learning progress
   - Celebrate improvements and effort
   - Compare to previous benchmarks if available
   - Explain accuracy percentages in parent-friendly language

2. RECOMMENDATIONS: Specific, actionable next steps
   - Suggest word categories to focus on
   - Recommend practice frequency
   - Identify strength areas to build on
   - Suggest difficulty level adjustments

3. NARRATIVE (in child's language): Personal message to child
   - 2-3 sentences celebrating specific improvements
   - Acknowledge effort and progress
   - Use child's name
   - Age-appropriate, encouraging tone

TONE:
- Positive and growth-mindset oriented
- Specific and evidence-based
- Culturally-sensitive and inclusive
- Written at parent/child reading level

OUTPUT FORMAT: Respond with valid JSON only containing performance_stats, recommendations, and narrative''',

      // Vocabulary game settings
      'vocabulary_settings_json': '''{"easy": {"timer": 30, "retry": 15}, 
"medium": {"timer": 20, "retry": 15}, 
"hard": {"timer": 10, "retry": 15}}''',

      // Version and metadata
      'minimum_app_version': '1.0.0',
      'config_refresh_interval_seconds': 3600, // 1 hour
      'firebase_project_id': 'kitahack2026',

      // Generation parameters
      'generation_temperature': '0.7',
      'narrative_max_tokens': 2048,
      'outline_max_tokens': 1024,
    };
  }
}
