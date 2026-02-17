import 'package:cloud_firestore/cloud_firestore.dart';
import 'metrics_snapshot.dart';
import 'summary_content.dart';

/// Complete game summary with AI-generated content and metrics.
///
/// Stored in Firestore at: users/{parentUid}/children/{childId}/summary_logs/{id}
class GameSummary {
  final String id;
  final String childId;
  final String childName;
  final String summaryText;
  final SummaryContent? content;
  final MetricsSnapshot? metricsSnapshot;
  final DateTime generatedAt;
  final String period; // 'session', 'daily', 'weekly'
  final int gameCount; // Number of games analyzed

  GameSummary({
    required this.id,
    required this.childId,
    required this.childName,
    required this.summaryText,
    this.content,
    this.metricsSnapshot,
    required this.generatedAt,
    this.period = 'session',
    this.gameCount = 1,
  });

  /// Create from Firestore document.
  factory GameSummary.fromMap(Map<String, dynamic> map, String id) {
    try {
      print('[DEBUG] GameSummary.fromMap called with id=$id');
      print('[DEBUG] Map keys: ${map.keys}');
      print(
        '[DEBUG] generated_at type: ${map['generated_at'].runtimeType}, value: ${map['generated_at']}',
      );

      final parsedGeneratedAt = _parseGeneratedAt(map['generated_at']);
      print('[DEBUG] Successfully parsed generated_at: $parsedGeneratedAt');

      return GameSummary(
        id: id,
        childId: map['child_id'] as String? ?? '',
        childName: map['child_name'] as String? ?? '',
        summaryText: map['summary_text'] as String? ?? '',
        content: map['content'] != null
            ? SummaryContent.fromYamlMap(
                Map<String, dynamic>.from(map['content'] as Map),
              )
            : null,
        metricsSnapshot: map['metrics_snapshot'] != null
            ? MetricsSnapshot.fromMap(
                Map<String, dynamic>.from(map['metrics_snapshot'] as Map),
              )
            : null,
        generatedAt: parsedGeneratedAt,
        period: map['period'] as String? ?? 'session',
        gameCount: map['game_count'] as int? ?? 1,
      );
    } catch (e, stackTrace) {
      print('[ERROR] Exception in GameSummary.fromMap: $e');
      print('[ERROR] Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Parse DateTime from Firestore (handles both Timestamp and DateTime).
  static DateTime _parseGeneratedAt(dynamic value) {
    try {
      if (value == null) {
        return DateTime.now();
      }

      // Firestore Timestamp
      if (value is Timestamp) {
        return value.toDate();
      }

      // Already a DateTime
      if (value is DateTime) {
        return value;
      }

      // Unknown type - log and fallback
      print('[DEBUG] Unexpected type for generated_at: ${value.runtimeType}');
      return DateTime.now();
    } catch (e) {
      print(
        '[ERROR] Failed to parse generated_at: $e, value type: ${value.runtimeType}',
      );
      return DateTime.now();
    }
  }

  /// Convert to Firestore map.
  Map<String, dynamic> toMap() => {
    'child_id': childId,
    'child_name': childName,
    'summary_text': summaryText,
    'content': content?.toMap(),
    'metrics_snapshot': metricsSnapshot?.toMap(),
    'generated_at': generatedAt,
    'period': period,
    'game_count': gameCount,
  };

  /// Create a copy with modified fields.
  GameSummary copyWith({
    String? id,
    String? childId,
    String? childName,
    String? summaryText,
    SummaryContent? content,
    MetricsSnapshot? metricsSnapshot,
    DateTime? generatedAt,
    String? period,
    int? gameCount,
  }) {
    return GameSummary(
      id: id ?? this.id,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      summaryText: summaryText ?? this.summaryText,
      content: content ?? this.content,
      metricsSnapshot: metricsSnapshot ?? this.metricsSnapshot,
      generatedAt: generatedAt ?? this.generatedAt,
      period: period ?? this.period,
      gameCount: gameCount ?? this.gameCount,
    );
  }
}
