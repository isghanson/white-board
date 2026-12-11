import 'dart:math' as math;

import 'package:whiteboard/models/drawing_stroke.dart';

String? recognizeSimpleVerticalOne(List<DrawingStroke> strokes) {
  if (strokes.length != 1 || strokes.single.points.length < 2) return null;

  final points = strokes.single.points;
  final minX = points.map((point) => point.dx).reduce(math.min);
  final maxX = points.map((point) => point.dx).reduce(math.max);
  final minY = points.map((point) => point.dy).reduce(math.min);
  final maxY = points.map((point) => point.dy).reduce(math.max);
  final height = maxY - minY;
  final width = maxX - minX;
  if (height < 32 || width > math.max(6, height * 0.18)) return null;

  var pathLength = 0.0;
  for (var index = 1; index < points.length; index++) {
    pathLength += (points[index] - points[index - 1]).distance;
  }
  if (pathLength / height > 1.2) return null;

  return '1';
}

bool isLikelyUnderlineOrRule(List<DrawingStroke> strokes) {
  if (strokes.length != 1 || strokes.single.points.length < 2) return false;

  final points = strokes.single.points;
  final minX = points.map((point) => point.dx).reduce(math.min);
  final maxX = points.map((point) => point.dx).reduce(math.max);
  final minY = points.map((point) => point.dy).reduce(math.min);
  final maxY = points.map((point) => point.dy).reduce(math.max);
  final width = maxX - minX;
  final height = maxY - minY;
  return width >= 80 && height <= math.max(14.0, width * 0.2);
}
