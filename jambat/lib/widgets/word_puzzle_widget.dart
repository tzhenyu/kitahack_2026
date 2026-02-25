import 'package:flutter/material.dart';

/// Word puzzle widget showing the challenge and hint.
///
/// Displays "Can you complete the word?" with a word count hint.
class WordPuzzleWidget extends StatelessWidget {
  final int wordLength;
  final String hint;

  const WordPuzzleWidget({
    super.key,
    required this.wordLength,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Complete the word!',
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          hint,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.0,
            color: Colors.grey[700],
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lightbulb_outline,
              color: Colors.orange[700],
              size: 16.0,
            ),
            const SizedBox(width: 4.0),
            Text(
              '$wordLength letters',
              style: TextStyle(
                fontSize: 13.0,
                color: Colors.orange[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
