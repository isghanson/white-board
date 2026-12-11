import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/recognized_number.dart';

sealed class BoardEdit {}

class StrokeAdded extends BoardEdit {
  StrokeAdded(this.stroke);

  final DrawingStroke stroke;
}

class BoardCleared extends BoardEdit {
  BoardCleared(this.strokes, this.recognizedNumbers);

  final List<DrawingStroke> strokes;
  final List<RecognizedNumber> recognizedNumbers;
}

class RecognitionApplied extends BoardEdit {
  RecognitionApplied(this.strokes, this.number);

  final List<DrawingStroke> strokes;
  final RecognizedNumber number;
}

class WhiteboardState {
  final List<DrawingStroke> strokes = <DrawingStroke>[];
  final List<RecognizedNumber> recognizedNumbers = <RecognizedNumber>[];
  final List<BoardEdit> undoHistory = <BoardEdit>[];
  final List<BoardEdit> redoHistory = <BoardEdit>[];
}
