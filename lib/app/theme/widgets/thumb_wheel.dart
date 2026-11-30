import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../../../core/haptics/haptic_service.dart';
import '../takt_colors.dart';

/// A horizontal thumbwheel for a 0..1 value: a ridged scale that slides under a fixed amber pointer, like the speed
/// wheel on the side of a turntable. Drag it sideways (or tap either side for one step); it moves in [step] detents
/// with a haptic click on each, so it can be set by feel.
///
/// [Axis.vertical] stands it on its side, as on the vinyl deck: push up for more, tap the upper half for one step up;
/// [height] is then its width.
class ThumbWheel extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final bool isDark;
  final double step;

  /// Drag distance per detent.
  final double pixelsPerStep;
  final double height;
  final Axis axis;

  /// The wheel's own material, e.g. the tonearm's plate gradient on the vinyl deck so it matches every edition.
  /// Null keeps the neutral settings-panel look. Numbers and ridges take a dark or light ink to suit it.
  final List<Color>? surface;

  /// The pointer; defaults to the filament amber.
  final Color? pointerColor;
  final Color? borderColor;

  const ThumbWheel({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.isDark = true,
    this.step = 0.05,
    this.pixelsPerStep = 22,
    this.height = 44,
    this.axis = Axis.horizontal,
    this.surface,
    this.pointerColor,
    this.borderColor,
  });

  @override
  State<ThumbWheel> createState() => _ThumbWheelState();
}

class _ThumbWheelState extends State<ThumbWheel> {
  /// The scale position while dragging, in steps, unsnapped so the wheel follows the thumb.
  double? _dragSteps;

  int get _steps => (1 / widget.step).round();
  int _snap(double steps) => steps.round().clamp(0, _steps);
  double _valueOf(int steps) => steps / _steps;
  int get _currentSteps => _snap(widget.value / widget.step);

  void _emit(int steps, {bool end = false}) {
    final value = _valueOf(steps);
    if (steps != _currentSteps) {
      HapticService.selectionClick();
      widget.onChanged(value);
    }
    if (end) widget.onChangeEnd?.call(value);
  }

  void _nudge(int delta) {
    final next = (_currentSteps + delta).clamp(0, _steps);
    if (next == _currentSteps) return;
    _emit(next, end: true);
  }

  @override
  Widget build(BuildContext context) {
    final percent = (widget.value * 100).round();
    final position = _dragSteps ?? widget.value / widget.step;
    // Drawn and handled horizontally; upright it is the same wheel turned a quarter clockwise, so the scale's start
    // sits at the top and pushing up brings higher numbers under the pointer.
    Widget wheel = LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The wheel moves from the first touch, not after the drag slop, so it stays under the thumb.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (_) => setState(() => _dragSteps = widget.value / widget.step),
        onHorizontalDragUpdate: (d) {
          // Dragging left pulls higher numbers under the pointer, as on a real wheel.
          final next = ((_dragSteps ?? 0) - d.delta.dx / widget.pixelsPerStep).clamp(0.0, _steps.toDouble());
          setState(() => _dragSteps = next);
          _emit(_snap(next));
        },
        onHorizontalDragEnd: (_) {
          final steps = _snap(_dragSteps ?? widget.value / widget.step);
          setState(() => _dragSteps = null);
          _emit(steps, end: true);
        },
        onHorizontalDragCancel: () => setState(() => _dragSteps = null),
        onTapUp: (d) {
          final startHalf = d.localPosition.dx < constraints.maxWidth / 2;
          // Horizontal: the right half is "more". Upright: the start half is the top of the screen, also "more".
          final more = widget.axis == Axis.vertical ? startHalf : !startHalf;
          _nudge(more ? 1 : -1);
        },
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: _ThumbWheelPainter(
              position: position,
              steps: _steps,
              pixelsPerStep: widget.pixelsPerStep,
              isDark: widget.isDark,
              surface: widget.surface,
              pointerColor: widget.pointerColor,
              borderColor: widget.borderColor,
            ),
          ),
        ),
      ),
    );
    if (widget.axis == Axis.vertical) wheel = RotatedBox(quarterTurns: 1, child: wheel);

    return Semantics(
      slider: true,
      value: '$percent%',
      increasedValue: '${(_valueOf((_currentSteps + 1).clamp(0, _steps)) * 100).round()}%',
      decreasedValue: '${(_valueOf((_currentSteps - 1).clamp(0, _steps)) * 100).round()}%',
      onIncrease: () => _nudge(1),
      onDecrease: () => _nudge(-1),
      textDirection: TextDirection.ltr,
      child: ExcludeSemantics(child: wheel),
    );
  }
}

class _ThumbWheelPainter extends CustomPainter {
  final double position;
  final int steps;
  final double pixelsPerStep;
  final bool isDark;
  final List<Color>? surface;
  final Color? pointerColor;
  final Color? borderColor;

  _ThumbWheelPainter({
    required this.position,
    required this.steps,
    required this.pixelsPerStep,
    required this.isDark,
    this.surface,
    this.pointerColor,
    this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final body = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    final material = surface;
    final base = material == null
        ? (isDark ? const Color(0xFF15171A) : const Color(0xFFE4E0D6))
        : Color.lerp(material.first, material.last, 0.5)!;
    // Ink that reads on the surface: light on dark metals and woods, dark on chrome, cream and paper.
    final darkSurface = material == null ? isDark : base.computeLuminance() < 0.4;
    final ridge = darkSurface ? const Color(0xFF8A877F) : const Color(0xFF6E6A61);
    final label = darkSurface ? TaktColors.warmBone : const Color(0xFF2A2C30);

    canvas.save();
    canvas.clipRRect(body);
    if (material == null) {
      canvas.drawRect(rect, Paint()..color = base);
    } else {
      // Brushed across the wheel's thickness, like the tonearm.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: material,
          ).createShader(rect),
      );
    }

    final cx = size.width / 2;
    final minorPx = pixelsPerStep / 5; // ticks every 1%
    final firstTick = ((position * 5) - cx / minorPx).floor() - 1;
    final lastTick = ((position * 5) + cx / minorPx).ceil() + 1;
    final tickPaint = Paint()
      ..color = ridge
      ..strokeWidth = 1;
    for (var t = firstTick; t <= lastTick; t++) {
      if (t < 0 || t > steps * 5) continue;
      final x = cx + (t / 5 - position) * pixelsPerStep;
      final isLabel = t % 10 == 0;
      final isStep = t % 5 == 0;
      // Ridge lengths scale with the wheel's thickness, so a slim upright wheel keeps room for its numbers.
      final len = size.height * (isLabel ? 0.2 : (isStep ? 0.136 : 0.08));
      tickPaint.strokeWidth = isLabel ? 1.4 : 1;
      canvas.drawLine(Offset(x, 0), Offset(x, len), tickPaint);
      canvas.drawLine(Offset(x, size.height), Offset(x, size.height - len), tickPaint);
      if (isLabel) {
        final tp = TextPainter(
          text: TextSpan(
            text: '$t',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: (size.height * 0.36).clamp(7.0, 9.5),
              fontWeight: FontWeight.w700,
              color: label,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, size.height / 2 - tp.height / 2));
      }
    }

    // The cylinder: the scale darkens as it turns away towards both ends.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [base, base.withValues(alpha: 0), base.withValues(alpha: 0), base],
          stops: const [0, 0.3, 0.7, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
          ],
          stops: const [0, 0.25, 0.75, 1],
        ).createShader(rect),
    );
    canvas.restore();

    // Fixed pointer: a notch at the top and a hairline through the window.
    final amber = pointerColor ?? TaktColors.filamentAmber;
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, size.height),
      Paint()
        ..color = amber.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );
    final notch = Path()
      ..moveTo(cx - 5, 0)
      ..lineTo(cx + 5, 0)
      ..lineTo(cx, 6)
      ..close();
    canvas.drawPath(notch, Paint()..color = amber);
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = borderColor ?? (isDark ? TaktColors.slateBorder : TaktColors.paperBorder),
    );
  }

  @override
  bool shouldRepaint(_ThumbWheelPainter old) =>
      old.position != position ||
      old.isDark != isDark ||
      old.pixelsPerStep != pixelsPerStep ||
      old.steps != steps ||
      !listEquals(old.surface, surface) ||
      old.pointerColor != pointerColor ||
      old.borderColor != borderColor;
}
