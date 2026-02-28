/// Structured AI-generated summary content with four sections.
///
/// Returned by GeminiService when generating game summaries.
/// [domainInsights] is an optional plain-language explanation for parents
/// of what each skill-domain score means for their child's development.
class SummaryContent {
  final String performanceStats;
  final String recommendations;
  final String narrative;

  /// Plain-language explanation of domain scores for parents.
  /// Empty string for older cached summaries that pre-date this field.
  final String domainInsights;

  SummaryContent({
    required this.performanceStats,
    required this.recommendations,
    required this.narrative,
    this.domainInsights = '',
  });

  /// Parse from YAML/JSON response map.
  ///
  /// Expected keys: 'performance_stats', 'recommendations', 'narrative',
  /// optional: 'domain_insights'
  factory SummaryContent.fromYamlMap(Map<String, dynamic> yamlMap) {
    return SummaryContent(
      performanceStats: (yamlMap['performance_stats'] as String?)?.trim() ?? '',
      recommendations: (yamlMap['recommendations'] as String?)?.trim() ?? '',
      narrative: (yamlMap['narrative'] as String?)?.trim() ?? '',
      domainInsights: (yamlMap['domain_insights'] as String?)?.trim() ?? '',
    );
  }

  /// Convert to map for storage.
  Map<String, dynamic> toMap() => {
    'performance_stats': performanceStats,
    'recommendations': recommendations,
    'narrative': narrative,
    'domain_insights': domainInsights,
  };

  /// Check if summary has meaningful content.
  bool get isValid =>
      performanceStats.isNotEmpty &&
      recommendations.isNotEmpty &&
      narrative.isNotEmpty;
}
