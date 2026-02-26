import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Global configuration for content generation (images, audio).
///
/// This config applies app-wide unless overridden by per-child preferences.
/// Control via environment variables at startup:
///
/// ```bash
/// flutter run --dart-define=ENABLE_IMAGES=true \
///             --dart-define=ENABLE_AUDIO=true
/// ```
///
/// Logic: Both global AND per-child preference must be true to generate:
/// - If ENABLE_IMAGES=false → no images for any child
/// - If child preferences.enableImages=false → no images for that child
/// - If either is false: no images generated
class GenerationConfig {
  /// Whether to generate images globally. Default: true.
  final bool enableImages;

  /// Whether to generate audio narration globally. Default: true.
  final bool enableAudio;

  GenerationConfig({required this.enableImages, required this.enableAudio});

  /// Load configuration from environment variables or .env file.
  ///
  /// Sources (in order of priority):
  /// 1. --dart-define flags
  /// 2. .env file
  /// 3. Platform environment variables
  /// 4. Defaults (true/true)
  ///
  /// Add to .env:
  /// ```
  /// ENABLE_IMAGES=false
  /// ENABLE_AUDIO=false
  /// ```
  ///
  /// Or via flutter run:
  /// ```
  /// flutter run --dart-define=ENABLE_IMAGES=false \
  ///             --dart-define=ENABLE_AUDIO=false
  /// ```
  factory GenerationConfig.fromEnvironment() {
    String getEnvValue(String key, String defaultValue) {
      // Try dart-define first (must use literal string)
      String value;
      if (key == 'ENABLE_IMAGES') {
        value = const String.fromEnvironment('ENABLE_IMAGES', defaultValue: '');
      } else if (key == 'ENABLE_AUDIO') {
        value = const String.fromEnvironment('ENABLE_AUDIO', defaultValue: '');
      } else {
        value = '';
      }
      if (value.isNotEmpty) return value;

      // Try .env file (requires: import 'package:flutter_dotenv/flutter_dotenv.dart')
      // Note: dotenv is loaded in main() before creating GenerationConfig
      value = dotenv.env[key] ?? '';
      if (value.isNotEmpty) return value;

      return defaultValue;
    }

    final enableImages =
        getEnvValue('ENABLE_IMAGES', 'true').toLowerCase() == 'true';
    final enableAudio =
        getEnvValue('ENABLE_AUDIO', 'true').toLowerCase() == 'true';

    return GenerationConfig(
      enableImages: enableImages,
      enableAudio: enableAudio,
    );
  }

  /// Default config with both features enabled.
  static final GenerationConfig defaultConfig = GenerationConfig(
    enableImages: true,
    enableAudio: true,
  );

  @override
  String toString() =>
      'GenerationConfig(enableImages: $enableImages, enableAudio: $enableAudio)';
}
