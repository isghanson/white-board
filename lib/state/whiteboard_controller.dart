import 'package:flutter/material.dart';
import 'package:whiteboard/drawing/stroke_smoother.dart';
import 'package:whiteboard/models/board_style.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/recognized_number.dart';
import 'package:whiteboard/models/whiteboard_state.dart';
import 'package:whiteboard/models/writing_mode.dart';
import 'package:whiteboard/recognition/digital_ink_service.dart';

class WhiteboardController extends ChangeNotifier {
  final DigitalInkService digitRecognition = DigitalInkService();
  BrushStyle brush = BrushStyle.roundPen;
  WritingMode writingMode = WritingMode.normal;
  bool digitModelReady = false;
  bool digitModelChecking = false;
  bool digitModelDownloading = false;
  String? digitModelError;
  bool writingSoundEnabled = true;
  double writingSoundVolume = 0.8;
  List<Color> palette = const <Color>[
    Color(0xFFF5F5F5),
    Color(0xFF80CBC4),
    Color(0xFFFFB74D),
    Color(0xFFEF5350),
    Color(0xFF7E57C2),
  ];
  final Set<int> disabledPaletteColors = <int>{};
  BoardStyle boardStyle = BoardStyle.blank;
  double boardSpacing = 48;
  double recognizedFontSize = 32;
  int activeColorIndex = 0;
  int boardIndex = 0;
  final List<WhiteboardState> boards = List<WhiteboardState>.generate(
    16,
    (_) => WhiteboardState(),
  );

  WhiteboardState get board => boards[boardIndex];
  Color get activeColor => palette[activeColorIndex];
  int get enabledColorCount => palette
      .where((color) => !disabledPaletteColors.contains(color.toARGB32()))
      .length;

  bool isColorEnabled(Color color) =>
      !disabledPaletteColors.contains(color.toARGB32());

  void resetSessionConfig() {
    activeColorIndex = palette.indexWhere(isColorEnabled);
    boardIndex = 0;
  }

  bool togglePaletteColor(Color color) {
    final key = color.toARGB32();
    if (disabledPaletteColors.contains(key)) {
      disabledPaletteColors.remove(key);
    } else {
      if (enabledColorCount == 1) return false;
      disabledPaletteColors.add(key);
      if (!isColorEnabled(activeColor)) {
        activeColorIndex = palette.indexWhere(isColorEnabled);
      }
    }
    notifyListeners();
    return true;
  }

  void cycleColor() {
    for (var offset = 1; offset <= palette.length; offset++) {
      final index = (activeColorIndex + offset) % palette.length;
      if (isColorEnabled(palette[index])) {
        activeColorIndex = index;
        break;
      }
    }
    notifyListeners();
  }

  void selectColor(Color color) {
    final index = palette.indexOf(color);
    if (index < 0 || !isColorEnabled(color)) return;
    activeColorIndex = index;
    notifyListeners();
  }

  void commitStroke(DrawingStroke stroke) {
    if (stroke.points.isEmpty) return;
    if (writingMode == WritingMode.smooth) {
      final smoothedPoints = StrokeSmoother.smooth(stroke.points);
      stroke.points
        ..clear()
        ..addAll(smoothedPoints);
    }
    board.strokes.add(stroke);
    board.undoHistory.add(StrokeAdded(stroke));
    board.redoHistory.clear();
    notifyListeners();
  }

  Future<bool> downloadDigitModel() async {
    if (digitModelDownloading) return false;
    digitModelDownloading = true;
    digitModelError = null;
    notifyListeners();
    try {
      final downloaded = await digitRecognition.downloadModel();
      digitModelReady =
          downloaded && await digitRecognition.isModelDownloaded();
      if (!digitModelReady) {
        digitModelError =
            'The download finished, but the model is not available.';
      }
      return digitModelReady;
    } catch (error) {
      digitModelReady = false;
      digitModelError = error.toString();
      rethrow;
    } finally {
      digitModelDownloading = false;
      notifyListeners();
    }
  }

  Future<bool> refreshDigitModelStatus() async {
    if (digitModelChecking || digitModelDownloading) return digitModelReady;
    digitModelChecking = true;
    digitModelError = null;
    notifyListeners();
    try {
      digitModelReady = await digitRecognition.isModelDownloaded();
      return digitModelReady;
    } catch (error) {
      digitModelReady = false;
      digitModelError = error.toString();
      rethrow;
    } finally {
      digitModelChecking = false;
      notifyListeners();
    }
  }

  Future<String?> recognizeNumber(
    List<DrawingStroke> strokes,
    Size writingArea,
  ) async {
    if (!digitModelReady) await refreshDigitModelStatus();
    if (!digitModelReady) {
      throw StateError('Download the offline number model from setup first.');
    }
    return digitRecognition.recognizeNumber(strokes, writingArea);
  }

  bool replaceStrokesWithNumber(
    List<DrawingStroke> strokes,
    RecognizedNumber number,
  ) {
    if (strokes.isEmpty || !strokes.every(board.strokes.contains)) return false;
    board.strokes.removeWhere(strokes.contains);
    board.recognizedNumbers.add(number);
    board.undoHistory.add(RecognitionApplied(strokes, number));
    board.redoHistory.clear();
    notifyListeners();
    return true;
  }

  void undo() {
    if (board.undoHistory.isEmpty) return;
    final edit = board.undoHistory.removeLast();
    board.redoHistory.add(edit);
    switch (edit) {
      case StrokeAdded():
        board.strokes.removeLast();
      case BoardCleared(:final strokes, :final recognizedNumbers):
        board.strokes
          ..clear()
          ..addAll(strokes);
        board.recognizedNumbers
          ..clear()
          ..addAll(recognizedNumbers);
      case RecognitionApplied(:final strokes, :final number):
        board.recognizedNumbers.remove(number);
        board.strokes.addAll(strokes);
    }
    notifyListeners();
  }

  void redo() {
    if (board.redoHistory.isEmpty) return;
    final edit = board.redoHistory.removeLast();
    board.undoHistory.add(edit);
    switch (edit) {
      case StrokeAdded(:final stroke):
        board.strokes.add(stroke);
      case BoardCleared():
        board.strokes.clear();
        board.recognizedNumbers.clear();
      case RecognitionApplied(:final strokes, :final number):
        board.strokes.removeWhere(strokes.contains);
        board.recognizedNumbers.add(number);
    }
    notifyListeners();
  }

  void clearBoard() {
    if (board.strokes.isEmpty && board.recognizedNumbers.isEmpty) return;
    board.undoHistory.add(
      BoardCleared(
        List<DrawingStroke>.of(board.strokes),
        List<RecognizedNumber>.of(board.recognizedNumbers),
      ),
    );
    board.redoHistory.clear();
    board.strokes.clear();
    board.recognizedNumbers.clear();
    notifyListeners();
  }

  void previousBoard() {
    boardIndex = (boardIndex - 1 + boards.length) % boards.length;
    notifyListeners();
  }

  void nextBoard() {
    boardIndex = (boardIndex + 1) % boards.length;
    notifyListeners();
  }

  @override
  void dispose() {
    digitRecognition.dispose();
    super.dispose();
  }
}
