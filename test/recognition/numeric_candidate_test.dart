import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart';
import 'package:whiteboard/recognition/numeric_candidate.dart';

void main() {
  test('accepts a clear numeric candidate and rejects an ambiguous one', () {
    expect(
      bestConfidentNumber(<RecognitionCandidate>[
        RecognitionCandidate(text: '7', score: -3),
      ]),
      '7',
    );

    expect(
      bestConfidentNumber(<RecognitionCandidate>[
        RecognitionCandidate(text: '12', score: -3),
        RecognitionCandidate(text: 'I2', score: 0),
      ]),
      '12',
    );

    expect(
      bestConfidentNumber(<RecognitionCandidate>[
        RecognitionCandidate(text: '12', score: -3),
        RecognitionCandidate(text: '13', score: -2.5),
      ]),
      isNull,
    );
  });

  test(
    'prefers a numeric alternative over a slightly higher-ranked letter',
    () {
      expect(
        bestConfidentNumber(<RecognitionCandidate>[
          RecognitionCandidate(text: 'I', score: -3),
          RecognitionCandidate(text: '1', score: -2.8),
        ]),
        '1',
      );
    },
  );

  test(
    'leaves handwriting unchanged when no candidate contains only digits',
    () {
      expect(
        bestConfidentNumber(<RecognitionCandidate>[
          RecognitionCandidate(text: 'I2', score: -3),
          RecognitionCandidate(text: 'Il', score: -2),
        ]),
        isNull,
      );
    },
  );

  test('bestRecognizedText accepts letters, numbers, and symbols', () {
    expect(
      bestRecognizedText(<RecognitionCandidate>[
        RecognitionCandidate(text: 'A', score: -2.1),
        RecognitionCandidate(text: '4', score: -2.0),
      ]),
      'A',
    );

    expect(
      bestRecognizedText(<RecognitionCandidate>[
        RecognitionCandidate(text: '+', score: 0.0),
        RecognitionCandidate(text: 't', score: 0.0),
      ]),
      '+',
    );

    expect(
      bestRecognizedText(<RecognitionCandidate>[
        RecognitionCandidate(text: '  ', score: 0.0),
      ]),
      isNull,
    );
  });

  test('bestMathText keeps numbers and arithmetic symbols and ignores others', () {
    expect(
      bestMathText(<RecognitionCandidate>[
        RecognitionCandidate(text: '+', score: -2.5),
        RecognitionCandidate(text: 't', score: -1.9),
      ]),
      '+',
    );

    expect(
      bestMathText(<RecognitionCandidate>[
        RecognitionCandidate(text: 'O', score: -2.0),
        RecognitionCandidate(text: '0', score: -1.8),
      ]),
      '0',
    );

    expect(
      bestMathText(<RecognitionCandidate>[
        RecognitionCandidate(text: 'A', score: -3.0),
        RecognitionCandidate(text: '4', score: -0.5),
      ]),
      isNull,
    );

    expect(
      bestMathText(<RecognitionCandidate>[
        RecognitionCandidate(text: '_', score: -2.5),
        RecognitionCandidate(text: 'hello', score: -2.0),
      ]),
      isNull,
    );

    expect(
      bestMathText(<RecognitionCandidate>[
        RecognitionCandidate(text: '×', score: 0.0),
        RecognitionCandidate(text: 'x', score: 0.0),
      ]),
      '×',
    );
  });
}
