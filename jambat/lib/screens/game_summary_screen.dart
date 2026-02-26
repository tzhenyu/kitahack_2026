import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../view_models/game_summary_view_model.dart';
import '../theme/app_colors.dart';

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

  const GameSummaryScreen({
    super.key,
    required this.parentUid,
    required this.childId,
    required this.childName,
  });

  @override
  State<GameSummaryScreen> createState() => _GameSummaryScreenState();
}

class _GameSummaryScreenState extends State<GameSummaryScreen> {
  @override
  void initState() {
    super.initState();
    // Load latest summary on screen load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSummary();
    });
  }

  void _loadSummary() {
    final viewModel = context.read<GameSummaryViewModel>();
    viewModel.loadLatestSummary(
      parentUid: widget.parentUid,
      childId: widget.childId,
    );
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

              // Error state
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
                        onPressed: _generateNewSummary,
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
                        child: const Text('Try Again'),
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
                    // Header with metadata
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Summary Generated',
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          color: AppColors.skyTwilight,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4.0),
                                      Text(
                                        DateFormat(
                                          'MMM d, yyyy h:mm a',
                                        ).format(summary.generatedAt),
                                        style: const TextStyle(
                                          fontSize: 14.0,
                                          color: AppColors.skyNightNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.skyMorning,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    '${summary.gameCount} games',
                                    style: const TextStyle(
                                      color: AppColors.skyNightNavy,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // Narrative section
                    if (summary.content?.narrative.isNotEmpty ?? false)
                      _buildSection(
                        title: '🎯 Progress Story',
                        content: summary.content!.narrative,
                        backgroundColor: Colors.amber[50],
                      ),
                    const SizedBox(height: 16.0),

                    // Performance stats section
                    if (metrics != null) _buildStatsSection(metrics),
                    const SizedBox(height: 16.0),

                    // Recommendations section
                    if (summary.content?.recommendations.isNotEmpty ?? false)
                      _buildSection(
                        title: '💡 Recommendations',
                        content: summary.content!.recommendations,
                        backgroundColor: Colors.green[50],
                      ),
                    const SizedBox(height: 24.0),

                    // Generate New Summary button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _generateNewSummary,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Generate New Summary'),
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

  /// Build a text section with title and content.
  Widget _buildSection({
    required String title,
    required String content,
    Color? backgroundColor,
  }) {
    return Card(
      color: backgroundColor ?? AppColors.skyCloud,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                color: AppColors.skyNightNavy,
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              content,
              style: const TextStyle(
                fontSize: 15.0,
                height: 1.6,
                color: AppColors.skyNightNavy,
              ),
            ),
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
              label: 'Games Completed',
              value: '${metrics.totalGames}',
            ),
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
