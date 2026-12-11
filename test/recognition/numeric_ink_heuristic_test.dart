import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/recognition/numeric_ink_heuristic.dart';

void main() {
  test('recognizes a clean standalone vertical stroke as one', () {
    final stroke =
        DrawingStroke(brush: BrushStyle.roundPen, color: Colors.white)
          ..points.addAll(const <Offset>[
            Offset(100, 20),
            Offset(101, 45),
            Offset(100, 75),
          ]);

    expect(recognizeSimpleVerticalOne(<DrawingStroke>[stroke]), '1');
  });

  test('does not interpret a short or wobbly stroke as one', () {
    final shortStroke = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.addAll(const <Offset>[Offset(10, 10), Offset(10, 20)]);
    final wobblyStroke =
        DrawingStroke(brush: BrushStyle.roundPen, color: Colors.white)
          ..points.addAll(const <Offset>[
            Offset(10, 10),
            Offset(30, 30),
            Offset(10, 50),
          ]);

    expect(recognizeSimpleVerticalOne(<DrawingStroke>[shortStroke]), isNull);
    expect(recognizeSimpleVerticalOne(<DrawingStroke>[wobblyStroke]), isNull);
  });

  test('detects wide flat strokes as underlines rather than minus signs', () {
    final underline = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.addAll(const <Offset>[Offset(20, 100), Offset(180, 102)]);
    final minus = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.addAll(const <Offset>[Offset(20, 100), Offset(55, 101)]);

    expect(isLikelyUnderlineOrRule(<DrawingStroke>[underline]), isTrue);
    expect(isLikelyUnderlineOrRule(<DrawingStroke>[minus]), isFalse);
  });
}
