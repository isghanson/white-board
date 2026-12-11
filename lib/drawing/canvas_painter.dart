import 'package:flutter/material.dart';
import 'package:whiteboard/models/board_style.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/recognized_number.dart';

class CanvasPainter extends CustomPainter {
  CanvasPainter({
    required this.strokes,
    required this.activeStroke,
    required this.boardStyle,
    required this.spacing,
    required this.recognizedNumbers,
    this.recognizedFontSize = 32,
  });

  final List<DrawingStroke> strokes;
  final DrawingStroke? activeStroke;
  final BoardStyle boardStyle;
  final double spacing;
  final List<RecognizedNumber> recognizedNumbers;
  final double recognizedFontSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFF050505), BlendMode.src);
    _paintBoardStyle(canvas, size);
    for (final stroke in [...strokes, ?activeStroke]) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.brush.width
        ..strokeCap = stroke.brush.cap
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.brush.width / 2,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path()
          ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
        for (var i = 1; i < stroke.points.length; i++) {
          path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }

    for (final number in recognizedNumbers) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: number.text,
          style: TextStyle(
            color: number.color,
            fontSize: recognizedFontSize,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(
          number.bounds.center.dx - textPainter.width / 2,
          number.bounds.center.dy - textPainter.height / 2,
        ),
      );
    }
  }

  void _paintBoardStyle(Canvas canvas, Size size) {
    if (boardStyle == BoardStyle.blank) return;

    final stylePaint = Paint()
      ..color = const Color(0xFF252525)
      ..strokeWidth = 1;
    for (double y = 0; y <= size.height; y += spacing) {
      if (boardStyle == BoardStyle.ruled ||
          boardStyle == BoardStyle.squareGrid) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), stylePaint);
      }
    }

    if (boardStyle == BoardStyle.squareGrid) {
      for (double x = 0; x <= size.width; x += spacing) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), stylePaint);
      }
    } else if (boardStyle == BoardStyle.dotted) {
      final dotPaint = Paint()
        ..color = const Color(0xFF454545)
        ..style = PaintingStyle.fill;
      for (double y = 0; y <= size.height; y += spacing) {
        for (double x = 0; x <= size.width; x += spacing) {
          canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CanvasPainter oldDelegate) => true;
}
