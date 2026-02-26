import 'package:flutter/material.dart';

/// Draggable letter box widget for vocabulary game.
///
/// Each letter can be dragged from the pool to the drop zone.
class LetterBoxWidget extends StatelessWidget {
  final String letter;
  final bool isDragging;
  final double width;
  final double height;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragCompleted;
  final VoidCallback? onDragCanceled;

  const LetterBoxWidget({
    super.key,
    required this.letter,
    this.width = 56.0,
    this.height = 56.0,
    this.isDragging = false,
    this.onDragStarted,
    this.onDragCompleted,
    this.onDragCanceled,
  });

  @override
  Widget build(BuildContext context) {
    return Draggable<String>(
      data: letter,
      onDragStarted: onDragStarted,
      onDragCompleted: onDragCompleted,
      onDraggableCanceled: (_, __) => onDragCanceled?.call(),
      feedback: Material(
        color: Colors.transparent,
        child: _buildLetterBox(isDragging: true, opacity: 0.7),
      ),
      childWhenDragging: _buildLetterBox(isDragging: false, opacity: 0.3),
      child: _buildLetterBox(),
    );
  }

  Widget _buildLetterBox({bool isDragging = false, double opacity = 1.0}) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        decoration: BoxDecoration(
          color: isDragging ? Colors.blue[300] : Colors.blue[100],
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: isDragging ? Colors.blue[700]! : Colors.blue[300]!,
            width: 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            letter.toUpperCase(),
            style: TextStyle(
              fontSize: width <= 40 ? 14.0 : 16.0,
              fontWeight: FontWeight.bold,
              color: Colors.blue[900],
            ),
          ),
        ),
      ),
    );
  }
}
