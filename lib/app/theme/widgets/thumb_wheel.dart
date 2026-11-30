import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../../../core/haptics/haptic_service.dart';
import '../takt_colors.dart';

/// A horizontal thumbwheel for a 0..1 value: a knurled metal drum set in a slot in the panel, like the speed wheel
/// on the side of a turntable.
/// Plain knurling by default; [printedScale] adds a rolling 0-100 scale and a fixed index (the settings wheel).
/// Drag it sideways (or tap either side for one step); it moves in [step] detents with a haptic click on each, so it
/// can be set by feel, and rolls into its detent when let go.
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

  /// Called on every detent the wheel clicks into, with the haptic: the caller plays the click
  /// (ZYKL plays SoundEffect.wheelDetent, a camera shutter-speed dial).
  final VoidCallback? onDetent;

  /// Prints a 0-100 scale on the drum (ticks every step, numbers every 25) that rolls past a fixed amber index, like
  /// a tuning drum. For the wide settings wheel; the narrow upright vinyl wheel shows its reading above it instead.
  final bool printedScale;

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
    this.printedScale = false,
    this.onDetent,
  });

  @override
  State<ThumbWheel> createState() => _ThumbWheelState();
}

class _ThumbWheelState extends State<ThumbWheel> with SingleTickerProviderStateMixin {
  /// The scale position while dragging, in steps, unsnapped so the wheel follows the thumb.
  double? _dragSteps;

  /// Where the drum is drawn when no finger holds it. It rolls (rather than jumps) into its detent after a drag, a tap
  /// or a change from outside: a whole detent at once read as a flicker of the knurling.
  late final AnimationController _rest =
      AnimationController.unbounded(vsync: this, value: widget.value / widget.step);

  void _rollTo(double steps) =>
      _rest.animateTo(steps, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(ThumbWheel old) {
    super.didUpdateWidget(old);
    final target = _currentSteps.toDouble();
    if (_dragSteps == null && (target - _rest.value).abs() > 1e-6) _rollTo(target);
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  int get _steps => (1 / widget.step).round();
  int _snap(double steps) => steps.round().clamp(0, _steps);
  double _valueOf(int steps) => steps / _steps;
  int get _currentSteps => _snap(widget.value / widget.step);

  void _emit(int steps, {bool end = false}) {
    final value = _valueOf(steps);
    if (steps != _currentSteps) {
      HapticService.selectionClick();
      widget.onDetent?.call();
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
    // Drawn and handled horizontally; upright it is the same wheel turned a quarter clockwise, so the scale's start
    // sits at the top and pushing up brings higher numbers under the pointer.
    Widget wheel = LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The wheel moves from the first touch, not after the drag slop, so it stays under the thumb.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (_) {
          _rest.stop();
          // Picked up wherever the drum is, even mid-roll, so it never jumps under the thumb.
          setState(() => _dragSteps = _rest.value);
        },
        onHorizontalDragUpdate: (d) {
          // Dragging left pulls higher numbers under the pointer, as on a real wheel.
          final next = ((_dragSteps ?? 0) - d.delta.dx / widget.pixelsPerStep).clamp(0.0, _steps.toDouble());
          setState(() => _dragSteps = next);
          _emit(_snap(next));
        },
        onHorizontalDragEnd: (_) {
          final at = _dragSteps ?? _rest.value;
          final steps = _snap(at);
          _rest.value = at;
          setState(() => _dragSteps = null);
          _rollTo(steps.toDouble());
          _emit(steps, end: true);
        },
        onHorizontalDragCancel: () {
          final at = _dragSteps ?? _rest.value;
          _rest.value = at;
          setState(() => _dragSteps = null);
          _rollTo(_currentSteps.toDouble());
        },
        onTapUp: (d) {
          final startHalf = d.localPosition.dx < constraints.maxWidth / 2;
          // Horizontal: the right half is "more". Upright: the start half is the top of the screen, also "more".
          final more = widget.axis == Axis.vertical ? startHalf : !startHalf;
          _nudge(more ? 1 : -1);
        },
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _rest,
            builder: (context, _) => CustomPaint(
              painter: _ThumbWheelPainter(
                position: _dragSteps ?? _rest.value,
                steps: _steps,
                pixelsPerStep: widget.pixelsPerStep,
                isDark: widget.isDark,
                surface: widget.surface,
                borderColor: widget.borderColor,
                printedScale: widget.printedScale,
              ),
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
  final bool printedScale;

  _ThumbWheelPainter({
    required this.position,
    required this.steps,
    required this.pixelsPerStep,
    required this.isDark,
    this.surface,
    this.borderColor,
    this.printedScale = false,
  });

  static final Map<String, TextPainter> _numbers = {};

  TextPainter _number(int value, Color color) {
    final key = '$value-${color.toARGB32()}';
    return _numbers[key] ??= TextPainter(
      text: TextSpan(
        text: '$value',
        style: TextStyle(fontFamily: 'monospace', fontSize: 8.5, fontWeight: FontWeight.w700, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final slot = RRect.fromRectAndRadius(rect, const Radius.circular(5));
    final material = surface;
    final base = material == null
        ? (isDark ? const Color(0xFF4E525A) : const Color(0xFFD9D5CB))
        : Color.lerp(material.first, material.last, 0.5)!;

    // The slot milled into the panel: a dark well, shadowed under its top lip.
    canvas.drawRRect(slot, Paint()..color = Color.lerp(base, Colors.black, isDark ? 0.6 : 0.45)!);
    canvas.save();
    canvas.clipRRect(slot);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.55), Colors.black.withValues(alpha: 0.0)],
          stops: const [0, 0.4],
        ).createShader(rect),
    );

    // The drum sits in the slot with a little air around it, its shadow falling on the floor below.
    const gap = 3.0;
    final drum = rect.deflate(gap);
    final drumBody = RRect.fromRectAndRadius(drum, const Radius.circular(2.5));
    canvas.drawRRect(
      drumBody.shift(const Offset(0, 1.6)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.7 : 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );

    canvas.save();
    canvas.clipRRect(drumBody);
    if (material == null) {
      canvas.drawRect(drum, Paint()..color = base);
    } else {
      // Brushed across the wheel's thickness, like the tonearm.
      canvas.drawRect(
        drum,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: material,
          ).createShader(drum),
      );
    }

    // Knurled ridges seen side-on: they sit at fixed angles on the drum and are projected with sin(), so they crowd
    // together and flatten towards both ends as the surface turns away. Each is raised: lit on the side facing the
    // light (top left), shadowed on the other. One detent turns the drum by [pixelsPerStep] at its centre, so the
    // ridges move exactly with the thumb.
    final radius = drum.width / 2;
    final cx = drum.center.dx;
    final angle = position * pixelsPerStep / radius;
    final ridgeStep = 4.5 / radius; // a ridge every 4.5 px at the centre, whatever the wheel's size
    final shadow = Paint();
    final knurl = printedScale ? 0.55 : 1.0; // softer ridges under a printed scale, so it reads
    final lit = Paint();
    final top = drum.top + 1;
    final bottom = drum.bottom - 1;
    final firstRidge = ((angle - math.pi / 2) / ridgeStep).floor();
    final lastRidge = ((angle + math.pi / 2) / ridgeStep).ceil();
    for (var i = firstRidge; i <= lastRidge; i++) {
      final theta = i * ridgeStep - angle;
      if (theta.abs() >= math.pi / 2) continue;
      final x = cx + radius * math.sin(theta);
      final facing = math.cos(theta); // 1 facing the eye, 0 at the edges
      final w = 0.5 + 1.3 * facing;
      shadow
        ..strokeWidth = w
        ..color = Colors.black.withValues(alpha: (0.22 + 0.3 * facing) * knurl);
      lit
        ..strokeWidth = 0.4 + 0.6 * facing
        ..color = Colors.white.withValues(alpha: (isDark ? 0.18 : 0.4) * facing * knurl);
      canvas.drawLine(Offset(x + w * 0.6, top), Offset(x + w * 0.6, bottom), shadow);
      canvas.drawLine(Offset(x - 0.3, top), Offset(x - 0.3, bottom), lit);
    }

    // The printed scale rides on the drum like the ridges: ticks every step, numbers every 25, squeezed and fading
    // as they turn away towards the ends.
    if (printedScale) {
      final ink = isDark ? const Color(0xFFE8E5DE) : const Color(0xFF1B1E23);
      for (var i = 0; i <= steps; i++) {
        final theta = i * pixelsPerStep / radius - angle;
        if (theta.abs() >= math.pi / 2 * 0.95) continue;
        final x = cx + radius * math.sin(theta);
        final facing = math.cos(theta);
        final major = i % 5 == 0;
        canvas.drawLine(
          Offset(x, drum.top + 1.5),
          Offset(x, drum.top + (major ? 7.0 : 4.2)),
          Paint()
            ..strokeWidth = (major ? 1.3 : 0.9) * (0.4 + 0.6 * facing)
            ..color = ink.withValues(alpha: (major ? 0.9 : 0.55) * math.pow(facing, 0.8).toDouble()),
        );
        if (!major) continue;
        final tp = _number((i * 100 / steps).round(), ink);
        canvas.saveLayer(
          Rect.fromCenter(center: Offset(x, drum.top + 15), width: tp.width + 4, height: tp.height + 4),
          Paint()..color = Colors.black.withValues(alpha: math.pow(facing, 1.2).toDouble() * 0.9),
        );
        canvas.translate(x, drum.top + 15);
        canvas.scale(facing, 1);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }

    // Light from the front left: a hot streak just left of centre, falling off where the drum turns away.
    canvas.drawRect(
      drum,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.6),
            Colors.black.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: isDark ? 0.22 : 0.38),
            Colors.white.withValues(alpha: isDark ? 0.04 : 0.1),
            Colors.black.withValues(alpha: 0.2),
            Colors.black.withValues(alpha: 0.7),
          ],
          stops: const [0, 0.2, 0.4, 0.5, 0.78, 1],
        ).createShader(drum),
    );
    // The drum's flat ends, top and bottom: a bright rim where the top catches the light, a dark one below.
    canvas.drawRect(
      drum,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.14 : 0.3),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: isDark ? 0.45 : 0.25),
          ],
          stops: const [0, 0.12, 0.8, 1],
        ).createShader(drum),
    );
    canvas.restore(); // drum
    canvas.restore(); // slot

    // The slot's edge: the panel's lip catching the light along the bottom, then the outline.
    canvas.drawLine(
      Offset(5, size.height - 0.4),
      Offset(size.width - 5, size.height - 0.4),
      Paint()
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: isDark ? 0.08 : 0.5),
    );
    canvas.drawRRect(
      slot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = borderColor ?? (isDark ? TaktColors.slateBorder : TaktColors.paperBorder),
    );

    // The fixed index the scale rolls past: an amber wedge on the slot's top lip.
    if (printedScale) {
      final px = size.width / 2;
      final wedge = Path()
        ..moveTo(px - 4.5, 0)
        ..lineTo(px + 4.5, 0)
        ..lineTo(px, 6)
        ..close();
      canvas.drawPath(
        wedge.shift(const Offset(0, 0.8)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
      );
      canvas.drawPath(wedge, Paint()..color = TaktColors.filamentAmber);
    }
  }

  @override
  bool shouldRepaint(_ThumbWheelPainter old) =>
      old.position != position ||
      old.isDark != isDark ||
      old.pixelsPerStep != pixelsPerStep ||
      old.steps != steps ||
      !listEquals(old.surface, surface) ||
      old.borderColor != borderColor ||
      old.printedScale != printedScale;
}
