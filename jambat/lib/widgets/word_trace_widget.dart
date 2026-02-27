import 'package:flutter/material.dart';

/// Number of horizontal cells per letter for coverage tracking.
const int _kCols = 5;

/// Number of vertical cells per letter for coverage tracking.
const int _kRows = 3;

/// Total cells per letter (2-D grid).
const int _kCellsPerLetter = _kCols * _kRows; // 15

/// Widget for tracing word outlines with a finger.
///
/// Key improvements over the previous version:
/// - Strokes **accumulate** on the canvas (finger-lift does not erase previous strokes).
/// - Coverage is computed in **2-D** against the actual rendered letter bounding
///   boxes, so touching empty space above/below the text does not count.
/// - Green highlights are clipped to the letter rects, not the full widget height.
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
  /// Each element is one continuous stroke (finger-down → finger-up).
  final List<List<Offset>> _allStrokes = [];

  /// Set of covered cell IDs: `letterIndex * 50 + row * 10 + col`.
  final Set<int> _coveredRegions = {};

  int get _totalRegions => widget.word.length * _kCellsPerLetter;

  /// Cached letter rects so recomputation is skipped when the size is unchanged.
  List<Rect> _cachedLetterRects = [];
  Size? _cachedSize;

  // ── Gesture handlers ──────────────────────────────────────────────────────

  void _handlePanStart(DragStartDetails details) {
    setState(() => _allStrokes.add([details.localPosition]));
    _recordPoint(details.localPosition);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      if (_allStrokes.isEmpty) _allStrokes.add([]);
      _allStrokes.last.add(details.localPosition);
    });
    _recordPoint(details.localPosition);
  }

  void _handlePanEnd(DragEndDetails details) {
    // Coverage already notified inside _recordPoint; nothing extra needed.
  }

  // ── Coverage calculation ──────────────────────────────────────────────────

  void _recordPoint(Offset point) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final size = box.size;

    // Recompute rects only when the layout size has changed.
    if (size != _cachedSize || _cachedLetterRects.isEmpty) {
      _cachedLetterRects = _computeLetterRects(size);
      _cachedSize = size;
    }

    bool changed = false;
    for (int li = 0; li < _cachedLetterRects.length; li++) {
      final rect = _cachedLetterRects[li];
      if (!rect.isEmpty && rect.contains(point)) {
        final col = ((point.dx - rect.left) / rect.width * _kCols)
            .floor()
            .clamp(0, _kCols - 1);
        final row = ((point.dy - rect.top) / rect.height * _kRows)
            .floor()
            .clamp(0, _kRows - 1);
        // Mark the touched cell and its immediate neighbours (simulates
        // finger width so a single stroke through a letter covers it well).
        for (int dr = -1; dr <= 1; dr++) {
          for (int dc = -1; dc <= 1; dc++) {
            final nc = (col + dc).clamp(0, _kCols - 1);
            final nr = (row + dr).clamp(0, _kRows - 1);
            final cellId = li * _kCellsPerLetter + nr * _kCols + nc;
            if (_coveredRegions.add(cellId)) changed = true;
          }
        }
        break; // A point can only be inside one letter at a time.
      }
    }

    if (changed) {
      final coverage = (_coveredRegions.length / _totalRegions) * 100;
      widget.onCoverageChanged(coverage.clamp(0.0, 100.0));
    }
  }

  /// Measures the bounding rect of each character in the word using the same
  /// font parameters as the visible text, so hit-test zones exactly match what
  /// the child sees on screen.
  List<Rect> _computeLetterRects(Size size) {
    final style = TextStyle(
      fontSize: widget.fontSize,
      fontWeight: FontWeight.bold,
      letterSpacing: 4.0,
    );

    final fullText = widget.word.toUpperCase();
    final painter = TextPainter(
      text: TextSpan(text: fullText, style: style),
      textDirection: TextDirection.ltr,
    );
    painter.layout(minWidth: 0, maxWidth: size.width);

    final xOffset = (size.width - painter.width) / 2;
    final yOffset = (size.height - painter.height) / 2;

    final List<Rect> rects = [];
    for (int i = 0; i < fullText.length; i++) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      if (boxes.isNotEmpty) {
        final box = boxes.first;
        rects.add(Rect.fromLTRB(
          box.left + xOffset,
          box.top + yOffset,
          box.right + xOffset,
          box.bottom + yOffset,
        ));
      } else {
        // Fallback: zero-size rect so coverage logic skips the character.
        rects.add(Rect.zero);
      }
    }
    return rects;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Canvas height is sized tightly around the text so empty space above/below
    // is minimal and does not capture stray touches.
    final canvasHeight = widget.fontSize * 1.6 + 40;

    return GestureDetector(
      onPanStart: _handlePanStart,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      child: CustomPaint(
        painter: _WordTracePainter(
          word: widget.word,
          allStrokes: _allStrokes,
          coveredRegions: _coveredRegions,
          cachedLetterRects: _cachedLetterRects,
          wordColor: widget.wordColor,
          dottedColor: widget.dottedColor,
          tracedColor: widget.tracedColor,
          strokeColor: widget.strokeColor,
          fontSize: widget.fontSize,
          showSolidWord: widget.showSolidWord,
        ),
        child: SizedBox(width: double.infinity, height: canvasHeight),
      ),
    );
  }
}

// ── Painter ──────────────────────────────────────────────────────────────────

/// CustomPainter that renders the solid word, dashed guide boxes, green
/// coverage highlights (clipped to letter bounds), and all accumulated strokes.
class _WordTracePainter extends CustomPainter {
  final String word;
  final List<List<Offset>> allStrokes;
  final Set<int> coveredRegions;
  final List<Rect> cachedLetterRects;
  final Color wordColor;
  final Color dottedColor;
  final Color tracedColor;
  final Color strokeColor;
  final double fontSize;
  final bool showSolidWord;

  const _WordTracePainter({
    required this.word,
    required this.allStrokes,
    required this.coveredRegions,
    required this.cachedLetterRects,
    required this.wordColor,
    required this.dottedColor,
    required this.tracedColor,
    required this.strokeColor,
    required this.fontSize,
    required this.showSolidWord,
  });

  TextStyle get _style => TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        letterSpacing: 4.0,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final rects = _resolveLetterRects(size);

    if (showSolidWord) _drawSolidWord(canvas, size);
    _drawDottedGuides(canvas, rects);
    _drawTracedRegions(canvas, rects);
    _drawAllStrokes(canvas);
  }

  /// Returns the cached rects if they cover the right number of letters,
  /// otherwise recomputes them from the painter size.
  List<Rect> _resolveLetterRects(Size size) {
    if (cachedLetterRects.length == word.length) return cachedLetterRects;

    final fullText = word.toUpperCase();
    final painter = TextPainter(
      text: TextSpan(text: fullText, style: _style),
      textDirection: TextDirection.ltr,
    );
    painter.layout(minWidth: 0, maxWidth: size.width);

    final xOffset = (size.width - painter.width) / 2;
    final yOffset = (size.height - painter.height) / 2;

    final List<Rect> rects = [];
    for (int i = 0; i < fullText.length; i++) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      if (boxes.isNotEmpty) {
        final b = boxes.first;
        rects.add(Rect.fromLTRB(
          b.left + xOffset,
          b.top + yOffset,
          b.right + xOffset,
          b.bottom + yOffset,
        ));
      } else {
        rects.add(Rect.zero);
      }
    }
    return rects;
  }

  void _drawSolidWord(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(
          text: word.toUpperCase(), style: _style.copyWith(color: wordColor)),
      textDirection: TextDirection.ltr,
    );
    painter.layout(minWidth: 0, maxWidth: size.width);
    painter.paint(
      canvas,
      Offset(
        (size.width - painter.width) / 2,
        (size.height - painter.height) / 2,
      ),
    );
  }

  void _drawDottedGuides(Canvas canvas, List<Rect> rects) {
    if (rects.isEmpty) return;

    final paint = Paint()
      ..color = dottedColor.withValues(alpha: 0.3)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.fill;

    const dotSpacing = 7.0;
    const dotRadius = 2.5;

    for (final rect in rects) {
      if (rect.isEmpty) continue;
      // Top edge
      for (double x = rect.left; x <= rect.right; x += dotSpacing) {
        canvas.drawCircle(Offset(x, rect.top), dotRadius, paint);
      }
      // Bottom edge
      for (double x = rect.left; x <= rect.right; x += dotSpacing) {
        canvas.drawCircle(Offset(x, rect.bottom), dotRadius, paint);
      }
      // Left edge
      for (double y = rect.top; y <= rect.bottom; y += dotSpacing) {
        canvas.drawCircle(Offset(rect.left, y), dotRadius, paint);
      }
      // Right edge
      for (double y = rect.top; y <= rect.bottom; y += dotSpacing) {
        canvas.drawCircle(Offset(rect.right, y), dotRadius, paint);
      }
    }
  }

  void _drawTracedRegions(Canvas canvas, List<Rect> rects) {
    if (coveredRegions.isEmpty || rects.isEmpty) return;

    final paint = Paint()
      ..color = tracedColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    for (final cellId in coveredRegions) {
      final li = cellId ~/ _kCellsPerLetter;
      if (li >= rects.length) continue;
      final rect = rects[li];
      if (rect.isEmpty) continue;

      final remainder = cellId % _kCellsPerLetter;
      final row = remainder ~/ _kCols;
      final col = remainder % _kCols;

      final cellW = rect.width / _kCols;
      final cellH = rect.height / _kRows;

      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + col * cellW,
          rect.top + row * cellH,
          cellW,
          cellH,
        ),
        paint,
      );
    }
  }

  void _drawAllStrokes(Canvas canvas) {
    final paint = Paint()
      ..color = strokeColor.withValues(alpha: 0.85)
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in allStrokes) {
      if (stroke.length < 2) continue;

      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);

      for (int i = 1; i < stroke.length; i++) {
        if (i < stroke.length - 1) {
          // Smooth quadratic Bézier through midpoints.
          final mid = Offset(
            (stroke[i].dx + stroke[i + 1].dx) / 2,
            (stroke[i].dy + stroke[i + 1].dy) / 2,
          );
          path.quadraticBezierTo(
            stroke[i].dx,
            stroke[i].dy,
            mid.dx,
            mid.dy,
          );
        } else {
          path.lineTo(stroke[i].dx, stroke[i].dy);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WordTracePainter old) => true;
}
