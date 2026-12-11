import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:whiteboard/models/board_style.dart';
import 'package:whiteboard/models/brush_style.dart';
import 'package:whiteboard/models/writing_mode.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final WhiteboardController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _fontSizeController;

  @override
  void initState() {
    super.initState();
    _fontSizeController = TextEditingController(
      text: widget.controller.recognizedFontSize.round().toString(),
    );
    widget.controller.resetSessionConfig();
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void dispose() {
    _fontSizeController.dispose();
    widget.controller.removeListener(_controllerChanged);
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Whiteboard',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF5F5F5),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Brush',
              style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 14),
            ),
            const SizedBox(height: 8),
            SegmentedButton<BrushStyle>(
              segments: BrushStyle.values
                  .map(
                    (style) => ButtonSegment<BrushStyle>(
                      value: style,
                      label: Text(style.label),
                    ),
                  )
                  .toList(),
              selected: <BrushStyle>{controller.brush},
              onSelectionChanged: (selection) {
                setState(() => controller.brush = selection.first);
              },
            ),
            const SizedBox(height: 28),
            const Text(
              'Writing mode',
              style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 14),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<WritingMode>(
              initialValue: controller.writingMode,
              decoration: const InputDecoration(
                filled: true,
                border: OutlineInputBorder(),
              ),
              items: WritingMode.values
                  .map(
                    (mode) => DropdownMenuItem<WritingMode>(
                      value: mode,
                      child: Text(mode.label),
                    ),
                  )
                  .toList(),
              onChanged: (mode) {
                if (mode != null) {
                  setState(() => controller.writingMode = mode);
                  if (mode == WritingMode.digitRecognition) {
                    unawaited(_checkDigitModel());
                  }
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              controller.writingMode.description,
              style: const TextStyle(color: Color(0xFFB0BEC5)),
            ),
            if (controller.writingMode == WritingMode.digitRecognition) ...[
              const SizedBox(height: 12),
              Text(
                controller.digitModelChecking
                    ? 'Checking whether the offline model is installed...'
                    : controller.digitModelReady
                    ? 'Model downloaded. Number recognition is ready offline.'
                    : controller.digitModelError != null
                    ? 'Could not verify the model: ${controller.digitModelError}'
                    : 'Model not downloaded. Download it once to enable auto-correction.',
                style: TextStyle(
                  color: controller.digitModelError == null
                      ? const Color(0xFFB0BEC5)
                      : const Color(0xFFFFB74D),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed:
                    controller.digitModelDownloading ||
                        controller.digitModelChecking
                    ? null
                    : controller.digitModelReady ||
                          controller.digitModelError != null
                    ? _checkDigitModel
                    : _downloadDigitModel,
                icon:
                    controller.digitModelDownloading ||
                        controller.digitModelChecking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        controller.digitModelReady ||
                                controller.digitModelError != null
                            ? Icons.check_circle_outline
                            : Icons.download_outlined,
                      ),
                label: Text(
                  controller.digitModelDownloading
                      ? 'Downloading offline model...'
                      : controller.digitModelChecking
                      ? 'Checking model...'
                      : controller.digitModelReady
                      ? 'Check model status'
                      : controller.digitModelError != null
                      ? 'Retry model check'
                      : 'Download offline number model (Wi-Fi)',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _fontSizeController,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Auto-correct font size',
                  hintText: 'Any whole number, e.g. 200',
                  filled: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  final parsed = int.tryParse(value);
                  if (parsed != null && parsed > 0) {
                    setState(
                      () => controller.recognizedFontSize = parsed.toDouble(),
                    );
                  }
                },
              ),
            ],
            const SizedBox(height: 28),
            const Text(
              'Writing sound',
              style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 14),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Pencil on paper',
                style: TextStyle(color: Color(0xFFF5F5F5)),
              ),
              subtitle: const Text(
                'Play a soft pencil sound while drawing',
                style: TextStyle(color: Color(0xFFB0BEC5)),
              ),
              value: controller.writingSoundEnabled,
              onChanged: (enabled) {
                setState(() => controller.writingSoundEnabled = enabled);
              },
            ),
            Text(
              'Volume: ${(controller.writingSoundVolume * 100).round()}%',
              style: const TextStyle(color: Color(0xFFB0BEC5)),
            ),
            Slider(
              min: 0,
              max: 1,
              divisions: 20,
              value: controller.writingSoundVolume,
              onChanged: controller.writingSoundEnabled
                  ? (volume) {
                      setState(() => controller.writingSoundVolume = volume);
                    }
                  : null,
            ),
            const SizedBox(height: 20),
            const Text(
              'Board style',
              style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 14),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<BoardStyle>(
              initialValue: controller.boardStyle,
              decoration: const InputDecoration(
                filled: true,
                border: OutlineInputBorder(),
              ),
              items: BoardStyle.values
                  .map(
                    (style) => DropdownMenuItem<BoardStyle>(
                      value: style,
                      child: Text(style.label),
                    ),
                  )
                  .toList(),
              onChanged: (style) {
                if (style != null) {
                  setState(() => controller.boardStyle = style);
                }
              },
            ),
            if (controller.boardStyle != BoardStyle.blank) ...[
              const SizedBox(height: 16),
              Text(
                'Spacing: ${controller.boardSpacing.round()}',
                style: const TextStyle(color: Color(0xFFB0BEC5)),
              ),
              Slider(
                min: 24,
                max: 96,
                divisions: 12,
                value: controller.boardSpacing,
                label: controller.boardSpacing.round().toString(),
                onChanged: (spacing) {
                  setState(() => controller.boardSpacing = spacing);
                },
              ),
            ],
            const SizedBox(height: 28),
            const Text(
              'Palette order and colors',
              style: TextStyle(color: Color(0xFFB0BEC5), fontSize: 14),
            ),
            const SizedBox(height: 8),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.palette.length,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final activeColor = controller.activeColor;
                  final color = controller.palette.removeAt(oldIndex);
                  controller.palette.insert(newIndex, color);
                  controller.activeColorIndex = controller.palette.indexOf(
                    activeColor,
                  );
                });
              },
              itemBuilder: (context, index) {
                final color = controller.palette[index];
                return Container(
                  key: ValueKey(color.toARGB32()),
                  margin: const EdgeInsets.only(bottom: 8),
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF37474F)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
                          style: const TextStyle(color: Color(0xFFF5F5F5)),
                        ),
                      ),
                      Switch(
                        value: controller.isColorEnabled(color),
                        onChanged: (_) {
                          setState(() => controller.togglePaletteColor(color));
                        },
                      ),
                      const Icon(Icons.drag_handle, color: Color(0xFFB0BEC5)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF37474F)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gesture guide',
                    style: TextStyle(
                      color: Color(0xFFF5F5F5),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '1 finger: draw on the board\n'
                    'Long-press: switch to the next enabled color\n'
                    '2-finger swipe left/right: undo/redo\n'
                    '3-finger swipe left: next page; right: previous page\n'
                    'Hold 4 fingers still for 1 second: clear this page',
                    style: TextStyle(color: Color(0xFFB0BEC5), height: 1.7),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, '/board'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Start drawing'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadDigitModel() async {
    try {
      final downloaded = await widget.controller.downloadDigitModel();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            downloaded
                ? 'Number recognition is ready to use offline.'
                : 'The model download did not complete.',
          ),
        ),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Could not download the number model.',
          ),
        ),
      );
    } on MissingPluginException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ML Kit is unavailable: ${error.message}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Model download failed: $error')));
    }
  }

  Future<void> _checkDigitModel() async {
    try {
      final ready = await widget.controller.refreshDigitModelStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ready
                ? 'Offline number model is installed.'
                : 'Offline number model is not installed yet.',
          ),
        ),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message ?? 'Could not check the number model.'),
        ),
      );
    } on MissingPluginException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ML Kit is unavailable: ${error.message}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Model check failed: $error')));
    }
  }
}
