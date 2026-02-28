import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/domain_metadata.dart';

/// A radar (spider) chart widget that visualises a child's development
/// across [_kDomainMeta] domains using scores from [MetricsSnapshot.skillScores].
///
/// Each domain badge is tappable and fires [onDomainTapped] callback when tapped,
/// allowing parents to view detailed explanations for each skill area.
class SkillRadarChart extends StatelessWidget {
  /// Map of domain key → score (0–100).
  /// Missing keys default to 0.
  final Map<String, double> scores;

  /// Optional callback when a domain badge is tapped.
  /// Called with the domain key (e.g., 'language_literacy').
  final Function(String domainKey)? onDomainTapped;

  const SkillRadarChart({
    super.key,
    required this.scores,
    this.onDomainTapped,
  });

  double _score(String key) => (scores[key] ?? 0.0).clamp(0.0, 100.0);

  @override
  Widget build(BuildContext context) {
    final domainScores = allDomains.map((d) => _score(d.key)).toList();

    return Column(
      children: [
        SizedBox(
          height: 380,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32.0),
            child: RadarChart(
              RadarChartData(
                dataSets: [
                  RadarDataSet(
                    dataEntries: domainScores
                        .map((s) => RadarEntry(value: s))
                        .toList(),
                    fillColor: AppColors.skyDayBlue.withAlpha(76),
                    borderColor: AppColors.skyNightNavy.withAlpha(200),
                    borderWidth: 2.0,
                    entryRadius: 4.0,
                  ),
                ],
                radarBackgroundColor: Colors.transparent,
                radarBorderData: const BorderSide(
                  color: AppColors.skyTwilight,
                  width: 1.0,
                ),
                gridBorderData: BorderSide(
                  color: AppColors.skyTwilight.withAlpha(76),
                  width: 1.0,
                ),
                tickBorderData: BorderSide(
                  color: AppColors.skyTwilight.withAlpha(51),
                  width: 0.5,
                ),
                ticksTextStyle: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 0,
                ),
                tickCount: 4,
                radarShape: RadarShape.polygon,
                getTitle: (index, angle) {
                  final d = allDomains[index];
                  final score = domainScores[index];
                  return RadarChartTitle(
                    text: '${d.emoji}\n${d.label}\n${score.toStringAsFixed(0)}',
                    angle: 0,
                    positionPercentageOffset: 0.15,
                  );
                },
                titleTextStyle: const TextStyle(
                  color: AppColors.skyNightNavy,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
                titlePositionPercentageOffset: 0.2,
              ),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            ),
          ),
        ),

        // Interactive domain badges
        if (onDomainTapped != null) ...[
          const SizedBox(height: 12.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8.0,
              runSpacing: 8.0,
              children: allDomains.map((domain) {
                final score = _score(domain.key);
                return _buildDomainBadge(context, domain, score);
              }).toList(),
            ),
          ),
          const SizedBox(height: 8.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Tap any skill to learn more',
              style: TextStyle(
                fontSize: 12.0,
                color: AppColors.skyTwilight,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ]
      ],
    );
  }

  /// Build an interactive badge for a single domain.
  Widget _buildDomainBadge(BuildContext context, DomainMetadata domain, double score) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onDomainTapped?.call(domain.key),
        borderRadius: BorderRadius.circular(20.0),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _getColorForDomain(domain.key),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(20.0),
            color: _getColorForDomain(domain.key).withAlpha(25),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                domain.emoji,
                style: const TextStyle(fontSize: 14.0),
              ),
              const SizedBox(width: 4.0),
              Text(
                '${score.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: _getColorForDomain(domain.key),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Get the primary color for a domain based on its key.
  Color _getColorForDomain(String domainKey) {
    switch (domainKey) {
      case 'language_literacy':
        return const Color(0xFF6366F1); // Indigo
      case 'fine_motor':
        return const Color(0xFFEC4899); // Pink
      case 'comprehension':
        return const Color(0xFF8B5CF6); // Purple
      case 'persistence':
        return const Color(0xFFEF4444); // Red
      case 'attention_span':
        return const Color(0xFFF59E0B); // Amber
      case 'learning_growth':
        return const Color(0xFF10B981); // Emerald
      default:
        return AppColors.skyDayBlue;
    }
  }
}
