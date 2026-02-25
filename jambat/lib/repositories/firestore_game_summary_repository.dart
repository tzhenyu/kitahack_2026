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
  final FirebaseFirestore _firestore;
  final GenerativeAIService _geminiService;
  final VocabularyRepository _vocabularyRepository;

  FirestoreGameSummaryRepository({
    required GenerativeAIService geminiService,
    required VocabularyRepository vocabularyRepository,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _geminiService = geminiService,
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
  /// child's performance: average accuracy, difficulty progression, total time, etc.
  MetricsSnapshot _aggregateMetrics(List<Map<String, dynamic>> gameLogs) {
    int totalWords = 0;
    int correctWords = 0;
    int failedWords = 0;
    int minDifficulty = 3;
    int maxDifficulty = 1;
    int totalDurationSeconds = 0;
    double totalAccuracy = 0;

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
    }

    final avgAccuracy = gameLogs.isNotEmpty
        ? (totalAccuracy / gameLogs.length).toDouble()
        : 0.0;

    return MetricsSnapshot(
      totalGames: gameLogs.length,
      totalWords: totalWords,
      averageAccuracy: avgAccuracy,
      startingDifficulty: minDifficulty,
      endingDifficulty: maxDifficulty,
      totalDurationSeconds: totalDurationSeconds,
      correctWords: correctWords,
      failedWords: failedWords,
      periodStart: DateTime.now().subtract(Duration(days: 7)),
      periodEnd: DateTime.now(),
    );
  }
}
