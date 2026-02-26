import 'package:flutter/material.dart';

/// Simple instruction widget for tracing activity.
///
/// Shows "Trace the letters!" hint only.
/// The target word is displayed within WordTraceWidget itself.
class WordPuzzleWidget extends StatelessWidget {
  const WordPuzzleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.edit, color: Colors.orange[700], size: 20.0),
        const SizedBox(width: 8.0),
        const Text(
          'Trace the letters!',
          style: TextStyle(
            fontSize: 20.0,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
