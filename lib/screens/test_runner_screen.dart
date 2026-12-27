import 'dart:async';

import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../core/probe_models.dart';
import '../state/probe_controller.dart';

class TestRunnerScreen extends StatefulWidget {
  const TestRunnerScreen({super.key, required this.controller, required this.test, this.guided = false});

  final ProbeController controller;
  final ProbeTestDef test;
  final bool guided;

  @override
  State<TestRunnerScreen> createState() => _TestRunnerScreenState();
}

class _TestRunnerScreenState extends State<TestRunnerScreen> {
  bool _torchOn = false;
  int _pixelStep = 0;
  bool _pixelFullscreen = false;
  bool _touchFullscreen = false;
  final Set<int> _touchedCells = {};
  final Set<int> _activePointers = {};
  int _maxPointers = 0;
  double? _micDb;
  Timer? _micTimer;
  double? _baselineSensor;
  bool _sawNear = false;

  static const _pixelColors = [
    (Colors.red, 'Red'),
    (Colors.green, 'Green'),
    (Colors.blue, 'Blue'),
    (Colors.white, 'White'),
    (Colors.black, 'Black'),
    (Color(0xFF808080), '50% Gray'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.test.id == 'buttons') {
      widget.controller.pressedKeys.clear();
      widget.controller.platform.interceptKeys(true);
    } else if (widget.test.id == 'microphone') {
      _startMicLoop();
    }
    widget.controller.addListener(_checkAutoPass);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_checkAutoPass);
    _micTimer?.cancel();
    if (_torchOn) widget.controller.platform.setTorch(false);
    if (widget.test.id == 'buttons') widget.controller.platform.interceptKeys(false);
    super.dispose();
  }

  Future<void> _startMicLoop() async {
    final granted = await widget.controller.platform.requestMicPermission();
    if (!granted && mounted) return;
    _micTimer = Timer.periodic(const Duration(milliseconds: 550), (_) async {
      final db = await widget.controller.platform.sampleMic();
      if (!mounted || db == null) return;
      setState(() => _micDb = db);
      if (db > -28) _finish(TestVerdict.passed);
    });
  }

  void _checkAutoPass() {
    final id = widget.test.id;
    final c = widget.controller;
    if (id == 'buttons') {
      if (c.pressedKeys.contains('volume_up') && c.pressedKeys.contains('volume_down')) {
        _finish(TestVerdict.passed);
      }
    } else if (id == 'accelerometer' || id == 'gyroscope') {
      final mag = c.magnitudeOf(id);
      _baselineSensor ??= mag;
      final threshold = id == 'accelerometer' ? 3.2 : 1.5;
      if ((mag - _baselineSensor!).abs() > threshold || (id == 'gyroscope' && mag > threshold)) {
        _finish(TestVerdict.passed);
      }
    } else if (id == 'proximity') {
      final v = c.liveSensors['proximity']?.firstOrNull;
      if (v != null) {
        if (v < 2.0) _sawNear = true;
        if (_sawNear && v >= 2.0) _finish(TestVerdict.passed);
      }
    }
  }

  Future<void> _finish(TestVerdict verdict) async {
    if (!mounted) return;
    widget.controller.removeListener(_checkAutoPass);
    _micTimer?.cancel();
    await widget.controller.setVerdict(widget.test.id, verdict);
    if (!mounted) return;
    Navigator.of(context).pop(widget.guided);
  }

  @override
  Widget build(BuildContext context) {
    if (_pixelFullscreen) {
      final (color, name) = _pixelColors[_pixelStep];
      final fg = color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
      return Scaffold(
        backgroundColor: color,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_pixelStep + 1 < _pixelColors.length) {
              setState(() => _pixelStep++);
            } else {
              setState(() => _pixelFullscreen = false);
            }
          },
          child: SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(UiSpace.lg),
                child: Text(
                  '$name (${_pixelStep + 1}/${_pixelColors.length}) · Tap anywhere for next',
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_touchFullscreen) {
      const cols = 6, rows = 11;
      const total = cols * rows;
      return Scaffold(
        body: LayoutBuilder(
          builder: (context, box) {
            final cellW = box.maxWidth / cols;
            final cellH = box.maxHeight / rows;
            void hit(Offset local) {
              final c = (local.dx ~/ cellW).clamp(0, cols - 1);
              final r = (local.dy ~/ cellH).clamp(0, rows - 1);
              final idx = r * cols + c;
              if (_touchedCells.add(idx)) {
                setState(() {});
                if (_touchedCells.length >= total) {
                  _touchFullscreen = false;
                  _finish(TestVerdict.passed);
                }
              }
            }

            return GestureDetector(
              onPanDown: (d) => hit(d.localPosition),
              onPanUpdate: (d) => hit(d.localPosition),
              child: Stack(
                children: [
                  Column(
                    children: [
                      for (var r = 0; r < rows; r++)
                        Expanded(
                          child: Row(
                            children: [
                              for (var c = 0; c < cols; c++)
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.all(1),
                                    color: _touchedCells.contains(r * cols + c)
                                        ? context.colors.success
                                        : context.colors.surface,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  Center(
                    child: UiButton(
                      'Exit (${_touchedCells.length}/$total)',
                      variant: UiButtonVariant.secondary,
                      size: UiSize.sm,
                      onPressed: () => setState(() => _touchFullscreen = false),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return UiScaffold(
      appBar: UiAppBar(title: widget.test.title),
      bottomBar: UiBottomBar(
        children: [
          Expanded(
            child: UiButton(
              'Fail',
              icon: Icons.close_rounded,
              variant: UiButtonVariant.danger,
              onPressed: () => _finish(TestVerdict.failed),
            ),
          ),
          const UiGap(UiSpace.sm),
          Expanded(
            child: UiButton(
              'Pass',
              icon: Icons.check_rounded,
              onPressed: () => _finish(TestVerdict.passed),
            ),
          ),
        ],
      ),
      scrollable: true,
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiCard(
              variant: UiCardVariant.filled,
              child: Column(
                children: [
                  UiIconBox(widget.test.icon, size: 56),
                  const UiGap(UiSpace.md),
                  Text(widget.test.title, style: context.text.headlineSmall, textAlign: TextAlign.center),
                  const UiGap(UiSpace.xs),
                  Text(widget.test.subtitle, style: context.text.bodyMedium, textAlign: TextAlign.center),
                ],
              ),
            ),
            const UiGap(UiSpace.lg),
            _interactiveBody(context),
          ],
        ),
      ),
    );
  }

  Widget _interactiveBody(BuildContext context) {
    final c = widget.controller;
    switch (widget.test.id) {
      case 'pixels':
        return UiButton(
          'Start Full-Screen Color Cycle',
          icon: Icons.fullscreen_rounded,
          onPressed: () => setState(() {
            _pixelStep = 0;
            _pixelFullscreen = true;
          }),
        );
      case 'touch_grid':
        return UiButton(
          'Open Full-Screen Touch Grid',
          icon: Icons.grid_on_rounded,
          onPressed: () => setState(() {
            _touchedCells.clear();
            _touchFullscreen = true;
          }),
        );
      case 'multitouch':
        return Listener(
          onPointerDown: (e) {
            setState(() {
              _activePointers.add(e.pointer);
              if (_activePointers.length > _maxPointers) _maxPointers = _activePointers.length;
            });
            if (_maxPointers >= 3) _finish(TestVerdict.passed);
          },
          onPointerUp: (e) => setState(() => _activePointers.remove(e.pointer)),
          onPointerCancel: (e) => setState(() => _activePointers.remove(e.pointer)),
          child: UiCard(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
            child: Column(
              children: [
                Text('${_activePointers.length}', style: context.text.displayLarge),
                Text('active fingers (peak: $_maxPointers · target: 3+)', style: context.text.bodySmall),
              ],
            ),
          ),
        );
      case 'speakers':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiButton('Play Left Speaker', icon: Icons.volume_down_rounded, onPressed: () => c.platform.playTone('left')),
            const UiGap(UiSpace.sm),
            UiButton('Play Right Speaker', icon: Icons.volume_down_rounded, onPressed: () => c.platform.playTone('right')),
            const UiGap(UiSpace.sm),
            UiButton('Play Both Stereo', icon: Icons.volume_up_rounded, variant: UiButtonVariant.soft, onPressed: () => c.platform.playTone('stereo')),
          ],
        );
      case 'earpiece':
        return UiButton(
          'Play Earpiece Tone (Hold phone to ear)',
          icon: Icons.hearing_rounded,
          onPressed: () => c.platform.playTone('earpiece'),
        );
      case 'microphone':
        final db = _micDb;
        final norm = db == null ? 0.0 : ((db + 75) / 65).clamp(0.0, 1.0);
        return UiCard(
          child: Column(
            children: [
              Text(db == null ? 'Listening…' : '${db.toStringAsFixed(1)} dBFS', style: context.text.headlineMedium),
              const UiGap(UiSpace.md),
              UiProgressBar(norm, label: 'Speak or clap near microphone (>-28 dBFS auto-passes)'),
              const UiGap(UiSpace.md),
              UiButton(
                'Grant / Retry Mic',
                variant: UiButtonVariant.soft,
                size: UiSize.sm,
                onPressed: _startMicLoop,
              ),
            ],
          ),
        );
      case 'vibration':
        return UiButton('Trigger Vibration Pulse', icon: Icons.vibration_rounded, onPressed: c.platform.vibrate);
      case 'flashlight':
        return UiButton(
          _torchOn ? 'Turn Torch Off' : 'Turn Torch On',
          icon: _torchOn ? Icons.flashlight_off_rounded : Icons.flashlight_on_rounded,
          onPressed: () async {
            final next = !_torchOn;
            final ok = await c.platform.setTorch(next);
            if (ok && mounted) setState(() => _torchOn = next);
          },
        );
      case 'buttons':
        return UiListGroup(
          header: 'Detected Key Presses',
          children: [
            UiListTile(
              'Volume Up',
              icon: Icons.volume_up_rounded,
              trailing: UiStatusPill(
                c.pressedKeys.contains('volume_up') ? 'Detected' : 'Press key',
                status: c.pressedKeys.contains('volume_up') ? UiStatus.success : UiStatus.neutral,
              ),
            ),
            UiListTile(
              'Volume Down',
              icon: Icons.volume_down_rounded,
              trailing: UiStatusPill(
                c.pressedKeys.contains('volume_down') ? 'Detected' : 'Press key',
                status: c.pressedKeys.contains('volume_down') ? UiStatus.success : UiStatus.neutral,
              ),
            ),
          ],
        );
      default:
        final vals = c.liveSensors[widget.test.id];
        return UiCard(
          child: Column(
            children: [
              if (vals == null || vals.isEmpty)
                const Padding(padding: EdgeInsets.all(UiSpace.lg), child: Text('Waiting for live sensor reading…'))
              else ...[
                for (var i = 0; i < vals.length; i++)
                  UiKeyValue(
                    vals.length == 1 ? 'Reading' : ['X axis', 'Y axis', 'Z axis'][i.clamp(0, 2)],
                    vals[i].toStringAsFixed(2),
                    mono: true,
                  ),
              ],
            ],
          ),
        );
    }
  }
}
