import 'package:flutter/material.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart'
    as mlkit;
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/recognition/numeric_candidate.dart';

class DigitalInkService {
  static const String languageCode = 'en-US';

  final mlkit.DigitalInkRecognizerModelManager _modelManager =
      mlkit.DigitalInkRecognizerModelManager();
  mlkit.DigitalInkRecognizer? _recognizer;

  Future<bool> isModelDownloaded() =>
      _modelManager.isModelDownloaded(languageCode);

  Future<bool> downloadModel() =>
      _modelManager.downloadModel(languageCode, isWifiRequired: true);

  Future<String?> recognizeNumber(
    List<DrawingStroke> strokes,
    Size writingArea,
  ) async {
    final ink = mlkit.Ink();
    for (final drawingStroke in strokes) {
      final inkStroke = mlkit.Stroke();
      for (var index = 0; index < drawingStroke.points.length; index++) {
        final point = drawingStroke.points[index];
        final timestamp = index < drawingStroke.timestamps.length
            ? drawingStroke.timestamps[index]
            : index;
        inkStroke.points.add(
          mlkit.StrokePoint(x: point.dx, y: point.dy, t: timestamp),
        );
      }
      ink.strokes.add(inkStroke);
    }

    final recognizer = _recognizer ??= mlkit.DigitalInkRecognizer(
      languageCode: languageCode,
    );
    final candidates = await recognizer.recognize(
      ink,
      context: mlkit.DigitalInkRecognitionContext(
        writingArea: mlkit.WritingArea(
          width: writingArea.width,
          height: writingArea.height,
        ),
      ),
    );
    return bestMathText(candidates);
  }

  void dispose() {
    final recognizer = _recognizer;
    if (recognizer != null) {
      recognizer.close();
      _recognizer = null;
    }
  }
}
