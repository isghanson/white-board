enum WritingMode { normal, digitRecognition, smooth }

extension WritingModeDetails on WritingMode {
  String get label => switch (this) {
    WritingMode.normal => 'Normal',
    WritingMode.digitRecognition => 'Auto-correct numbers',
    WritingMode.smooth => 'Smooth strokes',
  };

  String get description => switch (this) {
    WritingMode.normal => 'Keep your handwriting exactly as drawn.',
    WritingMode.digitRecognition =>
      'Convert handwritten numbers and arithmetic symbols to clean text.',
    WritingMode.smooth => 'Reduce hand shake while keeping your handwriting.',
  };
}
