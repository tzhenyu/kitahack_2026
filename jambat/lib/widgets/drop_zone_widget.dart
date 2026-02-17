import 'package:flutter/material.dart';
import '../services/logger_service.dart';

/// Drop zone widget for accepting dragged letters.
///
/// Displays placeholder boxes and allows letters to be dropped and reordered.
class DropZoneWidget extends StatelessWidget {
  final int targetWordLength;
  final List<String> droppedLetters;
  final Function(String letter, int position) onLetterDropped;
  final Function(int position) onLetterRemoved;

  const DropZoneWidget({
    super.key,
    required this.targetWordLength,
    required this.droppedLetters,
    required this.onLetterDropped,
    required this.onLetterRemoved,
  });

  @override
  Widget build(BuildContext context) {
    Logger.info('DropZone creating $targetWordLength slots');
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: List.generate(targetWordLength, (index) {
            return _buildDropSlot(index);
          }),
        ),
      ),
    );
  }

  Widget _buildDropSlot(int position) {
    final hasLetter = position < droppedLetters.length;
    final letter = hasLetter ? droppedLetters[position] : null;

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) {
        onLetterDropped(details.data, position);
      },
      builder: (context, candidateData, rejectedData) {
        final bool isDraggedOver = candidateData.isNotEmpty;

        return Container(
          width: 56,
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 4.0),
          decoration: BoxDecoration(
            color: isDraggedOver
                ? Colors.green[100]
                : (hasLetter ? Colors.white : Colors.grey[200]),
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: isDraggedOver
                  ? Colors.green
                  : (hasLetter ? Colors.blue[300]! : Colors.grey[400]!),
              width: 2.0,
            ),
            boxShadow: hasLetter
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4.0,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: hasLetter
              ? GestureDetector(
                  onTap: () => onLetterRemoved(position),
                  child: Center(
                    child: Text(
                      letter!.toUpperCase(),
                      style: TextStyle(
                        fontSize: 28.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[900],
                      ),
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    '?',
                    style: TextStyle(fontSize: 24.0, color: Colors.grey[500]),
                  ),
                ),
        );
      },
    );
  }
}
