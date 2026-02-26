import 'package:flutter/material.dart';

/// Widget for tracing dotted word outlines with finger.
/// Displays the target word prominently with dotted outlines for tracing.
/// Similar to Writing Wizard - word and tracing are in the same layer.
class WordTraceWidget extends StatefulWidget {
  final String word;
  final Function(double coveragePercentage) onCoverageChanged;
  final Color wordColor;
  final Color dottedColor;
  final Color tracedColor;
  final Color strokeColor;
  final double fontSize;
  final bool showSolidWord;

  const WordTraceWidget({
    super.key,
    required this.word,
    required this.onCoverageChanged,
    this.wordColor = Colors.black26,
    this.dottedColor = Colors.grey,
    this.tracedColor = Colors.green,
    this.strokeColor = Colors.blue,
    this.fontSize = 80.0,
    this.showSolidWord = true,
  });

  @override
  State<WordTraceWidget> createState() => _WordTraceWidgetState();
}

class _WordTraceWidgetState extends State<WordTraceWidget> {
  final List<Offset> _strokePoints = [];
  final Set<int> _coveredRegions = {};
  int _totalRegions = 0;

  @override
  void initState() {
    super.initState();
    // Calculate total regions based on word length
    _totalRegions = widget.word.length * 10; // 10 check points per letter
  }

  void _handlePanStart(DragStartDetails details) {
    setState(() {
      _strokePoints.clear();
      _strokePoints.add(details.localPosition);
    });
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      _strokePoints.add(details.localPosition);
      _updateCoverage(details.localPosition);
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    // Final coverage calculation
    _notifyCoverage();
  }

  void _updateCoverage(Offset touchPoint) {
    // Calculate which letter regions the touch point is near
    // This is a simplified heuristic - in production, you'd want more sophisticated hit detection
    final regionIndex = _calculateRegionIndex(touchPoint);
    if (regionIndex >= 0 && regionIndex < _totalRegions) {
      _coveredRegions.add(regionIndex);
      _notifyCoverage();
    }
  }

  int _calculateRegionIndex(Offset point) {
    // Estimate which region of the word is being traced
    // This is based on the layout calculated in the painter
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return -1;

    final size = box.size;
    final letterWidth = size.width / widget.word.length;
    final letterIndex = (point.dx / letterWidth).floor();

    if (letterIndex < 0 || letterIndex >= widget.word.length) return -1;

    // Subdivide each letter into vertical regions
    final localX = point.dx - (letterIndex * letterWidth);
    final subRegion = ((localX / letterWidth) * 10).floor();

    return letterIndex * 10 + subRegion;
  }

  void _notifyCoverage() {
    final coverage = (_coveredRegions.length / _totalRegions) * 100;
    widget.onCoverageChanged(coverage.clamp(0.0, 100.0));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: _handlePanStart,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      child: CustomPaint(
        painter: _WordTracePainter(
          word: widget.word,
          strokePoints: _strokePoints,
          coveredRegions: _coveredRegions,
          totalRegions: _totalRegions,
          wordColor: widget.wordColor,
          dottedColor: widget.dottedColor,
          tracedColor: widget.tracedColor,
          strokeColor: widget.strokeColor,
          fontSize: widget.fontSize,
          showSolidWord: widget.showSolidWord,
        ),
        child: Container(width: double.infinity, height: 200),
      ),
    );
  }
}

/// CustomPainter for rendering solid word, dotted outline, and traced strokes.
class _WordTracePainter extends CustomPainter {
  final String word;
  final List<Offset> strokePoints;
  final Set<int> coveredRegions;
  final int totalRegions;
  final Color wordColor;
  final Color dottedColor;
  final Color tracedColor;
  final Color strokeColor;
  final double fontSize;
  final bool showSolidWord;

  _WordTracePainter({
    required this.word,
    required this.strokePoints,
    required this.coveredRegions,
    required this.totalRegions,
    required this.wordColor,
    required this.dottedColor,
    required this.tracedColor,
    required this.strokeColor,
    required this.fontSize,
    required this.showSolidWord,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw solid word first (background)
    if (showSolidWord) {
      _drawSolidWord(canvas, size);
    }

    // Draw dotted word outline on top
    _drawDottedWord(canvas, size);

    // Draw traced regions overlay
    _drawTracedRegions(canvas, size);

    // Draw finger stroke path
    _drawStrokePath(canvas);
  }

  void _drawSolidWord(Canvas canvas, Size size) {
    final textStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      color: wordColor,
      letterSpacing: 4.0,
    );

    final textSpan = TextSpan(text: word.toUpperCase(), style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout(minWidth: 0, maxWidth: size.width);

    // Center the text
    final xOffset = (size.width - textPainter.width) / 2;
    final yOffset = (size.height - textPainter.height) / 2;

    textPainter.paint(canvas, Offset(xOffset, yOffset));
  }

  void _drawDottedWord(Canvas canvas, Size size) {
    // First, create text painter to get dimensions
    final textStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      color: dottedColor,
    );

    final textSpan = TextSpan(text: word.toUpperCase(), style: textStyle);

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout(minWidth: 0, maxWidth: size.width);

    // Center the text
    final xOffset = (size.width - textPainter.width) / 2;
    final yOffset = (size.height - textPainter.height) / 2;

    // Draw each letter as dotted outline
    final letters = word.toUpperCase().split('');
    double currentX = xOffset;

    for (final letter in letters) {
      final letterSpan = TextSpan(text: letter, style: textStyle);
      final letterPainter = TextPainter(
        text: letterSpan,
        textDirection: TextDirection.ltr,
      );
      letterPainter.layout();

      // Draw dotted border around letter
      _drawDottedLetterOutline(
        canvas,
        letter,
        Offset(currentX, yOffset),
        letterPainter.width,
        letterPainter.height,
      );

      currentX += letterPainter.width;
    }
  }

  void _drawDottedLetterOutline(
    Canvas canvas,
    String letter,
    Offset position,
    double width,
    double height,
  ) {
    final paint = Paint()
      ..color = dottedColor.withOpacity(0.05)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.fill;

    // Draw dots in a grid pattern to form letter outline
    final dotSpacing = 8.0;
    final dotRadius = 3.0;

    // Top border
    for (double x = position.dx; x <= position.dx + width; x += dotSpacing) {
      canvas.drawCircle(Offset(x, position.dy), dotRadius, paint);
    }

    // Bottom border
    for (double x = position.dx; x <= position.dx + width; x += dotSpacing) {
      canvas.drawCircle(Offset(x, position.dy + height), dotRadius, paint);
    }

    // Left border
    for (double y = position.dy; y <= position.dy + height; y += dotSpacing) {
      canvas.drawCircle(Offset(position.dx, y), dotRadius, paint);
    }

    // Right border
    for (double y = position.dy; y <= position.dy + height; y += dotSpacing) {
      canvas.drawCircle(Offset(position.dx + width, y), dotRadius, paint);
    }

    // Draw vertical lines through middle for better letter definition
    final midX = position.dx + width / 2;
    for (double y = position.dy; y <= position.dy + height; y += dotSpacing) {
      canvas.drawCircle(Offset(midX, y), dotRadius, paint);
    }

    // Draw horizontal line through middle
    final midY = position.dy + height / 2;
    for (double x = position.dx; x <= position.dx + width; x += dotSpacing) {
      canvas.drawCircle(Offset(x, midY), dotRadius, paint);
    }
  }

  void _drawTracedRegions(Canvas canvas, Size size) {
    // Highlight traced regions with green overlay
    final letterWidth = size.width / word.length;
    final paint = Paint()
      ..color = tracedColor.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    for (final regionIndex in coveredRegions) {
      final letterIndex = regionIndex ~/ 10;
      final subRegion = regionIndex % 10;

      final x = letterIndex * letterWidth + (subRegion * letterWidth / 10);
      final rect = Rect.fromLTWH(x, 0, letterWidth / 10, size.height);
      canvas.drawRect(rect, paint);
    }
  }

  void _drawStrokePath(Canvas canvas) {
    if (strokePoints.isEmpty) return;

    final paint = Paint()
      ..color = strokeColor.withOpacity(0.7)
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(strokePoints.first.dx, strokePoints.first.dy);

    for (int i = 1; i < strokePoints.length; i++) {
      path.lineTo(strokePoints[i].dx, strokePoints[i].dy);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WordTracePainter oldDelegate) {
    return strokePoints != oldDelegate.strokePoints ||
        coveredRegions != oldDelegate.coveredRegions;
  }
}
