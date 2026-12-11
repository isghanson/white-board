import 'package:flutter/material.dart';

enum BrushStyle { roundPen, softPen, broadMarker }

extension BrushStyleDetails on BrushStyle {
  String get label => switch (this) {
    BrushStyle.roundPen => 'Round pen',
    BrushStyle.softPen => 'Soft pen',
    BrushStyle.broadMarker => 'Broad marker',
  };

  double get width => switch (this) {
    BrushStyle.roundPen => 4,
    BrushStyle.softPen => 8,
    BrushStyle.broadMarker => 14,
  };

  StrokeCap get cap => switch (this) {
    BrushStyle.roundPen => StrokeCap.round,
    BrushStyle.softPen => StrokeCap.round,
    BrushStyle.broadMarker => StrokeCap.butt,
  };
}
