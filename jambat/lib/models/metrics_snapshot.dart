import 'package:cloud_firestore/cloud_firestore.dart';

/// Aggregated metrics snapshot from multiple game sessions.
///
/// Used to provide at-a-glance performance data for summaries.
class MetricsSnapshot {
  final int totalGames;
  final int totalWords;
  final double averageAccuracy;
  final int startingDifficulty;
  final int endingDifficulty;
  final int totalDurationSeconds;
  final int correctWords;
  final int failedWords;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  MetricsSnapshot({
    required this.totalGames,
    required this.totalWords,
    required this.averageAccuracy,
    required this.startingDifficulty,
    required this.endingDifficulty,
    required this.totalDurationSeconds,
    required this.correctWords,
    required this.failedWords,
    this.periodStart,
    this.periodEnd,
  });

  /// Create from Firestore document.
  factory MetricsSnapshot.fromMap(Map<String, dynamic> map) {
    return MetricsSnapshot(
      totalGames: map['total_games'] as int? ?? 0,
      totalWords: map['total_words'] as int? ?? 0,
      averageAccuracy: (map['average_accuracy'] as num?)?.toDouble() ?? 0.0,
      startingDifficulty: map['starting_difficulty'] as int? ?? 1,
      endingDifficulty: map['ending_difficulty'] as int? ?? 1,
      totalDurationSeconds: map['total_duration_seconds'] as int? ?? 0,
      correctWords: map['correct_words'] as int? ?? 0,
      failedWords: map['failed_words'] as int? ?? 0,
      periodStart: _parseDateTime(map['period_start']),
      periodEnd: _parseDateTime(map['period_end']),
    );
  }

  /// Parse DateTime from Firestore (handles both Timestamp and DateTime).
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    
    // Firestore Timestamp
    if (value is Timestamp) {
      return value.toDate();
    }
    
    // Already a DateTime
    if (value is DateTime) {
      return value;
    }
    
    // Unknown - return null
    return null;
  }

  /// Convert to Firestore map.
  Map<String, dynamic> toMap() => {
    'total_games': totalGames,
    'total_words': totalWords,
    'average_accuracy': averageAccuracy,
    'starting_difficulty': startingDifficulty,
    'ending_difficulty': endingDifficulty,
    'total_duration_seconds': totalDurationSeconds,
    'correct_words': correctWords,
    'failed_words': failedWords,
    'period_start': periodStart,
    'period_end': periodEnd,
  };

  /// Difficulty level as string.
  String get difficultyProgression {
    final diff = endingDifficulty - startingDifficulty;
    if (diff > 0) return 'increasing';
    if (diff < 0) return 'decreasing';
    return 'stable';
  }
}
