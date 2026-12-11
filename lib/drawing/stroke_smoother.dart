import 'package:flutter/material.dart';

class StrokeSmoother {
  static List<Offset> smooth(List<Offset> points) {
    if (points.length < 3) return List<Offset>.of(points);

    var smoothed = List<Offset>.of(points);
    for (var iteration = 0; iteration < 2; iteration++) {
      final subdivided = <Offset>[smoothed.first];
      for (var index = 1; index < smoothed.length; index++) {
        final start = smoothed[index - 1];
        final end = smoothed[index];
        subdivided
          ..add(Offset.lerp(start, end, 0.25)!)
          ..add(Offset.lerp(start, end, 0.75)!);
      }
      subdivided.add(smoothed.last);
      smoothed = subdivided;
    }
    return smoothed;
  }
}
