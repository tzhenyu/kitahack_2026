import '../models/child_profile.dart';
import '../repositories/vocabulary_repository.dart';
import 'logger_service.dart';

/// Service for analyzing vocabulary game performance and recommending difficulty adjustments.
class VocabularyDifficultyService {
  final VocabularyRepository _vocabularyRepository;

  VocabularyDifficultyService({
    required VocabularyRepository vocabularyRepository,
  }) : _vocabularyRepository = vocabularyRepository;

  /// Recommends difficulty level based on recent game performance.
  ///
  /// Analyzes past 5-10 games and returns recommended starting difficulty:
  /// - High accuracy (90%+, avg <15s/word) → Recommend increase
  /// - Low accuracy (<60%, frequent retries) → Recommend decrease
  /// - Medium accuracy (60-90%) → Keep current
  /// - First session → Use default from ChildProfile
  ///
  /// Returns difficulty level (1=easy, 2=medium, 3=hard).
  Future<int> recommendDifficultyLevel(
    String parentUid,
    String childId,
    ChildProfile childProfile,
  ) async {
    try {
      // Check if auto-adjust is enabled
      if (childProfile.vocabGameAutoAdjustEnabled == false) {
        Logger.info('Auto-adjust disabled, using manual difficulty');
        return childProfile.vocabGameDifficulty ?? 2;
      }

      // Fetch recent game logs (last 5-10 games)
      final recentLogs = await _vocabularyRepository.getRecentVocabGameLogs(
        parentUid,
        childId,
        10,
      );

      if (recentLogs.isEmpty) {
        Logger.info('No game history, using default difficulty');
        return childProfile.vocabGameDifficulty ?? 2;
      }

      Logger.info('Analyzing ${recentLogs.length} recent games');

      // Calculate metrics
      var totalAccuracy = 0.0;
      var totalAvgTime = 0.0;
      var totalRetries = 0;
      var totalWords = 0;

      for (final log in recentLogs) {
        totalAccuracy += log['accuracy_percentage'] as double? ?? 0.0;

        final wordsDetail = log['words_detail'] as List<dynamic>? ?? [];
        for (final word in wordsDetail) {
          final wordMap = word as Map<String, dynamic>;
          totalAvgTime += wordMap['time_taken_seconds'] as int? ?? 0;
          totalRetries += wordMap['retry_count'] as int? ?? 0;
          totalWords++;
        }
      }

      final avgAccuracy = totalAccuracy / recentLogs.length;
      final avgTimePerWord = totalWords > 0 ? totalAvgTime / totalWords : 0.0;
      final avgRetryRate = totalWords > 0 ? totalRetries / totalWords : 0.0;

      Logger.info(
        'Performance metrics: accuracy=$avgAccuracy%, avgTime=${avgTimePerWord}s, retryRate=$avgRetryRate',
      );

      // Get current difficulty level
      final currentDifficulty = childProfile.vocabGameDifficulty ?? 2;

      // Apply recommendation rules
      int recommendedDifficulty;

      if (avgAccuracy >= 90 && avgTimePerWord <= 15) {
        // High performance - recommend increase
        recommendedDifficulty = (currentDifficulty + 1).clamp(1, 3);
        Logger.info('High performance - recommending difficulty increase');
      } else if (avgAccuracy < 60 || avgRetryRate > 0.5) {
        // Low performance - recommend decrease
        recommendedDifficulty = (currentDifficulty - 1).clamp(1, 3);
        Logger.info('Low performance - recommending difficulty decrease');
      } else {
        // Medium performance - keep current
        recommendedDifficulty = currentDifficulty;
        Logger.info('Medium performance - keeping current difficulty');
      }

      return recommendedDifficulty;
    } catch (e) {
      Logger.error('Failed to recommend difficulty level: $e');
      // Fallback to default
      return childProfile.vocabGameDifficulty ?? 2;
    }
  }

  /// Gets performance summary for display in parent dashboard.
  ///
  /// Returns map with:
  /// - accuracy: Average accuracy percentage
  /// - avgTimePerWord: Average time per word in seconds
  /// - totalGames: Number of games played
  /// - recommendedDifficulty: Recommended difficulty level
  Future<Map<String, dynamic>> getPerformanceSummary(
    String parentUid,
    String childId,
    ChildProfile childProfile,
  ) async {
    try {
      final recentLogs = await _vocabularyRepository.getRecentVocabGameLogs(
        parentUid,
        childId,
        10,
      );

      if (recentLogs.isEmpty) {
        return {
          'accuracy': 0.0,
          'avgTimePerWord': 0.0,
          'totalGames': 0,
          'recommendedDifficulty': childProfile.vocabGameDifficulty ?? 2,
          'trend': 'no_data',
        };
      }

      var totalAccuracy = 0.0;
      var totalAvgTime = 0.0;
      var totalWords = 0;

      for (final log in recentLogs) {
        totalAccuracy += log['accuracy_percentage'] as double? ?? 0.0;

        final wordsDetail = log['words_detail'] as List<dynamic>? ?? [];
        for (final word in wordsDetail) {
          final wordMap = word as Map<String, dynamic>;
          totalAvgTime += wordMap['time_taken_seconds'] as int? ?? 0;
          totalWords++;
        }
      }

      final avgAccuracy = totalAccuracy / recentLogs.length;
      final avgTimePerWord = totalWords > 0 ? totalAvgTime / totalWords : 0.0;
      final recommendedDifficulty = await recommendDifficultyLevel(
        parentUid,
        childId,
        childProfile,
      );

      // Determine trend
      String trend;
      if (avgAccuracy >= 90) {
        trend = 'excellent';
      } else if (avgAccuracy >= 75) {
        trend = 'good';
      } else if (avgAccuracy >= 60) {
        trend = 'fair';
      } else {
        trend = 'needs_improvement';
      }

      return {
        'accuracy': avgAccuracy,
        'avgTimePerWord': avgTimePerWord,
        'totalGames': recentLogs.length,
        'recommendedDifficulty': recommendedDifficulty,
        'trend': trend,
      };
    } catch (e) {
      Logger.error('Failed to get performance summary: $e');
      return {
        'accuracy': 0.0,
        'avgTimePerWord': 0.0,
        'totalGames': 0,
        'recommendedDifficulty': childProfile.vocabGameDifficulty ?? 2,
        'trend': 'error',
      };
    }
  }
}
