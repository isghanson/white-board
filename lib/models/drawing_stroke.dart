import 'package:flutter/material.dart';
import 'package:whiteboard/models/brush_style.dart';

class DrawingStroke {
  DrawingStroke({required this.brush, required this.color});

  final BrushStyle brush;
  final Color color;
  final List<Offset> points = <Offset>[];
  final List<int> timestamps = <int>[];

  void addPoint(Offset point, int timestamp) {
    points.add(point);
    timestamps.add(timestamp);
  }
}
