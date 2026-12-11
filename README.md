# Whiteboard

An Android-only, session-only Flutter whiteboard.

## Setup

On launch, choose a brush, enable and reorder palette colors, and select a board
style. Blank, square grid, ruled, and dotted styles are available; spacing can
be adjusted for patterned boards. Start drawing to open the full-screen canvas.

Choose a writing mode on setup: Normal keeps the original drawing behavior,
Smooth strokes reduces small hand jitters, and Auto-correct numbers converts
clear handwritten numeric groups to clean text after a short pause. Number
recognition runs on-device using ML Kit's English digital-ink model. Setup
checks and displays whether the model is installed, and offers a Wi-Fi download
if it is missing; recognition then works offline. The model is general English
handwriting, so only confident number-only results are replaced and other
handwriting remains unchanged.

## Canvas gestures

- Draw with one finger.
- Long-press to cycle through enabled colors.
- Two-finger swipe left/right to undo/redo.
- Three-finger swipe left/right to change pages.
- Hold four fingers still for one second to clear the current page. One undo
  restores its content.

The page number appears at the bottom of the writable canvas. Boards and setup
choices are kept for the current app session only.

## Validate and build

```shell
flutter analyze
flutter test
flutter build apk --debug
```
