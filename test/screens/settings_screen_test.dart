import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/app.dart';
import 'package:whiteboard/models/writing_mode.dart';
import 'package:whiteboard/screens/settings_screen.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';

void main() {
  testWidgets('settings shows brush, palette, and start action', (
    tester,
  ) async {
    await tester.pumpWidget(const WhiteboardApp());

    expect(find.text('Whiteboard'), findsOneWidget);
    expect(find.text('Brush'), findsOneWidget);
    expect(find.text('Writing mode'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Board style'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Palette order and colors'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Palette order and colors'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Gesture guide'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Gesture guide'), findsOneWidget);
    expect(
      find.textContaining('2-finger swipe left/right: undo/redo'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Hold 4 fingers still for 1 second: clear this page'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Start drawing'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Start drawing'), findsOneWidget);
  });

  testWidgets('writing sound can be disabled and its volume adjusted', (
    tester,
  ) async {
    final controller = WhiteboardController();
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(controller: controller)),
    );

    final soundSwitch = find.widgetWithText(SwitchListTile, 'Pencil on paper');
    await tester.scrollUntilVisible(soundSwitch, 300);
    expect(controller.writingSoundEnabled, isTrue);

    await tester.drag(find.byType(Slider).first, const Offset(50, 0));
    await tester.pump();
    expect(controller.writingSoundVolume, isNot(0.8));

    await tester.tap(soundSwitch);
    await tester.pump();
    expect(controller.writingSoundEnabled, isFalse);
    expect(tester.widget<Slider>(find.byType(Slider).first).onChanged, isNull);

    await tester.tap(soundSwitch);
    await tester.pump();
    expect(controller.writingSoundEnabled, isTrue);
    expect(
      tester.widget<Slider>(find.byType(Slider).first).onChanged,
      isNotNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('number mode reports and downloads the model status', (
    tester,
  ) async {
    const channel = MethodChannel('google_mlkit_digital_ink_recognizer');
    var modelDownloaded = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.arguments['model'], 'en-US');
      switch (call.arguments['task']) {
        case 'check':
          return modelDownloaded;
        case 'download':
          expect(call.arguments['wifi'], isTrue);
          modelDownloaded = true;
          return 'success';
      }
      fail('Unexpected model-manager task: ${call.arguments['task']}');
    });

    final controller = WhiteboardController();
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(controller: controller)),
    );
    await tester.tap(find.byType(DropdownButtonFormField<WritingMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto-correct numbers').last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Model not downloaded. Download it once to enable auto-correction.',
      ),
      findsOneWidget,
    );
    final fontSizeField = find.widgetWithText(
      TextFormField,
      'Auto-correct font size',
    );
    expect(fontSizeField, findsOneWidget);
    await tester.enterText(fontSizeField, '200');
    await tester.pump();
    expect(controller.recognizedFontSize, 200);

    await tester.tap(find.text('Download offline number model (Wi-Fi)'));
    await tester.pumpAndSettle();
    expect(
      find.text('Model downloaded. Number recognition is ready offline.'),
      findsOneWidget,
    );

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
