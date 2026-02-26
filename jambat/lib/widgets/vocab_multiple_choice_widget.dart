import 'package:flutter/material.dart';

// DEPRECATED: Vocabulary game no longer uses multiple choice validation.
// Tracing completion (≥60% coverage) is now sufficient for word success.
// This widget is preserved for historical reference only.

/// Widget for multiple choice word selection after tracing.
/// Displays 3 options: 1 correct word + 2 distractors.
class VocabMultipleChoiceWidget extends StatefulWidget {
  final String targetWord;
  final List<String> options;
  final Function(String selectedWord, bool isCorrect) onAnswerSelected;

  const VocabMultipleChoiceWidget({
    super.key,
    required this.targetWord,
    required this.options,
    required this.onAnswerSelected,
  });

  @override
  State<VocabMultipleChoiceWidget> createState() =>
      _VocabMultipleChoiceWidgetState();
}

class _VocabMultipleChoiceWidgetState extends State<VocabMultipleChoiceWidget> {
  String? _selectedWord;
  bool _isLocked = false;

  void _handleTap(String word) {
    if (_isLocked) return;

    setState(() {
      _selectedWord = word;
      _isLocked = true;
    });

    final isCorrect = word.toLowerCase() == widget.targetWord.toLowerCase();

    // Delay callback to show visual feedback
    Future.delayed(const Duration(milliseconds: 500), () {
      widget.onAnswerSelected(word, isCorrect);
    });
  }

  Color _getButtonColor(String word) {
    if (_selectedWord == null) {
      return Colors.blue.shade100;
    }

    if (_selectedWord == word) {
      final isCorrect = word.toLowerCase() == widget.targetWord.toLowerCase();
      return isCorrect ? Colors.green.shade200 : Colors.red.shade200;
    }

    return Colors.grey.shade300;
  }

  IconData? _getButtonIcon(String word) {
    if (_selectedWord == null) return null;

    if (_selectedWord == word) {
      final isCorrect = word.toLowerCase() == widget.targetWord.toLowerCase();
      return isCorrect ? Icons.check_circle : Icons.cancel;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Question text
          Text(
            'Which one is ${widget.targetWord.toUpperCase()}?',
            style: const TextStyle(fontSize: 28.0, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48.0),

          // Options
          ...widget.options.map(
            (word) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: _buildOptionButton(word),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String word) {
    return SizedBox(
      width: double.infinity,
      height: 80.0,
      child: ElevatedButton(
        onPressed: _isLocked ? null : () => _handleTap(word),
        style: ElevatedButton.styleFrom(
          backgroundColor: _getButtonColor(word),
          foregroundColor: Colors.black87,
          elevation: _selectedWord == word ? 8.0 : 2.0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              word.toUpperCase(),
              style: const TextStyle(
                fontSize: 32.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_getButtonIcon(word) != null) ...[
              const SizedBox(width: 16.0),
              Icon(
                _getButtonIcon(word),
                size: 36.0,
                color:
                    _selectedWord == word &&
                        word.toLowerCase() == widget.targetWord.toLowerCase()
                    ? Colors.green.shade700
                    : Colors.red.shade700,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
