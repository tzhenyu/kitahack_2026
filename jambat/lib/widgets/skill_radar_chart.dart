import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Six early-childhood development domains displayed on the radar chart.
///
/// The order here is the order of RadarEntry values — it must stay in sync
/// with [SkillRadarChart._orderedKeys].
const _kDomainMeta = [
  _Domain(
    key: 'language_literacy',
    label: 'Language\n& Literacy',
    emoji: '🔤',
    description: 'Recognising, reading and spelling words.',
  ),
  _Domain(
    key: 'fine_motor',
    label: 'Fine\nMotor',
    emoji: '✍️',
    description: 'Tracing and pencil-control skills.',
  ),
  _Domain(
    key: 'comprehension',
    label: 'Comprehen-\nsion',
    emoji: '🧠',
    description: 'Understanding word meanings in context.',
  ),
  _Domain(
    key: 'persistence',
    label: 'Persistence\n& Grit',
    emoji: '💪',
    description: 'Trying again after getting something wrong.',
  ),
  _Domain(
    key: 'attention_span',
    label: 'Attention\nSpan',
    emoji: '⏱️',
    description: 'Staying focused and working at a steady pace.',
  ),
  _Domain(
    key: 'learning_growth',
    label: 'Learning\nGrowth',
    emoji: '📈',
    description: 'Advancing to harder challenges over time.',
  ),
];

/// A radar (spider) chart widget that visualises a child's development
/// across [_kDomainMeta] domains using scores from [MetricsSnapshot.skillScores].
class SkillRadarChart extends StatelessWidget {
  /// Map of domain key → score (0–100).
  /// Missing keys default to 0.
  final Map<String, double> scores;

  const SkillRadarChart({super.key, required this.scores});

  double _score(String key) => (scores[key] ?? 0.0).clamp(0.0, 100.0);

  @override
  Widget build(BuildContext context) {
    final domainScores = _kDomainMeta.map((d) => _score(d.key)).toList();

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
                  final d = _kDomainMeta[index];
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
      ],
    );
  }
}

/// Metadata for a single development domain.
class _Domain {
  final String key;
  final String label;
  final String emoji;
  final String description;

  const _Domain({
    required this.key,
    required this.label,
    required this.emoji,
    required this.description,
  });
}
