import 'package:flutter/material.dart';

/// Data object representing a visual line segment connecting a matched pair of cards.
class ConnectionLine {
  final int wordId;
  final Offset start;
  final Offset end;
  final Color color;
  final double strokeWidth;

  const ConnectionLine({
    required this.wordId,
    required this.start,
    required this.end,
    this.color = const Color(0xFF00E676), // Vibrant Green Accent
    this.strokeWidth = 5.0,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConnectionLine &&
        other.wordId == wordId &&
        other.start == start &&
        other.end == end &&
        other.color == color &&
        other.strokeWidth == strokeWidth;
  }

  @override
  int get hashCode => Object.hash(wordId, start, end, color, strokeWidth);
}

/// CustomPainter rendering anti-aliased connection lines with glowing end caps on the Stack canvas.
class ConnectionPainter extends CustomPainter {
  final List<ConnectionLine> lines;

  ConnectionPainter({required this.lines});

  @override
  void paint(Canvas canvas, Size size) {
    for (final line in lines) {
      // Glow paint layer for ambient neon effect
      final glowPaint = Paint()
        ..color = line.color.withValues(alpha: 0.35)
        ..strokeWidth = line.strokeWidth * 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

      // Core crisp line paint layer
      final corePaint = Paint()
        ..color = line.color
        ..strokeWidth = line.strokeWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      // Calculate control points for a smooth cubic bezier curve
      final dx = (line.end.dx - line.start.dx).abs() * 0.4;
      final controlPoint1 = Offset(line.start.dx + dx, line.start.dy);
      final controlPoint2 = Offset(line.end.dx - dx, line.end.dy);

      final path = Path()
        ..moveTo(line.start.dx, line.start.dy)
        ..cubicTo(
          controlPoint1.dx,
          controlPoint1.dy,
          controlPoint2.dx,
          controlPoint2.dy,
          line.end.dx,
          line.end.dy,
        );

      // Draw background glow then sharp core curve
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, corePaint);

      // Draw rounded connector dots at end points
      final dotPaint = Paint()
        ..color = line.color
        ..style = PaintingStyle.fill;

      canvas.drawCircle(line.start, line.strokeWidth * 1.2, dotPaint);
      canvas.drawCircle(line.end, line.strokeWidth * 1.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ConnectionPainter oldDelegate) {
    return oldDelegate.lines != lines;
  }
}
