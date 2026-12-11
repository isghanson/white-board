import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart';

final RegExp _numberPattern = RegExp(r'^-?\d+(?:[.,]\d+)?$');
final RegExp _mathPattern = RegExp(r'^[-+*/×÷=()%^√<>≤≥≠±.,\d\s]+$');
final RegExp _hasMathContent = RegExp(r'[\d+\-*/×÷=()%^√<>≤≥≠±]');

String? bestConfidentNumber(List<RecognitionCandidate> candidates) {
  final numericCandidates = candidates
      .where((candidate) => _numberPattern.hasMatch(candidate.text))
      .toList();
  if (numericCandidates.isEmpty) return null;

  final ranked = numericCandidates
    ..sort((first, second) => first.score.compareTo(second.score));
  final best = ranked.first;

  // ML Kit scores are lower for more likely candidates. A clear margin avoids
  // replacing handwriting when numeric readings are equally likely.
  if (ranked.length > 1 && ranked[1].score - best.score < 1.0) return null;
  return best.text;
}

String? bestRecognizedText(List<RecognitionCandidate> candidates) {
  final nonEmpty = candidates
      .map((candidate) => (text: candidate.text.trim(), score: candidate.score))
      .where((candidate) => candidate.text.isNotEmpty)
      .toList();
  if (nonEmpty.isEmpty) return null;

  final hasScores = nonEmpty.any((candidate) => candidate.score != 0.0);
  if (!hasScores) return nonEmpty.first.text;

  nonEmpty.sort((first, second) => first.score.compareTo(second.score));
  return nonEmpty.first.text;
}

String? bestMathText(List<RecognitionCandidate> candidates) {
  final nonEmpty = candidates
      .map((candidate) => (text: candidate.text.trim(), score: candidate.score))
      .where((candidate) => candidate.text.isNotEmpty)
      .toList();
  if (nonEmpty.isEmpty) return null;

  final mathCandidates = nonEmpty
      .where(
        (candidate) =>
            _mathPattern.hasMatch(candidate.text) &&
            _hasMathContent.hasMatch(candidate.text),
      )
      .toList();
  if (mathCandidates.isEmpty) return null;

  final hasScores = nonEmpty.any((candidate) => candidate.score != 0.0);
  if (!hasScores) return mathCandidates.first.text;

  nonEmpty.sort((first, second) => first.score.compareTo(second.score));
  mathCandidates.sort((first, second) => first.score.compareTo(second.score));
  final bestOverall = nonEmpty.first;
  final bestMath = mathCandidates.first;

  // Allow rescuing common lookalikes (e.g. O->0, I->1) when close in score,
  // while leaving clearly non-math handwriting (like letters/words) untouched.
  if (bestMath.score - bestOverall.score > 1.5) return null;
  return bestMath.text;
}
