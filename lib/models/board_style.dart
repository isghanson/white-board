enum BoardStyle { blank, squareGrid, ruled, dotted }

extension BoardStyleDetails on BoardStyle {
  String get label => switch (this) {
    BoardStyle.blank => 'Blank',
    BoardStyle.squareGrid => 'Square grid',
    BoardStyle.ruled => 'Ruled',
    BoardStyle.dotted => 'Dotted',
  };
}
