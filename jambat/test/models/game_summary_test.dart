import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/game_summary.dart';
import 'package:jambat/models/metrics_snapshot.dart';
import 'package:jambat/models/summary_content.dart';

void main() {
  group('MetricsSnapshot', () {
    test('can be created with all fields', () {
      final now = DateTime.now();
      final snapshot = MetricsSnapshot(
        totalGames: 5,
        totalWords: 25,
        averageAccuracy: 85.5,
        startingDifficulty: 1,
        endingDifficulty: 3,
        totalDurationSeconds: 600,
        correctWords: 20,
        failedWords: 5,
        periodStart: now.subtract(const Duration(days: 7)),
        periodEnd: now,
      );

      expect(snapshot.totalGames, 5);
      expect(snapshot.totalWords, 25);
      expect(snapshot.averageAccuracy, 85.5);
      expect(snapshot.startingDifficulty, 1);
      expect(snapshot.endingDifficulty, 3);
    });

    test('fromMap creates instance correctly', () {
      final map = {
        'total_games': 3,
        'total_words': 15,
        'average_accuracy': 90.0,
        'starting_difficulty': 2,
        'ending_difficulty': 2,
        'total_duration_seconds': 300,
        'correct_words': 13,
        'failed_words': 2,
      };

      final snapshot = MetricsSnapshot.fromMap(map);

      expect(snapshot.totalGames, 3);
      expect(snapshot.totalWords, 15);
      expect(snapshot.averageAccuracy, 90.0);
    });

    test('toMap returns all fields', () {
      final snapshot = MetricsSnapshot(
        totalGames: 5,
        totalWords: 25,
        averageAccuracy: 85.5,
        startingDifficulty: 1,
        endingDifficulty: 3,
        totalDurationSeconds: 600,
        correctWords: 20,
        failedWords: 5,
      );

      final map = snapshot.toMap();

      expect(map['total_games'], 5);
      expect(map['total_words'], 25);
      expect(map['average_accuracy'], 85.5);
    });

    test('difficultyProgression returns correct status', () {
      final increasing = MetricsSnapshot(
        totalGames: 1,
        totalWords: 10,
        averageAccuracy: 80.0,
        startingDifficulty: 1,
        endingDifficulty: 3,
        totalDurationSeconds: 300,
        correctWords: 8,
        failedWords: 2,
      );

      expect(increasing.difficultyProgression, 'increasing');

      final stable = MetricsSnapshot(
        totalGames: 1,
        totalWords: 10,
        averageAccuracy: 80.0,
        startingDifficulty: 2,
        endingDifficulty: 2,
        totalDurationSeconds: 300,
        correctWords: 8,
        failedWords: 2,
      );

      expect(stable.difficultyProgression, 'stable');
    });
  });

  group('SummaryContent', () {
    test('can be created with all sections', () {
      final content = SummaryContent(
        performanceStats: 'Great performance!',
        recommendations: 'Keep practicing!',
        narrative: 'You are doing well.',
      );

      expect(content.performanceStats, 'Great performance!');
      expect(content.recommendations, 'Keep practicing!');
      expect(content.narrative, 'You are doing well.');
    });

    test('fromYamlMap creates instance correctly', () {
      final yamlMap = {
        'performance_stats': 'Strong performance observed.',
        'recommendations':
            '  - Practice more words\n  - Try harder difficulty  ',
        'narrative': 'Excellent progress!',
      };

      final content = SummaryContent.fromYamlMap(yamlMap);

      expect(content.performanceStats, 'Strong performance observed.');
      expect(
        content.recommendations,
        '- Practice more words\n  - Try harder difficulty',
      );
      expect(content.narrative, 'Excellent progress!');
    });

    test('isValid returns true when all sections present', () {
      final content = SummaryContent(
        performanceStats: 'Stats',
        recommendations: 'Recs',
        narrative: 'Story',
      );

      expect(content.isValid, true);
    });

    test('isValid returns false when any section empty', () {
      final content = SummaryContent(
        performanceStats: '',
        recommendations: 'Recs',
        narrative: 'Story',
      );

      expect(content.isValid, false);
    });

    test('toMap returns all fields', () {
      final content = SummaryContent(
        performanceStats: 'Stats',
        recommendations: 'Recs',
        narrative: 'Story',
      );

      final map = content.toMap();

      expect(map['performance_stats'], 'Stats');
      expect(map['recommendations'], 'Recs');
      expect(map['narrative'], 'Story');
    });
  });

  group('GameSummary', () {
    test('can be created with basic fields', () {
      final now = DateTime.now();
      final summary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Great job!',
        generatedAt: now,
      );

      expect(summary.id, 'summary_123');
      expect(summary.childId, 'child_456');
      expect(summary.childName, 'Zain');
      expect(summary.summaryText, 'Great job!');
    });

    test('fromMap creates instance correctly', () {
      final now = DateTime.now();
      final map = {
        'child_id': 'child_789',
        'child_name': 'Sara',
        'summary_text': 'Well done!',
        'generated_at': now,
        'period': 'daily',
        'game_count': 10,
      };

      final summary = GameSummary.fromMap(map, 'summary_999');

      expect(summary.id, 'summary_999');
      expect(summary.childId, 'child_789');
      expect(summary.childName, 'Sara');
      expect(summary.period, 'daily');
      expect(summary.gameCount, 10);
    });

    test('toMap returns all fields', () {
      final now = DateTime.now();
      final content = SummaryContent(
        performanceStats: 'Good',
        recommendations: 'Keep going',
        narrative: 'Excellent work',
      );
      final metrics = MetricsSnapshot(
        totalGames: 5,
        totalWords: 25,
        averageAccuracy: 90.0,
        startingDifficulty: 1,
        endingDifficulty: 2,
        totalDurationSeconds: 600,
        correctWords: 23,
        failedWords: 2,
      );
      final summary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Great!',
        content: content,
        metricsSnapshot: metrics,
        generatedAt: now,
      );

      final map = summary.toMap();

      expect(map['child_id'], 'child_456');
      expect(map['child_name'], 'Zain');
      expect(map['summary_text'], 'Great!');
      expect(map['content'], isNotNull);
      expect(map['metrics_snapshot'], isNotNull);
    });

    test('copyWith creates modified copy', () {
      final summary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Original',
        generatedAt: DateTime.now(),
      );

      final updated = summary.copyWith(summaryText: 'Updated');

      expect(updated.id, 'summary_123');
      expect(updated.childId, 'child_456');
      expect(updated.summaryText, 'Updated');
      expect(summary.summaryText, 'Original'); // Original unchanged
    });
  });
}
