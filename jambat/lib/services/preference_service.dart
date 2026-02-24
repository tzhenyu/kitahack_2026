import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/preferences.dart';
import 'logger_service.dart';

class PreferenceService {
  /// Load mock preferences from assets/preferences.json
  static Future<GamePreferences?> loadMockPreferences() async {
    try {
      Logger.info('Loading mock preferences from assets...');

      final jsonString = await rootBundle.loadString('assets/preferences.json');
      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;

      final prefs = GamePreferences.fromMap(
        jsonMap,
        jsonMap['id'] as String? ?? 'mock_child',
      );
      Logger.info('Mock preferences loaded: ${prefs.name}');

      return prefs;
    } catch (e) {
      Logger.error('Failed to load mock preferences: $e');
      return null;
    }
  }

  /// Create a fallback/default preferences object
  static GamePreferences createDefaultPreferences({
    String? childId,
    bool enableAudio = false,
  }) {
    return GamePreferences(
      id: childId ?? 'default_child',
      name: 'Child',
      motherTongue: 'English',
      values: const ['Kindness', 'Curiosity'],
      difficulty: 'medium',
      themes: const ['adventure', 'learning'],
      contentType: 'storybook',
      preferredDurationMinutes: 15,
      enableAudio: enableAudio,
    );
  }

  /// Merge preferences with defaults (useful for partial updates)
  static GamePreferences mergePreferences(
    GamePreferences? base,
    GamePreferences defaults,
  ) {
    if (base == null) return defaults;

    return GamePreferences(
      id: base.id,
      name: base.name,
      dob: base.dob,
      avatarUrl: base.avatarUrl,
      motherTongue: base.motherTongue ?? defaults.motherTongue,
      values: base.values ?? defaults.values,
      tripContext: base.tripContext,
      createdAt: base.createdAt,
      isActive: base.isActive,
      difficulty: base.difficulty,
      themes: base.themes.isNotEmpty ? base.themes : defaults.themes,
      contentType: base.contentType,
      preferredDurationMinutes:
          base.preferredDurationMinutes ?? defaults.preferredDurationMinutes,
      favoritedTopics: base.favoritedTopics,
      enableAudio: base.enableAudio,
    );
  }
}
