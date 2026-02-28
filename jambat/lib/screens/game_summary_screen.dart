import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/game_summary_view_model.dart';
import '../theme/app_colors.dart';
import '../widgets/skill_radar_chart.dart';
import '../widgets/domain_insight_sheet.dart';
import '../utils/insights_parser.dart';
import '../models/domain_metadata.dart';

/// Screen for displaying AI-generated game summaries.
///
/// Shows three sections:
/// - Narrative summary (personalized story of progress)
/// - Performance stats (accuracy, difficulty progression)
/// - Recommendations (focus areas and next steps)
class GameSummaryScreen extends StatefulWidget {
  final String parentUid;
  final String childId;
  final String childName;
  final bool shouldGenerateFresh;

  const GameSummaryScreen({
    super.key,
    required this.parentUid,
    required this.childId,
    required this.childName,
    this.shouldGenerateFresh = false,
  });

  @override
  State<GameSummaryScreen> createState() => _GameSummaryScreenState();
}

class _GameSummaryScreenState extends State<GameSummaryScreen> {
  @override
  void initState() {
    super.initState();
    // Load or generate summary on screen load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSummary();
    });
  }

  void _loadSummary() {
    final viewModel = context.read<GameSummaryViewModel>();

    if (widget.shouldGenerateFresh) {
      // Generate fresh summary directly
      viewModel.generateSummary(
        parentUid: widget.parentUid,
        childId: widget.childId,
        childName: widget.childName,
        gameLimit: 10,
      );
    } else {
      // Load latest cached summary
      viewModel.loadLatestSummary(
        parentUid: widget.parentUid,
        childId: widget.childId,
      );
    }
  }

  void _generateNewSummary() {
    final viewModel = context.read<GameSummaryViewModel>();
    final scaffoldMessenger = ScaffoldMessenger.of(
      context,
    ); // Capture before dialog

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Generate New Summary'),
        content: const Text(
          'This will analyze your child\'s recent games and generate fresh insights.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Pop dialog context
              final success = await viewModel.generateSummary(
                parentUid: widget.parentUid,
                childId: widget.childId,
                childName: widget.childName,
                gameLimit: 10,
              );
              if (success) {
                // Use captured scaffoldMessenger, not deactivated dialog context
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Summary generated successfully!'),
                  ),
                );
              }
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  /// Show domain insight bottom sheet when a domain badge is tapped.
  void _showDomainInsight(String domainKey, dynamic summary) {
    // Get domain metadata
    final domain = getDomainByKey(domainKey);
    if (domain == null) return;

    // Extract insight text from domainInsights
    final insightText = InsightsParser.extractDomainInsight(
      summary.content?.domainInsights ?? '',
      domainKey,
    );

    // Extract score if available
    final score = summary.metricsSnapshot?.skillScores[domainKey] ?? 0.0;

    // Show bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.0),
          topRight: Radius.circular(24.0),
        ),
      ),
      builder: (context) => DomainInsightSheet(
        domainKey: domainKey,
        domainLabel: domain.label,
        emoji: domain.emoji,
        insightText: insightText,
        score: score.toInt(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          '${widget.childName}\'s Progress',
          style: const TextStyle(color: AppColors.skyNightNavy),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.skyNightNavy),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.skyGradient),
        child: SafeArea(
          child: Consumer<GameSummaryViewModel>(
            builder: (context, viewModel, _) {
              // Loading state
              if (viewModel.isLoading) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.skyNightNavy,
                      ),
                      const SizedBox(height: 16.0),
                      Text(
                        'Analyzing games...',
                        style: TextStyle(
                          fontSize: 16.0,
                          color: AppColors.skyTwilight,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Error state - try to show cached summary as fallback
              if (viewModel.errorMessage != null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 80.0,
                        color: AppColors.skyError,
                      ),
                      const SizedBox(height: 16.0),
                      Text(
                        viewModel.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16.0,
                          color: AppColors.skyNightNavy,
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      ElevatedButton(
                        onPressed: () {
                          // Try to load cached summary as fallback
                          final viewModel = context
                              .read<GameSummaryViewModel>();
                          viewModel.loadLatestSummary(
                            parentUid: widget.parentUid,
                            childId: widget.childId,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyCloud,
                          foregroundColor: AppColors.skyNightNavy,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            side: const BorderSide(
                              color: AppColors.buttonBorder,
                            ),
                          ),
                        ),
                        child: const Text('View Cached Summary'),
                      ),
                    ],
                  ),
                );
              }

              // No summary state
              if (viewModel.summary == null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.assessment,
                        size: 80.0,
                        color: AppColors.skyTwilight,
                      ),
                      const SizedBox(height: 16.0),
                      const Text(
                        'No summary yet',
                        style: TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.bold,
                          color: AppColors.skyNightNavy,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        'Generate a summary to see ${widget.childName}\'s progress',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14.0,
                          color: AppColors.skyTwilight,
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      ElevatedButton.icon(
                        onPressed: _generateNewSummary,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Generate Summary'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyCloud,
                          foregroundColor: AppColors.skyNightNavy,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            side: const BorderSide(
                              color: AppColors.buttonBorder,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24.0,
                            vertical: 12.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Summary displayed state
              final summary = viewModel.summary!;
              final metrics = summary.metricsSnapshot;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Skills radar chart
                    Card(
                      color: AppColors.skyCloud,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '🕹️ Skills Snapshot',
                              style: TextStyle(
                                fontSize: 18.0,
                                fontWeight: FontWeight.bold,
                                color: AppColors.skyNightNavy,
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            const Text(
                              'What your child is developing',
                              style: TextStyle(
                                fontSize: 13.0,
                                color: AppColors.skyTwilight,
                              ),
                            ),
                            const SizedBox(height: 16.0),
                            SkillRadarChart(
                              scores: metrics?.skillScores ?? const {},
                              onDomainTapped: (domainKey) =>
                                  _showDomainInsight(domainKey, summary),
                            ),
                            const SizedBox(height: 8.0),
                            Text(
                              'Based on ${summary.gameCount} game${summary.gameCount == 1 ? '' : 's'}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.skyTwilight,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // Performance stats
                    if (metrics != null) _buildStatsSection(metrics),
                    const SizedBox(height: 16.0),

                    // Parenting insights (AI recommendations, always English)
                    if (summary.content?.recommendations.isNotEmpty ?? false)
                      _buildParentingInsightsSection(
                        summary.content!.recommendations,
                      ),
                    const SizedBox(height: 24.0),

                    // Refresh Summary button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _generateNewSummary,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh Summary'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyCloud,
                          foregroundColor: AppColors.skyNightNavy,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            side: const BorderSide(
                              color: AppColors.buttonBorder,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Build parenting insights section with formatted numbered list.
  Widget _buildParentingInsightsSection(String recommendations) {
    // Parse recommendations into individual items
    // Handles both bullet points (- ) and newline separations
    final items = <String>[];
    final lines = recommendations.split('\n');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) {
        // Remove leading bullet point if present
        final cleaned = trimmed.startsWith('- ')
            ? trimmed.substring(2)
            : trimmed;
        if (cleaned.isNotEmpty) {
          items.add(cleaned);
        }
      }
    }

    return Card(
      color: Colors.green[50],
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🌱 Parenting Insights',
              style: const TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                color: AppColors.skyNightNavy,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              'Personalized tips to support your child\'s learning',
              style: const TextStyle(
                fontSize: 13.0,
                color: AppColors.skyTwilight,
              ),
            ),
            const SizedBox(height: 16.0),
            // Numbered list of recommendations
            ...items.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final item = entry.value;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Number badge
                    Container(
                      width: 32.0,
                      height: 32.0,
                      decoration: BoxDecoration(
                        color: Colors.green[400],
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    // Recommendation text
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          item,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.6,
                            color: AppColors.skyNightNavy,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  /// Build performance stats card.
  Widget _buildStatsSection(metrics) {
    final difficultyLabel = metrics.difficultyProgression == 'increasing'
        ? '📈 Improving'
        : metrics.difficultyProgression == 'decreasing'
        ? '📉 Needs Support'
        : '➡️ Stable';

    return Card(
      color: AppColors.skyCloud,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📊 Performance Stats',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                color: AppColors.skyNightNavy,
              ),
            ),
            const SizedBox(height: 16.0),
            _buildStatRow(
              label: 'Words Learned',
              value: '${metrics.totalWords}',
            ),
            _buildStatRow(
              label: 'Accuracy',
              value: '${metrics.averageAccuracy.toStringAsFixed(1)}%',
            ),
            _buildStatRow(
              label: 'Practice Time',
              value:
                  '${(metrics.totalDurationSeconds / 60).toStringAsFixed(1)} min',
            ),
            _buildStatRow(
              label: 'Difficulty Progress',
              value:
                  '$difficultyLabel (Level ${metrics.startingDifficulty} → ${metrics.endingDifficulty})',
            ),
          ],
        ),
      ),
    );
  }

  /// Build a single stat row.
  Widget _buildStatRow({required String label, required String value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 15.0,
              color: AppColors.skyTwilight,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.bold,
              color: AppColors.skyNightNavy,
            ),
          ),
        ],
      ),
    );
  }
}
