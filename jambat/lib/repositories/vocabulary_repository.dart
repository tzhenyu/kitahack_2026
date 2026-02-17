import '../models/vocabulary_word.dart';

/// Abstract repository for vocabulary-related data operations.
abstract class VocabularyRepository {
  /// Fetches vocabulary words associated with a story.
  ///
  /// Returns null if story not found or has no vocabulary data.
  Future<List<VocabularyWord>?> fetchVocabularyForStory(String storyId);

  /// Saves vocabulary game session metrics to Firestore.
  ///
  /// Stores game performance data for AI difficulty recommendations.
  Future<void> saveVocabSessionLog({
    required String parentUid,
    required String childId,
    required String sessionId,
    required String storyId,
    required int sessionDifficultyStartLevel,
    required int sessionDifficultyEndLevel,
    required int totalWords,
    required int correctWords,
    required int failedWords,
    required double accuracyPercentage,
    required int totalDurationSeconds,
    required List<Map<String, dynamic>> wordsDetail,
  });

  /// Gets last N vocabulary game logs for a child.
  ///
  /// Used to analyze performance and recommend difficulty adjustments.
  Future<List<Map<String, dynamic>>> getRecentVocabGameLogs(
    String parentUid,
    String childId,
    int limit,
  );
}
