import '../models/game_summary.dart';

/// Abstract repository for game summary operations.
///
/// Handles fetching game metrics, generating AI summaries via Gemini,
/// and storing summaries in Firestore for parent viewing.
abstract class GameSummaryRepository {
  /// Generate a new AI summary based on recent game metrics.
  ///
  /// Fetches the last N game logs for a child, calls Gemini AI to analyze,
  /// and saves the result to Firestore.
  ///
  /// Returns the generated summary or null if generation fails.
  Future<GameSummary?> generateAndSaveSummary({
    required String parentUid,
    required String childId,
    required String childName,
    required int gameLimit,
  });

  /// Fetch the most recently generated summary for a child.
  ///
  /// Returns null if no summary has been generated yet.
  Future<GameSummary?> getLatestSummary({
    required String parentUid,
    required String childId,
  });

  /// Fetch all summaries for a child, ordered by most recent first.
  Future<List<GameSummary>> getSummariesByChild({
    required String parentUid,
    required String childId,
    required int limit,
  });

  /// Save a summary directly to Firestore.
  ///
  /// Used internally by generateAndSaveSummary and for testing.
  Future<void> saveSummary({
    required String parentUid,
    required String childId,
    required GameSummary summary,
  });
}
