import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/drawing/stroke_smoother.dart';

void main() {
  test('smoothing rounds a sharp corner and preserves the endpoints', () {
    const points = <Offset>[Offset(0, 0), Offset(0, 10), Offset(10, 10)];

    final smoothed = StrokeSmoother.smooth(points);

    expect(smoothed.length, greaterThan(points.length));
    expect(smoothed.first, points.first);
    expect(smoothed.last, points.last);
    expect(smoothed, isNot(contains(const Offset(0, 10))));
  });
}
