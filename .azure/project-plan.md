# Project Plan

**Status**: Approved
**Created**: 2026-11-26
**Mode**: NEW

---

## 1. Project Overview

**Goal**: Build Whiteboard, a minimal Android-only Flutter app for session-only freehand drawing. Users configure brush type and palette order on launch, then draw on a dark, immersive, control-free canvas using gestures for color cycling, undo/redo, and switching between in-memory boards. The project is designed so that every module is independently testable.

**App Type**: Android-only Flutter mobile app (client-only; no backend)

**API Login**: No

**Mode**: NEW

**Deployment Plan**: No deployment plan found

**Scope**: Freehand strokes, brush-type selection, palette ordering, long-press color cycling, two-finger horizontal swipe undo/redo, and three-finger horizontal swipe board switching. Excludes accounts, network services, persistence, export, shapes, text, image import, and visible drawing-screen controls.

**Lifecycle assumption**: Boards and settings remain in memory only and are lost when the process exits. Launch opens Settings; entering the board enables immersive mode and hides the Android status bar. Returning to Settings restores system UI.

---

## 2. Flutter Android App — Mobile Frontend

| Component | Technology |
|-----------|-----------|
| **Language** | Dart |
| **Runtime** | Flutter engine / Dart AOT |
| **Framework** | Flutter (Android only) |
| **Package Manager** | pub |
| **Test Runner** | flutter_test |
| **Mocking Library** | None required for the session-only app |
| **Test Command** | `flutter test` |
| **Orchestration** | Not required; no services to orchestrate |

---

## 3. Services Required

No Azure services, backend, datastore, or external runtime service is required. All app behavior is local to the Android process; there are no environment variables or emulators to configure.

---

## 4. Prerequisites

### Run

| Tool | Service(s) | Installed | Version |
|------|------------|-----------|---------|
| Flutter SDK | android-app | ✅ | 3.47.2 (detected at `C:\flutter\flutter`) |
| Dart SDK | android-app | ✅ | 3.13.2 |
| Java Development Kit | android-app | ✅ | JDK 26.0.2.1 |
| Android SDK platform/build tools | android-app | ✅ | Platforms 34, 35, 36; build-tools 35.0.0, 36.0.0 |
| Android Debug Bridge (`adb`) | android-app | ✅ | Found at `C:\Android\platform-tools\adb.exe`; version not queried |

### Debug

| Tool | Service(s) | Installed | Version |
|------|------------|-----------|---------|
| VS Code Flutter extension | android-app | ✅ | `dart-code.flutter` 3.146.0 |
| VS Code Dart extension | android-app | ✅ | `dart-code.dart-code` 3.146.0 |
| Android device or emulator | android-app | ❓ | Not confirmed; connect an Android device or configure an emulator for run/debug |

Double-check the unknown debug prerequisite before running or debugging on a device.

---

## 5. Android Interaction & Gesture Contract

- **Settings (initial screen):** choose a brush type from a small set of freehand brush styles and drag/reorder the configured color swatches. A single “Start drawing” action opens the board. No account or save controls.
- **Board:** plain dark full-screen drawing surface, with no app bar, menu, toolbar, status bar, or visible controls. One pointer draws with the active brush and color. The configured palette order determines the cycle order; the first configured color is active on entry.
- **Long press:** on the canvas, a recognized long press advances to the next configured color (wrapping at the end). Consume the gesture without committing an ink stroke.
- **Two-finger horizontal swipe:** left undoes one committed stroke; right redoes one undone stroke.
- **Three-finger horizontal swipe:** left selects the previous in-memory board; right selects the next. This uses exactly three pointers and is recognized only when horizontal displacement exceeds a threshold and dominates vertical movement. It is disjoint from one-pointer drawing and takes precedence over two-pointer undo/redo; cancel any in-progress stroke when a multi-pointer gesture begins.
- **Gesture arbitration:** use pointer count at gesture start, horizontal distance/velocity thresholds, and a single recognized action per contact sequence. Ignore extra fingers beyond the supported gesture counts. This prevents multi-finger gestures from painting accidental marks.
- Boards are a small in-memory set for the active session; no disk writes or export path.

---

## 6. Design System & UI

**Component Library**: Flutter Material 3
**Style Direction**: Quiet, minimal, and canvas-first. Settings use compact, clear controls on a dark neutral surface; the drawing screen is an uninterrupted near-black canvas with no visible chrome.
**Typography**: Roboto / Android system sans-serif

### Color Palette

| Token | Hex | Usage |
|-------|-----|-------|
| `primary` | `#80CBC4` | Settings selection and the “Start drawing” action |
| `accent` | `#FFB74D` | Active brush/palette selection highlight |
| `surface` | `#121212` | Settings screen background and supporting panels |
| `text` | `#F5F5F5` | Settings labels and values |
| `muted` | `#B0BEC5` | Secondary settings descriptions |
| `border` | `#37474F` | Settings control and swatch separators |

The board canvas is `#050505`. Example initial palette order: `#F5F5F5`, `#80CBC4`, `#FFB74D`, `#EF5350`, `#7E57C2`; palette swatches are reorderable in Settings.

### Pages

| Page | Route | Purpose | Layout |
|------|-------|---------|--------|
| Settings | `/` | Choose brush type, arrange palette colors, and enter the drawing surface. | `main, form, actions` |
| Board | `/board` | Draw on the immersive dark canvas; use supported gestures for color, history, and board navigation. | `main` |

### Sample Content

Settings — initial configuration:

| Setting | Initial value |
|---------|---------------|
| Brush type | Round pen |
| Palette order | White → Teal → Amber → Red → Violet |
| Active color on entry | White (first swatch) |
| Primary action | Start drawing |

Board — in-memory session state:

| Board | Canvas | Active brush | Active color |
|-------|--------|--------------|--------------|
| Board 1 | Empty dark canvas | Round pen | White |
| Board 2 | Empty dark canvas | Round pen | White |
| Board 3 | Empty dark canvas | Round pen | White |

---

## 7. Project Structure

```text
white-board/
├── .azure/
│   ├── requirements.json
│   └── project-plan.md
├── android/
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── models/
│   │   ├── brush_style.dart
│   │   ├── drawing_stroke.dart
│   │   └── whiteboard_state.dart
│   ├── screens/
│   │   ├── settings_screen.dart
│   │   └── board_screen.dart
│   ├── drawing/
│   │   ├── canvas_painter.dart
│   │   └── gesture_router.dart
│   └── state/
│       └── whiteboard_controller.dart
├── test/
│   ├── drawing/
│   ├── state/
│   └── screens/
└── pubspec.yaml
```

---

## 8. Route Definitions

This app has local Flutter screen routes only; it exposes no HTTP/API routes.

| # | Method | Path | Description | Request Body | Response Body | Status Codes |
|---|--------|------|-------------|-------------|--------------|-------------|
| 1 | Local navigation | `/` | Initial Settings screen; configure brush and palette order. | User selections | In-memory settings state | N/A |
| 2 | Local navigation | `/board` | Immersive drawing surface; multi-touch gestures update in-memory board state. | Pointer events | Updated in-memory canvas/history/board index | N/A |

---

## 9. Next Steps

1. Review this plan and approve it, or request changes.
2. After explicit approval, hand off to `azure-project-scaffold` to create the Flutter Android app and tests in this workspace.
3. Validate on an Android device/emulator, especially system-bar immersion and gesture arbitration across different screen sizes and touch hardware.
