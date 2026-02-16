import 'package:flutter_tts/flutter_tts.dart';
import 'logger_service.dart';

/// Service for text-to-speech pronunciation of vocabulary words.
///
/// Uses flutter_tts to speak words and definitions.
/// Supports English and Malay languages.
class TextToSpeechService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  /// Initialize TTS engine with default settings.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setSpeechRate(0.5); // Slower for learning
      await _flutterTts.setPitch(1.0);

      _isInitialized = true;
      Logger.success('TTS service initialized');
    } catch (e) {
      Logger.error('Failed to initialize TTS: $e');
    }
  }

  /// Speak a vocabulary word.
  ///
  /// language: Language code (e.g., 'en', 'ms', 'ar')
  /// If language not supported, silently fails.
  Future<void> speakWord(String word, String languageCode) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      // Check if language is supported
      if (!_isSupportedLanguage(languageCode)) {
        Logger.warning(
          'Language $languageCode not supported for TTS, skipping',
        );
        return;
      }

      await _flutterTts.setLanguage(_mapLanguageCode(languageCode));
      await _flutterTts.speak(word);

      Logger.info('Speaking word: $word (language: $languageCode)');
    } catch (e) {
      Logger.error('Failed to speak word: $e');
    }
  }

  /// Speak a definition text.
  Future<void> speakDefinition(String definition, String languageCode) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      if (!_isSupportedLanguage(languageCode)) {
        Logger.warning(
          'Language $languageCode not supported for TTS, skipping',
        );
        return;
      }

      await _flutterTts.setLanguage(_mapLanguageCode(languageCode));
      await _flutterTts.speak(definition);

      Logger.info('Speaking definition (language: $languageCode)');
    } catch (e) {
      Logger.error('Failed to speak definition: $e');
    }
  }

  /// Stop current speech.
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      Logger.error('Failed to stop TTS: $e');
    }
  }

  /// Check if language is supported.
  ///
  /// Currently supports: English (en), Malay (ms)
  bool _isSupportedLanguage(String languageCode) {
    const supportedLanguages = ['en', 'ms'];
    return supportedLanguages.contains(languageCode.toLowerCase());
  }

  /// Map language code to flutter_tts format.
  String _mapLanguageCode(String code) {
    switch (code.toLowerCase()) {
      case 'en':
        return 'en-US';
      case 'ms':
        return 'ms-MY';
      default:
        return 'en-US'; // Fallback
    }
  }

  /// Dispose TTS resources.
  void dispose() {
    _flutterTts.stop();
  }
}
