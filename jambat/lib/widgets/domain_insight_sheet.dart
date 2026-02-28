import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// A bottom sheet widget for displaying detailed insight about a single skill domain.
///
/// Triggered when user taps a domain badge on the SkillRadarChart.
/// Shows emoji, domain name, score, and plain-language explanation.
class DomainInsightSheet extends StatelessWidget {
  /// The domain key (e.g., 'language_literacy')
  final String domainKey;

  /// The domain label (e.g., 'Language & Literacy')
  final String domainLabel;

  /// The emoji representing this domain (e.g., '🔤')
  final String emoji;

  /// The full insight text (without score prefix)
  final String insightText;

  /// The domain score (0–100)
  final int? score;

  const DomainInsightSheet({
    super.key,
    required this.domainKey,
    required this.domainLabel,
    required this.emoji,
    required this.insightText,
    this.score,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.0),
              topRight: Radius.circular(24.0),
            ),
          ),
          child: Column(
            children: [
              // Drag handle indicator
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.skyTwilight.withAlpha(102),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header with domain name, emoji, and score — CENTERED
              Container(
                decoration: BoxDecoration(
                  gradient: _getGradientForDomain(),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20.0),
                    bottomRight: Radius.circular(20.0),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 32.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Emoji
                      Text(
                        emoji,
                        style: const TextStyle(fontSize: 48.0),
                      ),
                      const SizedBox(height: 12.0),

                      // Domain label
                      Text(
                        domainLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 20.0),

                      // Score display — LARGER AND MORE PROMINENT
                      if (score != null) ...[
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(230),
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28.0,
                            vertical: 16.0,
                          ),
                          child: Column(
                            children: [
                              Text(
                                '$score',
                                style: TextStyle(
                                  fontSize: 36.0,
                                  fontWeight: FontWeight.bold,
                                  color: _getColorForScore(),
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              const Text(
                                'out of 100',
                                style: TextStyle(
                                  fontSize: 13.0,
                                  color: AppColors.skyTwilight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16.0),

                        // Progress bar showing skill level
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: LinearProgressIndicator(
                            value: (score! / 100).clamp(0.0, 1.0),
                            minHeight: 8.0,
                            backgroundColor: Colors.white.withAlpha(102),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _getColorForScore(),
                            ),
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ),

              // Insight content
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insightText,
                      style: const TextStyle(
                        fontSize: 16.0,
                        height: 1.65,
                        fontWeight: FontWeight.w500,
                        color: AppColors.skyNightNavy,
                      ),
                    ),
                    const SizedBox(height: 24.0),

                    // Divider
                    Container(
                      height: 1.0,
                      color: AppColors.skyTwilight.withAlpha(51),
                    ),
                    const SizedBox(height: 24.0),

                    // Suggestion box with better styling
                    Container(
                      decoration: BoxDecoration(
                        color: _getLightColorForDomain(),
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                          color: _getColorForDomain().withAlpha(102),
                          width: 1.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Suggestion header
                          Row(
                            children: [
                              Text(
                                '💡',
                                style: const TextStyle(fontSize: 20.0),
                              ),
                              const SizedBox(width: 12.0),
                              Text(
                                'How to help',
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.bold,
                                  color: _getColorForDomain(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12.0),

                          // Suggestion text
                          Text(
                            _getSuggestionForDomain(),
                            style: const TextStyle(
                              fontSize: 14.0,
                              height: 1.6,
                              color: AppColors.skyNightNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Close button
              Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 0, 24.0, 24.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getColorForDomain(),
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                    ),
                    child: const Text(
                      'Got it',
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Get a gradient for the header based on domain.
  LinearGradient _getGradientForDomain() {
    final baseColor = _getColorForDomain();
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [baseColor, baseColor.withAlpha(200)],
    );
  }

  /// Get the primary color for this domain.
  Color _getColorForDomain() {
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

  /// Get a light version of the domain color for background.
  Color _getLightColorForDomain() {
    return _getColorForDomain().withAlpha(25);
  }

  /// Get a color for the score badge based on the score value.
  Color _getColorForScore() {
    if (score == null) return AppColors.skyTwilight;
    if (score! >= 80) return const Color(0xFF10B981); // Green
    if (score! >= 60) return const Color(0xFFF59E0B); // Orange
    return const Color(0xFFEF4444); // Red
  }

  /// Get a suggestion for improving this skill.
  String _getSuggestionForDomain() {
    switch (domainKey) {
      case 'language_literacy':
        return 'Read together daily. Let your child pick books they love and take turns reading sentences.';
      case 'fine_motor':
        return 'Practice tracing, drawing, and writing together. Coloring books and play-dough help too.';
      case 'comprehension':
        return 'Pause during stories to ask "what happens next?" and discuss the characters\' feelings.';
      case 'persistence':
        return 'Celebrate effort and trying. Say things like "Great work—you kept trying even when it was hard!"';
      case 'attention_span':
        return 'Start with short activities (5–10 minutes) and gradually build up. Take breaks when needed.';
      case 'learning_growth':
        return 'Offer slightly harder challenges. If they\'re completing games easily, try the next difficulty level.';
      default:
        return 'Keep supporting your child\'s learning journey. Every practice helps!';
    }
  }
}
