import 'package:flutter/material.dart';

/// Failure widget displayed after time expires or incorrect answer.
///
/// Shows correct answer and offers retry or skip options.
class VocabFailureWidget extends StatelessWidget {
  final String correctAnswer;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onSkip;

  const VocabFailureWidget({
    super.key,
    required this.correctAnswer,
    required this.canRetry,
    required this.onRetry,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
            maxWidth: 320,
          ),
          child: SingleChildScrollView(
            child: Card(
              margin: const EdgeInsets.all(12.0),
              elevation: 8.0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Timer expired icon
                    Icon(
                      Icons.timer_off,
                      size: 48.0,
                      color: Colors.orange[700],
                    ),
                    const SizedBox(height: 8.0),

                    // "Time's up!" or "Not quite!" text
                    Text(
                      canRetry ? "Time's up!" : "Not quite!",
                      style: TextStyle(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange[700],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8.0),

                    // "The word was:" text
                    Text(
                      'The word was:',
                      style: TextStyle(fontSize: 12.0, color: Colors.grey[700]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4.0),

                    // Correct answer
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 8.0,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: Colors.blue[300]!,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        correctAnswer.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 1.0,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 12.0),

                    // Action buttons
                    if (canRetry) ...[
                      ElevatedButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.replay),
                        label: const Text('Try Again (15s)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24.0,
                            vertical: 16.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      TextButton(onPressed: onSkip, child: const Text('Skip')),
                    ] else ...[
                      ElevatedButton(
                        onPressed: onSkip,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32.0,
                            vertical: 16.0,
                          ),
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(fontSize: 18.0),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
