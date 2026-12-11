enum GestureAction { none, undo, redo, previousBoard, nextBoard, cycleColor }

class GestureRouter {
  static GestureAction recognize({
    required int pointerCount,
    required double horizontalDistance,
    required double verticalDistance,
  }) {
    final magnitude = horizontalDistance.abs();
    if (magnitude < 80) return GestureAction.none;
    if (verticalDistance * 1.5 > magnitude) {
      return GestureAction.none;
    }

    final direction = horizontalDistance >= 0 ? 1 : -1;
    if (pointerCount == 2) {
      return direction > 0 ? GestureAction.redo : GestureAction.undo;
    }
    if (pointerCount == 3) {
      return direction > 0
          ? GestureAction.previousBoard
          : GestureAction.nextBoard;
    }
    return GestureAction.none;
  }
}
