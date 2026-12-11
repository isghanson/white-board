import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/drawing/canvas_painter.dart';
import 'package:whiteboard/models/board_style.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/writing_mode.dart';
import 'package:whiteboard/screens/board_screen.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';

void main() {
  testWidgets('tapping a palette color selects it without drawing', (
    tester,
  ) async {
    final controller = WhiteboardController();
    await tester.pumpWidget(
      MaterialApp(home: BoardScreen(controller: controller)),
    );

    final color = controller.palette[1];
    await tester.tap(find.byKey(ValueKey('palette-color-${color.toARGB32()}')));

    expect(controller.activeColor, color);
    expect(controller.board.strokes, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('four-finger hold clears the page as one undoable action', (
    tester,
  ) async {
    final controller = WhiteboardController();
    final stroke = DrawingStroke(
      brush: BrushStyle.roundPen,
      color: Colors.white,
    )..points.add(const Offset(10, 10));
    controller.commitStroke(stroke);

    await tester.pumpWidget(
      MaterialApp(home: BoardScreen(controller: controller)),
    );
    expect(find.text('1'), findsOneWidget);

    final gestures = <TestGesture>[];
    for (var index = 0; index < 4; index++) {
      gestures.add(
        await tester.startGesture(
          Offset(40 + index * 24, 80),
          pointer: index + 1,
        ),
      );
    }

    await tester.pump(const Duration(seconds: 1));
    expect(controller.board.strokes, isEmpty);

    controller.undo();
    expect(controller.board.strokes, hasLength(1));

    for (final gesture in gestures) {
      await gesture.up();
    }
  });

  testWidgets('auto-corrected numbers render when no strokes remain', (
    tester,
  ) async {
    final controller = WhiteboardController()
      ..writingMode = WritingMode.digitRecognition;

    await tester.pumpWidget(
      MaterialApp(home: BoardScreen(controller: controller)),
    );

    final gesture = await tester.startGesture(const Offset(100, 100));
    await gesture.moveBy(const Offset(0, 80));
    await gesture.up();

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(controller.board.strokes, isEmpty);
    expect(controller.board.recognizedNumbers, hasLength(1));
    expect(controller.board.recognizedNumbers.single.text, '1');

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    CanvasPainter(
      strokes: controller.board.strokes,
      activeStroke: null,
      boardStyle: BoardStyle.blank,
      spacing: 48,
      recognizedNumbers: controller.board.recognizedNumbers,
      recognizedFontSize: 40,
    ).paint(canvas, const Size(240, 240));
    final picture = recorder.endRecording();
    final image = await tester.runAsync(() => picture.toImage(240, 240));
    final bytes = await tester.runAsync(() => image!.toByteData());

    var nonBackgroundPixels = 0;
    for (var i = 0; i < bytes!.lengthInBytes; i += 4) {
      final r = bytes.getUint8(i);
      final g = bytes.getUint8(i + 1);
      final b = bytes.getUint8(i + 2);
      if (r != 0x05 || g != 0x05 || b != 0x05) {
        nonBackgroundPixels++;
      }
    }
    expect(nonBackgroundPixels, greaterThan(0));
  });

  testWidgets(
    'fast auto-correct converts arithmetic symbols and keeps underlines',
    (tester) async {
      const channel = MethodChannel('google_mlkit_digital_ink_recognizer');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'vision#manageInkModels') {
          return true;
        }
        if (call.method == 'vision#startDigitalInkRecognizer') {
          return <Map<String, dynamic>>[
            <String, dynamic>{'text': '+', 'score': -2.0},
            <String, dynamic>{'text': 't', 'score': -1.8},
          ];
        }
        return null;
      });

      final controller = WhiteboardController()
        ..writingMode = WritingMode.digitRecognition;

      await tester.pumpWidget(
        MaterialApp(home: BoardScreen(controller: controller)),
      );

      final plusStroke = await tester.startGesture(const Offset(80, 120));
      await plusStroke.moveBy(const Offset(40, 0));
      await plusStroke.up();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(controller.board.strokes, isEmpty);
      expect(controller.board.recognizedNumbers, hasLength(1));
      expect(controller.board.recognizedNumbers.single.text, '+');

      final underline = await tester.startGesture(const Offset(40, 220));
      await underline.moveBy(const Offset(140, 0));
      await underline.up();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(controller.board.strokes, hasLength(1));
      expect(controller.board.recognizedNumbers, hasLength(1));

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
}
