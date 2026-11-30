import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../../../core/haptics/haptic_service.dart';
import '../takt_colors.dart';

/// A horizontal thumbwheel for a 0..1 value: a knurled metal drum, like the speed wheel on the side of a turntable.
/// No numbers on it: the owner reads the value where the instrument shows it (the label beside it, the deck's
/// status line). Drag it sideways (or tap either side for one step); it moves in [step] detents with a haptic click
/// on each, so it can be set by feel.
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
  /// Null keeps the neutral settings-panel look.
  final List<Color>? surface;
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
  final Color? borderColor;

  _ThumbWheelPainter({
    required this.position,
    required this.steps,
    required this.pixelsPerStep,
    required this.isDark,
    this.surface,
    this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final body = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    final material = surface;
    final base = material == null
        ? (isDark ? const Color(0xFF2A2D32) : const Color(0xFFD9D5CB))
        : Color.lerp(material.first, material.last, 0.5)!;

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

    // A knurled cylinder seen side-on: ridges sit at fixed angles on the drum and are projected with sin(), so they
    // crowd together towards both ends as the surface turns away. One detent turns the drum by [pixelsPerStep] at
    // its centre, so the ridges move exactly with the thumb.
    final radius = size.width / 2;
    final cx = size.width / 2;
    final angle = position * pixelsPerStep / radius;
    final ridgeStep = 4.5 / radius; // a ridge every 4.5 px at the centre, whatever the wheel's size
    final groove = Paint()..strokeWidth = 1.2;
    final shine = Paint()..strokeWidth = 0.8;
    final firstRidge = ((angle - math.pi / 2) / ridgeStep).floor();
    final lastRidge = ((angle + math.pi / 2) / ridgeStep).ceil();
    for (var i = firstRidge; i <= lastRidge; i++) {
      final theta = i * ridgeStep - angle;
      if (theta.abs() >= math.pi / 2) continue;
      final x = cx + radius * math.sin(theta);
      final facing = math.cos(theta); // 1 facing the eye, 0 at the edges
      groove.color = Colors.black.withValues(alpha: 0.16 + 0.22 * facing);
      shine.color = Colors.white.withValues(alpha: (isDark ? 0.16 : 0.35) * facing);
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), groove);
      canvas.drawLine(Offset(x + 1.1, 2), Offset(x + 1.1, size.height - 2), shine);
    }

    // Light from the front: bright down the middle, dark where the drum turns away, and a soft shadow at the rims.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: isDark ? 0.06 : 0.18),
            Colors.black.withValues(alpha: 0.12),
            Colors.black.withValues(alpha: 0.55),
          ],
          stops: const [0, 0.22, 0.5, 0.78, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
          ],
          stops: const [0, 0.18, 0.82, 1],
        ).createShader(rect),
    );
    canvas.restore();

    // The slot it sits in.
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
      old.borderColor != borderColor;
}
