import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/recognized_number.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';
import 'package:whiteboard/models/writing_mode.dart';

void main() {
  test('committed strokes support undo and redo', () {
    final controller = WhiteboardController();
    final stroke = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.add(const Offset(10, 10));

    controller.commitStroke(stroke);
    expect(controller.board.strokes, hasLength(1));

    controller.undo();
    expect(controller.board.strokes, isEmpty);
    expect(controller.board.redoHistory, hasLength(1));

    controller.redo();
    expect(controller.board.strokes, hasLength(1));
  });

  test('clearing a board is one undoable action', () {
    final controller = WhiteboardController();
    final stroke = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.add(const Offset(10, 10));

    controller
      ..commitStroke(stroke)
      ..commitStroke(stroke)
      ..clearBoard();
    expect(controller.board.strokes, isEmpty);

    controller.undo();
    expect(controller.board.strokes, hasLength(2));

    controller.redo();
    expect(controller.board.strokes, isEmpty);
  });

  test('recognized numbers can be undone, redone, and cleared', () {
    final controller = WhiteboardController()..writingMode = WritingMode.normal;
    final stroke = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.add(const Offset(10, 10));
    const number = RecognizedNumber(
      text: '8',
      bounds: Rect.fromLTWH(0, 0, 20, 30),
      color: Colors.white,
    );

    controller
      ..commitStroke(stroke)
      ..replaceStrokesWithNumber(<DrawingStroke>[stroke], number);
    expect(controller.board.strokes, isEmpty);
    expect(controller.board.recognizedNumbers, <RecognizedNumber>[number]);

    controller.undo();
    expect(controller.board.strokes, <DrawingStroke>[stroke]);
    expect(controller.board.recognizedNumbers, isEmpty);

    controller.redo();
    expect(controller.board.strokes, isEmpty);
    expect(controller.board.recognizedNumbers, <RecognizedNumber>[number]);

    controller.clearBoard();
    controller.undo();
    expect(controller.board.recognizedNumbers, <RecognizedNumber>[number]);
  });

  test('smooth mode applies the smoother when committing a stroke', () {
    final controller = WhiteboardController()..writingMode = WritingMode.smooth;
    final stroke =
        DrawingStroke(brush: BrushStyle.roundPen, color: Colors.white)
          ..points.addAll(const <Offset>[
            Offset(0, 0),
            Offset(0, 10),
            Offset(10, 10),
          ]);

    controller.commitStroke(stroke);

    expect(stroke.points.length, greaterThan(3));
    expect(stroke.points.first, const Offset(0, 0));
    expect(stroke.points.last, const Offset(10, 10));
    expect(stroke.points, isNot(contains(const Offset(0, 10))));
  });

  test('color cycling skips disabled colors and keeps one color enabled', () {
    final controller = WhiteboardController();
    final firstColor = controller.palette.first;
    final secondColor = controller.palette[1];
    final thirdColor = controller.palette[2];

    expect(controller.togglePaletteColor(secondColor), isTrue);
    expect(controller.togglePaletteColor(thirdColor), isTrue);
    controller.cycleColor();
    expect(controller.activeColor, controller.palette[3]);

    for (final color
        in controller.palette.skip(1).where(controller.isColorEnabled)) {
      controller.togglePaletteColor(color);
    }
    expect(controller.enabledColorCount, 1);
    expect(controller.togglePaletteColor(firstColor), isFalse);
    expect(controller.isColorEnabled(firstColor), isTrue);
  });

  test('color cycling wraps and board navigation wraps', () {
    final controller = WhiteboardController();
    for (var i = 0; i < controller.palette.length; i++) {
      controller.cycleColor();
    }
    expect(controller.activeColorIndex, 0);

    controller.previousBoard();
    expect(controller.boardIndex, 2);
    controller.nextBoard();
    expect(controller.boardIndex, 0);
  });
}
