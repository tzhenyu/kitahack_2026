/// Structured AI-generated summary content with three sections.
///
/// Returned by GeminiService when generating game summaries.
class SummaryContent {
  final String performanceStats;
  final String recommendations;
  final String narrative;

  SummaryContent({
    required this.performanceStats,
    required this.recommendations,
    required this.narrative,
  });

  /// Parse from YAML response map.
  ///
  /// Expected keys: 'performance_stats', 'recommendations', 'narrative'
  factory SummaryContent.fromYamlMap(Map<String, dynamic> yamlMap) {
    return SummaryContent(
      performanceStats: (yamlMap['performance_stats'] as String?)?.trim() ?? '',
      recommendations: (yamlMap['recommendations'] as String?)?.trim() ?? '',
      narrative: (yamlMap['narrative'] as String?)?.trim() ?? '',
    );
  }

  /// Convert to map for storage.
  Map<String, dynamic> toMap() => {
    'performance_stats': performanceStats,
    'recommendations': recommendations,
    'narrative': narrative,
  };

  /// Check if summary has meaningful content.
  bool get isValid =>
      performanceStats.isNotEmpty &&
      recommendations.isNotEmpty &&
      narrative.isNotEmpty;
}
