import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'logger_service.dart';

/// Service that fetches and caches Firebase Remote Config values.
///
/// Provides typed getters for all AI generation parameters so they can
/// be updated remotely without a new app release.
class RemoteConfigService {
  final FirebaseRemoteConfig _remoteConfig;

  // Remote Config parameter keys
  static const String _geminiTextModelKey = 'gemini_text_model';
  static const String _imagenModelKey = 'imagen_model';
  static const String _geminiTtsModelKey = 'gemini_tts_model';
  static const String _generationTemperatureKey = 'generation_temperature';
  static const String _generationTopPKey = 'generation_top_p';
  static const String _textGenerationMaxTokensKey =
      'text_generation_max_tokens';
  static const String _narrativeGenerationMaxTokensKey =
      'narrative_generation_max_tokens';
  static const String _summaryGenerationMaxTokensKey =
      'summary_generation_max_tokens';
  static const String _audioMaxConcurrentKey = 'audio_max_concurrent';
  static const String _audioMaxRetriesKey = 'audio_max_retries';

  // Default values matching current hardcoded constants
  static const Map<String, dynamic> _defaults = {
    _geminiTextModelKey: 'gemini-2.5-flash-lite',
    _imagenModelKey: 'imagen-4.0-fast-generate-001',
    _geminiTtsModelKey: 'gemini-2.5-flash-preview-tts',
    _generationTemperatureKey: 0.7,
    _generationTopPKey: 0.95,
    _textGenerationMaxTokensKey: 2048,
    _narrativeGenerationMaxTokensKey: 3000,
    _summaryGenerationMaxTokensKey: 1024,
    _audioMaxConcurrentKey: 3,
    _audioMaxRetriesKey: 3,
  };

  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
    : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  /// Initializes Remote Config with defaults and fetches latest values.
  ///
  /// Falls back to defaults if fetch fails, so generation always has
  /// sensible values available.
  Future<void> initialize() async {
    try {
      await _remoteConfig.setDefaults(_defaults);
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await _remoteConfig.fetchAndActivate();
      Logger.info('Remote Config initialized successfully');
    } catch (e) {
      Logger.warning('Remote Config fetch failed, using defaults: $e');
    }
  }

  /// Gemini model used for text (outline, narrative, story) generation.
  String get geminiTextModel =>
      _remoteConfig.getString(_geminiTextModelKey).isNotEmpty
          ? _remoteConfig.getString(_geminiTextModelKey)
          : _defaults[_geminiTextModelKey] as String;

  /// Imagen model used for image generation.
  String get imagenModel =>
      _remoteConfig.getString(_imagenModelKey).isNotEmpty
          ? _remoteConfig.getString(_imagenModelKey)
          : _defaults[_imagenModelKey] as String;

  /// Gemini TTS model used for audio generation.
  String get geminiTtsModel =>
      _remoteConfig.getString(_geminiTtsModelKey).isNotEmpty
          ? _remoteConfig.getString(_geminiTtsModelKey)
          : _defaults[_geminiTtsModelKey] as String;

  /// Sampling temperature for generative text requests.
  double get generationTemperature =>
      _remoteConfig.getDouble(_generationTemperatureKey) != 0.0
          ? _remoteConfig.getDouble(_generationTemperatureKey)
          : _defaults[_generationTemperatureKey] as double;

  /// Top-P nucleus sampling value for generative text requests.
  double get generationTopP =>
      _remoteConfig.getDouble(_generationTopPKey) != 0.0
          ? _remoteConfig.getDouble(_generationTopPKey)
          : _defaults[_generationTopPKey] as double;

  /// Max output tokens for outline and story text generation.
  int get textGenerationMaxTokens {
    final value = _remoteConfig.getInt(_textGenerationMaxTokensKey);
    return value > 0 ? value : _defaults[_textGenerationMaxTokensKey] as int;
  }

  /// Max output tokens for narrative expansion generation.
  int get narrativeGenerationMaxTokens {
    final value = _remoteConfig.getInt(_narrativeGenerationMaxTokensKey);
    return value > 0
        ? value
        : _defaults[_narrativeGenerationMaxTokensKey] as int;
  }

  /// Max output tokens for game summary generation.
  int get summaryGenerationMaxTokens {
    final value = _remoteConfig.getInt(_summaryGenerationMaxTokensKey);
    return value > 0
        ? value
        : _defaults[_summaryGenerationMaxTokensKey] as int;
  }

  /// Maximum number of audio pages processed concurrently.
  int get audioMaxConcurrent {
    final value = _remoteConfig.getInt(_audioMaxConcurrentKey);
    return value > 0 ? value : _defaults[_audioMaxConcurrentKey] as int;
  }

  /// Maximum retry attempts for audio generation on rate-limit errors.
  int get audioMaxRetries {
    final value = _remoteConfig.getInt(_audioMaxRetriesKey);
    return value > 0 ? value : _defaults[_audioMaxRetriesKey] as int;
  }
}
