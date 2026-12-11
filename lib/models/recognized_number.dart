import 'package:flutter/material.dart';

class RecognizedNumber {
  const RecognizedNumber({
    required this.text,
    required this.bounds,
    required this.color,
  });

  final String text;
  final Rect bounds;
  final Color color;
}
