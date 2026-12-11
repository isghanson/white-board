import 'package:flutter_test/flutter_test.dart';
import 'package:whiteboard/drawing/gesture_router.dart';

void main() {
  test('two-finger horizontal swipes undo and redo', () {
    expect(
      GestureRouter.recognize(
        pointerCount: 2,
        horizontalDistance: -120,
        verticalDistance: 10,
      ),
      GestureAction.undo,
    );
    expect(
      GestureRouter.recognize(
        pointerCount: 2,
        horizontalDistance: 120,
        verticalDistance: 10,
      ),
      GestureAction.redo,
    );
  });

  test('three-finger gestures select boards and reject vertical gestures', () {
    expect(
      GestureRouter.recognize(
        pointerCount: 3,
        horizontalDistance: -100,
        verticalDistance: 10,
      ),
      GestureAction.nextBoard,
    );
    expect(
      GestureRouter.recognize(
        pointerCount: 3,
        horizontalDistance: 100,
        verticalDistance: 10,
      ),
      GestureAction.previousBoard,
    );
    expect(
      GestureRouter.recognize(
        pointerCount: 3,
        horizontalDistance: 100,
        verticalDistance: 90,
      ),
      GestureAction.none,
    );
  });
}
