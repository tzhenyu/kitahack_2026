import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/game_summary.dart';
import '../models/metrics_snapshot.dart';
import '../models/summary_content.dart';
import '../services/gemini_service.dart';
import '../services/logger_service.dart';
import 'game_summary_repository.dart';
import 'vocabulary_repository.dart';

/// Firestore implementation of GameSummaryRepository.
///
/// Generates game summaries by:
/// 1. Fetching recent game logs from Firestore
/// 2. Aggregating performance metrics
/// 3. Calling GeminiService to generate AI analysis
/// 4. Saving the summary back to Firestore
class FirestoreGameSummaryRepository implements GameSummaryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GenerativeAIService _geminiService;
  final VocabularyRepository _vocabularyRepository;

  FirestoreGameSummaryRepository({
    required GenerativeAIService geminiService,
    required VocabularyRepository vocabularyRepository,
  }) : _geminiService = geminiService,
       _vocabularyRepository = vocabularyRepository;

  @override
  Future<GameSummary?> generateAndSaveSummary({
    required String parentUid,
    required String childId,
    required String childName,
    required int gameLimit,
  }) async {
    try {
      Logger.info(
        'Generating summary for $childName (limit: $gameLimit games)',
      );

      // Fetch recent game logs
      final gameLogs = await _vocabularyRepository.getRecentVocabGameLogs(
        parentUid,
        childId,
        gameLimit,
      );

      if (gameLogs.isEmpty) {
        Logger.warning('No game logs found for child $childId');
        return null;
      }

      // Aggregate metrics from logs
      final metricsSnapshot = _aggregateMetrics(gameLogs);

      // Determine child's language preference (default to English)
      String language = 'English';
      try {
        final childDoc = await _firestore
            .collection('users')
            .doc(parentUid)
            .collection('children')
            .doc(childId)
            .get();
        language = childDoc['mother_tongue'] as String? ?? 'English';
      } catch (e) {
        Logger.warning('Could not fetch language, using English: $e');
      }

      // Generate AI summary using Gemini
      final summaryMap = await _geminiService.generateGameSummary(
        childName: childName,
        gameMetrics: gameLogs,
        language: language,
      );

      if (summaryMap == null) {
        Logger.error('Gemini service returned null summary');
        return null;
      }

      // Create SummaryContent from response
      final content = SummaryContent.fromYamlMap(summaryMap);
      if (!content.isValid) {
        Logger.error('Generated content is not valid');
        return null;
      }

      // Create GameSummary object
      final summary = GameSummary(
        id: 'summary_${DateTime.now().millisecondsSinceEpoch}',
        childId: childId,
        childName: childName,
        summaryText: content.narrative,
        content: content,
        metricsSnapshot: metricsSnapshot,
        generatedAt: DateTime.now(),
        period: 'session',
        gameCount: gameLogs.length,
      );

      // Save to Firestore
      await saveSummary(
        parentUid: parentUid,
        childId: childId,
        summary: summary,
      );

      Logger.info('Summary saved for $childName');
      return summary;
    } catch (e) {
      Logger.error('Error generating summary: $e');
      return null;
    }
  }

  @override
  Future<GameSummary?> getLatestSummary({
    required String parentUid,
    required String childId,
  }) async {
    try {
      final query = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('summary_logs')
          .orderBy('generated_at', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return null;
      }

      final doc = query.docs.first;
      return GameSummary.fromMap(doc.data(), doc.id);
    } catch (e) {
      Logger.error('Error fetching latest summary: $e');
      return null;
    }
  }

  @override
  Future<List<GameSummary>> getSummariesByChild({
    required String parentUid,
    required String childId,
    required int limit,
  }) async {
    try {
      final query = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('summary_logs')
          .orderBy('generated_at', descending: true)
          .limit(limit)
          .get();

      return query.docs
          .map((doc) => GameSummary.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      Logger.error('Error fetching summaries: $e');
      return [];
    }
  }

  @override
  Future<void> saveSummary({
    required String parentUid,
    required String childId,
    required GameSummary summary,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('summary_logs')
          .doc(summary.id)
          .set(summary.toMap());

      Logger.info('Summary ${summary.id} saved to Firestore');
    } catch (e) {
      Logger.error('Error saving summary: $e');
      rethrow;
    }
  }

  /// Aggregate metrics from list of game log maps.
  ///
  /// Combines data from multiple games to create a holistic view of
  /// child's performance: average accuracy, difficulty progression, total time,
  /// and six early-childhood development domain scores (0–100) for the radar chart.
  ///
  /// Domain derivations (from EYFS / HighScope frameworks):
  /// - language_literacy   → overall word accuracy %
  /// - fine_motor          → average tracing completion %
  /// - comprehension       → tap (multiple-choice) accuracy %
  /// - persistence         → success rate on words that required retries
  /// - attention_span      → time-efficiency per word vs. 15 s optimal target
  /// - learning_growth     → difficulty progression blended with end level
  MetricsSnapshot _aggregateMetrics(List<Map<String, dynamic>> gameLogs) {
    int totalWords = 0;
    int correctWords = 0;
    int failedWords = 0;
    int minDifficulty = 3;
    int maxDifficulty = 1;
    int totalDurationSeconds = 0;
    double totalAccuracy = 0;

    // For skill score computation
    double totalTracingCompletion = 0;
    int tracingCount = 0;
    int tapCorrect = 0;
    int tapTotal = 0;
    int retrySuccessCount = 0;
    int retryAttemptedCount = 0;
    double totalTimeEfficiency = 0;
    int timeEfficiencyCount = 0;

    for (final log in gameLogs) {
      totalWords += log['total_words'] as int? ?? 0;
      correctWords += log['correct_words'] as int? ?? 0;
      failedWords += log['failed_words'] as int? ?? 0;
      totalDurationSeconds += log['total_duration_seconds'] as int? ?? 0;
      totalAccuracy += log['accuracy_percentage'] as double? ?? 0;

      final startLevel = log['session_difficulty_start_level'] as int? ?? 2;
      final endLevel = log['session_difficulty_end_level'] as int? ?? 2;

      if (startLevel < minDifficulty) minDifficulty = startLevel;
      if (endLevel > maxDifficulty) maxDifficulty = endLevel;

      final wordsDetail = log['words_detail'] as List<dynamic>? ?? [];
      for (final word in wordsDetail) {
        // Fine motor: tracing completion
        final tracing =
            (word['tracing_completion_percentage'] as num?)?.toDouble() ?? 0.0;
        if (tracing > 0) {
          totalTracingCompletion += tracing;
          tracingCount++;
        }

        // Comprehension: tap answer multiple-choice
        tapTotal++;
        if (word['tap_answer_correct'] as bool? ?? false) tapCorrect++;

        // Persistence: words where retries occurred
        final retries = (word['retry_count'] as int?) ?? 0;
        if (retries > 0) {
          retryAttemptedCount++;
          if (word['success'] as bool? ?? false) retrySuccessCount++;
        }

        // Attention span: time efficiency (optimal = 15 s per word)
        final timeTaken = (word['time_taken_seconds'] as int?) ?? 0;
        if (timeTaken > 0) {
          const optimalTime = 15;
          final efficiency =
              (1.0 - (timeTaken - optimalTime).abs() / optimalTime).clamp(
                0.0,
                1.0,
              );
          totalTimeEfficiency += efficiency * 100;
          timeEfficiencyCount++;
        }
      }
    }

    final avgAccuracy = gameLogs.isNotEmpty
        ? (totalAccuracy / gameLogs.length).toDouble()
        : 0.0;

    // Compute the 6 domain scores -------------------------------------------
    final languageLiteracy = avgAccuracy.clamp(0.0, 100.0);

    final fineMotor = tracingCount > 0
        ? (totalTracingCompletion / tracingCount).clamp(0.0, 100.0)
        : languageLiteracy * 0.8; // graceful fallback

    final comprehension = tapTotal > 0
        ? (tapCorrect / tapTotal * 100).clamp(0.0, 100.0)
        : languageLiteracy;

    final persistence = retryAttemptedCount > 0
        ? (retrySuccessCount / retryAttemptedCount * 100).clamp(0.0, 100.0)
        : languageLiteracy; // no retries recorded → use accuracy as proxy

    final attentionSpan = timeEfficiencyCount > 0
        ? (totalTimeEfficiency / timeEfficiencyCount).clamp(0.0, 100.0)
        : 60.0; // neutral default when no timing data

    // Blend difficulty progression (qualitative) + end level (quantitative)
    final progressionBase = maxDifficulty > minDifficulty
        ? 100.0
        : maxDifficulty < minDifficulty
        ? 30.0
        : 60.0;
    final endLevelContrib = (maxDifficulty / 3.0) * 40;
    final learningGrowth = (progressionBase * 0.6 + endLevelContrib).clamp(
      0.0,
      100.0,
    );

    final skillScores = {
      'language_literacy': languageLiteracy,
      'fine_motor': fineMotor,
      'comprehension': comprehension,
      'persistence': persistence,
      'attention_span': attentionSpan,
      'learning_growth': learningGrowth,
    };

    return MetricsSnapshot(
      totalGames: gameLogs.length,
      totalWords: totalWords,
      averageAccuracy: avgAccuracy,
      startingDifficulty: minDifficulty,
      endingDifficulty: maxDifficulty,
      totalDurationSeconds: totalDurationSeconds,
      correctWords: correctWords,
      failedWords: failedWords,
      periodStart: DateTime.now().subtract(const Duration(days: 7)),
      periodEnd: DateTime.now(),
      skillScores: skillScores,
    );
  }
}
