import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:whiteboard/drawing/canvas_painter.dart';
import 'package:whiteboard/drawing/gesture_router.dart';
import 'package:whiteboard/models/drawing_stroke.dart';
import 'package:whiteboard/models/recognized_number.dart';
import 'package:whiteboard/models/writing_mode.dart';
import 'package:whiteboard/recognition/numeric_ink_heuristic.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key, required this.controller});

  final WhiteboardController controller;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final GlobalKey _paletteKey = GlobalKey();
  final Map<int, Offset> _pointerStarts = <int, Offset>{};
  final Map<int, Offset> _pointerPositions = <int, Offset>{};
  int _gesturePointerCount = 0;
  DrawingStroke? _activeStroke;
  Timer? _longPressTimer;
  Timer? _clearBoardTimer;
  Timer? _recognitionTimer;
  Timer? _writingSoundPauseTimer;
  final List<DrawingStroke> _pendingRecognitionStrokes = <DrawingStroke>[];
  bool _longPressConsumed = false;
  bool _clearBoardConsumed = false;
  bool _writingSoundPlaying = false;
  bool _penMoving = false;
  late final AudioPlayer _writingAudioPlayer;
  late final Future<void> _writingAudioReady;

  @override
  void initState() {
    super.initState();
    _writingAudioPlayer = AudioPlayer();
    _writingAudioReady = _configureWritingAudio();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: <SystemUiOverlay>[SystemUiOverlay.bottom],
    );
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    _clearBoardTimer?.cancel();
    _recognitionTimer?.cancel();
    _writingSoundPauseTimer?.cancel();
    _stopWritingSound();
    unawaited(_writingAudioPlayer.dispose());
    widget.controller.removeListener(_controllerChanged);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _configureWritingAudio() async {
    await _writingAudioPlayer.setReleaseMode(ReleaseMode.loop);
    await _writingAudioPlayer.setSource(
      AssetSource('audio/pencil_on_paper.wav'),
    );
  }

  Future<void> _startWritingSound() async {
    if (!widget.controller.writingSoundEnabled ||
        !_penMoving ||
        _writingSoundPlaying) {
      return;
    }
    try {
      await _writingAudioReady;
      if (!widget.controller.writingSoundEnabled ||
          !_penMoving ||
          _writingSoundPlaying) {
        return;
      }
      await _writingAudioPlayer.setVolume(widget.controller.writingSoundVolume);
      _writingSoundPlaying = true;
      await _writingAudioPlayer.resume();
    } on Exception catch (error, stackTrace) {
      _writingSoundPlaying = false;
      debugPrint('Could not play the pencil writing sound: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _pauseWritingSound() async {
    if (!_writingSoundPlaying) return;
    _writingSoundPlaying = false;
    try {
      await _writingAudioPlayer.pause();
    } on Exception catch (error, stackTrace) {
      debugPrint('Could not pause the pencil writing sound: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _stopWritingSound() {
    _penMoving = false;
    _writingSoundPauseTimer?.cancel();
    unawaited(_pauseWritingSound());
  }

  void _notePenMovement() {
    if (!widget.controller.writingSoundEnabled) return;
    _penMoving = true;
    _writingSoundPauseTimer?.cancel();
    unawaited(_startWritingSound());
    _writingSoundPauseTimer = Timer(const Duration(milliseconds: 120), () {
      _penMoving = false;
      unawaited(_pauseWritingSound());
    });
  }

  void _beginStroke(PointerDownEvent event) {
    if (_gesturePointerCount != 1 || _activeStroke != null) return;
    if (_pendingRecognitionStrokes.isNotEmpty) {
      final pendingBounds = _boundsFor(_pendingRecognitionStrokes);
      if ((pendingBounds.center - event.localPosition).distance > 120) {
        _recognitionTimer?.cancel();
        unawaited(_recognizePendingNumber());
      } else {
        _recognitionTimer?.cancel();
      }
    }
    setState(() {
      _activeStroke = DrawingStroke(
        brush: widget.controller.brush,
        color: widget.controller.activeColor,
      )..addPoint(event.localPosition, event.timeStamp.inMilliseconds);
    });
  }

  void _cancelInProgressStroke() {
    _stopWritingSound();
    if (_activeStroke != null) {
      setState(() => _activeStroke = null);
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_isColorPalettePointer(event)) return;
    _pointerStarts[event.pointer] = event.localPosition;
    _pointerPositions[event.pointer] = event.localPosition;

    if (_pointerStarts.length == 1) {
      _gesturePointerCount = 1;
      _longPressConsumed = false;
      _clearBoardConsumed = false;
      _longPressTimer?.cancel();
      _longPressTimer = Timer(const Duration(milliseconds: 550), () {
        if (!mounted || _pointerStarts.length != 1 || _longPressConsumed) {
          return;
        }
        final start = _pointerStarts.values.first;
        final position = _pointerPositions.values.first;
        if ((position - start).distance <= 10) {
          _longPressConsumed = true;
          _cancelInProgressStroke();
          widget.controller.cycleColor();
        }
      });
      _beginStroke(event);
    } else {
      _gesturePointerCount = _pointerStarts.length;
      _longPressTimer?.cancel();
      _cancelInProgressStroke();
      if (_pointerStarts.length == 4) {
        _startClearBoardTimer();
      } else {
        _clearBoardTimer?.cancel();
      }
    }
  }

  bool _isColorPalettePointer(PointerDownEvent event) {
    final renderObject = _paletteKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return false;
    final localPosition = renderObject.globalToLocal(event.position);
    return (Offset.zero & renderObject.size).contains(localPosition);
  }

  void _startClearBoardTimer() {
    _clearBoardTimer?.cancel();
    _clearBoardTimer = Timer(const Duration(milliseconds: 1000), () {
      if (!mounted || _pointerStarts.length != 4 || _clearBoardConsumed) return;
      final starts = _pointerStarts.values.toList();
      final positions = _pointerPositions.values.toList();
      for (var index = 0; index < starts.length; index++) {
        if ((positions[index] - starts[index]).distance > 18) return;
      }
      _clearBoardConsumed = true;
      widget.controller.clearBoard();
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    final previousPosition = _pointerPositions[event.pointer];
    _pointerPositions[event.pointer] = event.localPosition;
    if (_pointerStarts.length == 4) {
      final start = _pointerStarts[event.pointer];
      if (start != null && (event.localPosition - start).distance > 18) {
        _clearBoardTimer?.cancel();
      }
    }
    if (_pointerStarts.length == 1) {
      final start = _pointerStarts[event.pointer];
      if (start != null && (event.localPosition - start).distance > 10) {
        _longPressTimer?.cancel();
      }
      if (!_longPressConsumed && _activeStroke != null) {
        setState(
          () => _activeStroke!.addPoint(
            event.localPosition,
            event.timeStamp.inMilliseconds,
          ),
        );
        if (previousPosition != null &&
            (event.localPosition - previousPosition).distance > 0.5) {
          _notePenMovement();
        }
      }
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _stopWritingSound();
    _pointerPositions[event.pointer] = event.localPosition;
    final countAtStart = _gesturePointerCount;

    if (countAtStart >= 2 &&
        countAtStart <= 3 &&
        _pointerStarts.length == countAtStart) {
      double averageDx = 0;
      double averageDy = 0;
      for (final entry in _pointerStarts.entries) {
        final end = _pointerPositions[entry.key] ?? entry.value;
        averageDx += end.dx - entry.value.dx;
        averageDy += end.dy - entry.value.dy;
      }
      averageDx /= countAtStart;
      averageDy /= countAtStart;
      final action = GestureRouter.recognize(
        pointerCount: countAtStart,
        horizontalDistance: averageDx,
        verticalDistance: averageDy.abs(),
      );
      _applyAction(action);
    } else if (countAtStart == 1 &&
        !_longPressConsumed &&
        _activeStroke != null) {
      final stroke = _activeStroke!;
      widget.controller.commitStroke(stroke);
      if (widget.controller.writingMode == WritingMode.digitRecognition) {
        _scheduleNumberRecognition(stroke);
      }
    }

    _pointerStarts.remove(event.pointer);
    _pointerPositions.remove(event.pointer);
    setState(() => _activeStroke = null);
    if (_pointerStarts.isEmpty) {
      _gesturePointerCount = 0;
      _longPressTimer?.cancel();
      _clearBoardTimer?.cancel();
      _longPressConsumed = false;
      _clearBoardConsumed = false;
    } else if (_pointerStarts.length < 4) {
      _clearBoardTimer?.cancel();
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _stopWritingSound();
    _pointerStarts.remove(event.pointer);
    _pointerPositions.remove(event.pointer);
    _cancelInProgressStroke();
    if (_pointerStarts.isEmpty) {
      _gesturePointerCount = 0;
      _longPressTimer?.cancel();
      _clearBoardTimer?.cancel();
      _longPressConsumed = false;
      _clearBoardConsumed = false;
    } else if (_pointerStarts.length < 4) {
      _clearBoardTimer?.cancel();
    }
  }

  void _scheduleNumberRecognition(DrawingStroke stroke) {
    _pendingRecognitionStrokes.add(stroke);
    _recognitionTimer?.cancel();
    _recognitionTimer = Timer(
      const Duration(milliseconds: 500),
      _recognizePendingNumber,
    );
  }

  Future<void> _recognizePendingNumber() async {
    final strokes = List<DrawingStroke>.of(_pendingRecognitionStrokes);
    _pendingRecognitionStrokes.clear();
    final boardIndex = widget.controller.boardIndex;
    if (strokes.isEmpty ||
        !strokes.every(widget.controller.board.strokes.contains) ||
        isLikelyUnderlineOrRule(strokes)) {
      return;
    }

    try {
      final size = MediaQuery.sizeOf(context);
      final recognizedText =
          recognizeSimpleVerticalOne(strokes) ??
          await widget.controller.recognizeNumber(strokes, size);
      if (!mounted || boardIndex != widget.controller.boardIndex) {
        return;
      }
      if (recognizedText == null) {
        return;
      }
      final bounds = _boundsFor(strokes);
      widget.controller.replaceStrokesWithNumber(
        strokes,
        RecognizedNumber(
          text: recognizedText,
          bounds: bounds,
          color: strokes.last.color,
        ),
      );
    } on StateError catch (error) {
      _showRecognitionError(error.message);
    } on PlatformException catch (error) {
      _showRecognitionError(error.message ?? 'Number recognition failed.');
    } on MissingPluginException catch (error) {
      _showRecognitionError('ML Kit is unavailable: ${error.message}');
    }
  }

  Rect _boundsFor(List<DrawingStroke> strokes) {
    final points = strokes.expand((stroke) => stroke.points);
    final left = points
        .map((point) => point.dx)
        .reduce((a, b) => a < b ? a : b);
    final top = points.map((point) => point.dy).reduce((a, b) => a < b ? a : b);
    final right = points
        .map((point) => point.dx)
        .reduce((a, b) => a > b ? a : b);
    final bottom = points
        .map((point) => point.dy)
        .reduce((a, b) => a > b ? a : b);
    final width = (right - left).clamp(24.0, double.infinity).toDouble();
    final height = (bottom - top).clamp(28.0, double.infinity).toDouble();
    return Rect.fromCenter(
      center: Offset((left + right) / 2, (top + bottom) / 2),
      width: width,
      height: height,
    );
  }

  void _showRecognitionError(String? message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message ?? 'Number recognition failed.')),
    );
  }

  void _applyAction(GestureAction action) {
    switch (action) {
      case GestureAction.undo:
        widget.controller.undo();
      case GestureAction.redo:
        widget.controller.redo();
      case GestureAction.previousBoard:
        widget.controller.previousBoard();
      case GestureAction.nextBoard:
        widget.controller.nextBoard();
      case GestureAction.cycleColor:
        widget.controller.cycleColor();
      case GestureAction.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.controller.board;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (_, _) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: CanvasPainter(
                strokes: board.strokes,
                activeStroke: _activeStroke,
                boardStyle: widget.controller.boardStyle,
                spacing: widget.controller.boardSpacing,
                recognizedNumbers: board.recognizedNumbers,
                recognizedFontSize: widget.controller.recognizedFontSize,
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                bottom: false,
                child: Column(
                  key: _paletteKey,
                  mainAxisSize: MainAxisSize.min,
                  children: widget.controller.palette
                      .where(widget.controller.isColorEnabled)
                      .take(4)
                      .map(
                        (color) => GestureDetector(
                          key: ValueKey('palette-color-${color.toARGB32()}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.controller.selectColor(color),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        color == widget.controller.activeColor
                                        ? Colors.white
                                        : Colors.white24,
                                    width:
                                        color == widget.controller.activeColor
                                        ? 2
                                        : 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '${widget.controller.boardIndex + 1}',
                      style: const TextStyle(
                        color: Color(0xFF757575),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
