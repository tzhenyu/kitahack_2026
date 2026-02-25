import 'package:flutter/material.dart';

/// Progress widget showing timer countdown and game progress.
///
/// Displays countdown number, progress bar, and score.
class VocabGameProgressWidget extends StatelessWidget {
  final int timeRemainingMs;
  final int currentWord;
  final int totalWords;
  final int correctAnswers;
  final int difficultyLevel;

  const VocabGameProgressWidget({
    super.key,
    required this.timeRemainingMs,
    required this.currentWord,
    required this.totalWords,
    required this.correctAnswers,
    required this.difficultyLevel,
  });

  @override
  Widget build(BuildContext context) {
    final seconds = (timeRemainingMs / 1000).ceil();
    final isLowTime = seconds <= 5;

    return Column(
      children: [
        // Top bar: Progress, Timer, Score
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Word progress
              Text(
                'Word $currentWord of $totalWords',
                style: const TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

              // Timer
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: isLowTime ? Colors.red[100] : Colors.blue[100],
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(
                    color: isLowTime ? Colors.red[300]! : Colors.blue[300]!,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.timer,
                      color: isLowTime ? Colors.red[700] : Colors.blue[700],
                      size: 14.0,
                    ),
                    const SizedBox(width: 2.0),
                    Text(
                      '${seconds}s',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                        color: isLowTime ? Colors.red[700] : Colors.blue[700],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Score
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Row(
                  children: [
                    Icon(Icons.star, color: Colors.green[700], size: 14.0),
                    const SizedBox(width: 2.0),
                    Text(
                      '$correctAnswers',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Progress bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: LinearProgressIndicator(
            value: totalWords > 0 ? (currentWord / totalWords) : 0.0,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(Colors.green[600]!),
            minHeight: 6.0,
          ),
        ),

        // Difficulty indicator
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            _getDifficultyLabel(difficultyLevel),
            style: TextStyle(
              fontSize: 12.0,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  String _getDifficultyLabel(int level) {
    switch (level) {
      case 1:
        return 'EASY MODE (30s)';
      case 2:
        return 'MEDIUM MODE (20s)';
      case 3:
        return 'HARD MODE (10s)';
      default:
        return 'MEDIUM MODE';
    }
  }
}
