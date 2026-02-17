import 'package:flutter/material.dart';
import '../models/vocabulary_word.dart';

/// Success widget displayed after correct word completion.
///
/// Shows celebration animation, definition, and audio button.
class VocabSuccessWidget extends StatelessWidget {
  final VocabularyWord word;
  final VoidCallback onNext;
  final VoidCallback? onPlayAudio;

  const VocabSuccessWidget({
    super.key,
    required this.word,
    required this.onNext,
    this.onPlayAudio,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(24.0),
          elevation: 8.0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Success icon
                Icon(Icons.celebration, size: 80.0, color: Colors.green[600]),
                const SizedBox(height: 16.0),

                // "Great job!" text
                const Text(
                  'Great job!',
                  style: TextStyle(
                    fontSize: 32.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 16.0),

                // Word
                Text(
                  word.word.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 28.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16.0),

                // Definition
                Text(
                  word.definition,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16.0, color: Colors.grey[800]),
                ),
                const SizedBox(height: 12.0),

                // Example sentence
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    word.exampleSentence,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.0,
                      color: Colors.blue[900],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const SizedBox(height: 20.0),

                // Audio button
                if (onPlayAudio != null)
                  ElevatedButton.icon(
                    onPressed: onPlayAudio,
                    icon: const Icon(Icons.volume_up),
                    label: const Text('Play Pronunciation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 12.0,
                      ),
                    ),
                  ),
                const SizedBox(height: 12.0),

                // Next button
                ElevatedButton(
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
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
            ),
          ),
        ),
      ),
    );
  }
}
