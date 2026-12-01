import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/audio/hardware_sound.dart';
import '../../../core/audio/sound_effect.dart';
import '../../../core/haptics/haptic_service.dart';
import '../takt_colors.dart';

/// An on/off switch built like a piece of the desk's hardware: a solid knob riding in a slot milled into the panel.
/// Off, the knob is bare steel with a dimple; on, it is lit amber and the slot glows behind it. Tap it, or flick it
/// the way it should go.
class HardwareToggle extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool isDark;

  /// The lit colour, the desk's filament amber by default.
  final Color activeColor;

  static const double width = 52;
  static const double height = 30;

  const HardwareToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.isDark = true,
    this.activeColor = TaktColors.filamentAmber,
  });

  @override
  State<HardwareToggle> createState() => _HardwareToggleState();
}

class _HardwareToggleState extends State<HardwareToggle> with TickerProviderStateMixin {
  /// Knob position, 0 off to 1 on. Unbounded so the spring can overshoot a hair past the detent and settle back.
  late final AnimationController _throw = AnimationController.unbounded(vsync: this, value: widget.value ? 1 : 0)
    ..addListener(_onThrow);

  /// How far the knob is pushed into the slot by the finger, 0..1.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 160),
  );

  /// Underdamped (ratio ~0.63): the knob snaps over, overshoots its detent by a pixel or two and settles in ~0.3 s.
  static const _spring = SpringDescription(mass: 1, stiffness: 420, damping: 26);

  /// Pixels the knob travels end to end; a drag moves it by exactly the finger's distance.
  static const double _travel = _HardwareTogglePainter.travel;

  late bool _target = widget.value;
  bool _clickPending = false;

  @override
  void didUpdateWidget(HardwareToggle old) {
    super.didUpdateWidget(old);
    // Changed from outside (or a change was refused): go where the owner says.
    if (widget.value != _target) _throwTo(widget.value);
  }

  @override
  void dispose() {
    _throw.dispose();
    _press.dispose();
    super.dispose();
  }

  void _onThrow() {
    // The click is felt when the knob lands in its detent, not when the finger lets go.
    if (!_clickPending) return;
    final landed = _target ? _throw.value >= 0.97 : _throw.value <= 0.03;
    if (landed) {
      _clickPending = false;
      HapticService.selectionClick();
      HardwareSound.play(SoundEffect.toggleThrow);
    }
  }

  void _throwTo(bool on, {double velocity = 0, bool click = false}) {
    _target = on;
    _clickPending = click;
    _throw.animateWith(SpringSimulation(_spring, _throw.value, on ? 1 : 0, velocity));
  }

  /// Moves the knob to [on] and reports it; if the owner does not take the change, the knob goes back.
  void _commit(bool on, {double velocity = 0}) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    _throwTo(on, velocity: velocity, click: true);
    if (on == widget.value) return;
    onChanged(on);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.value != _target) _throwTo(widget.value);
    });
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (widget.onChanged == null) return;
    _throw.value = (_throw.value + d.delta.dx / _travel).clamp(0.0, 1.0);
  }

  void _dragEnd(DragEndDetails d) {
    if (widget.onChanged == null) return;
    final pxPerSecond = d.primaryVelocity ?? 0;
    // A flick decides by its direction; a slow push by which side of centre the knob was let go.
    final on = pxPerSecond.abs() > 150 ? pxPerSecond > 0 : _throw.value >= 0.5;
    _commit(on, velocity: pxPerSecond / _travel);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      onTap: enabled ? () => _commit(!_target) : null,
      child: ExcludeSemantics(
        // The knob gives under the finger at once, before the gesture is decided.
        child: Listener(
          onPointerDown: (_) {
            if (enabled) _press.forward();
          },
          onPointerUp: (_) => _press.reverse(),
          onPointerCancel: (_) => _press.reverse(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _commit(!_target),
            // Counted from the first touch, so the knob is under the finger the moment the drag is recognised.
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (_) {
              if (enabled) _throw.stop();
            },
            onHorizontalDragUpdate: _dragUpdate,
            onHorizontalDragEnd: _dragEnd,
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: SizedBox(
                width: HardwareToggle.width,
                height: HardwareToggle.height,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_throw, _press]),
                  builder: (context, _) => CustomPaint(
                    painter: _HardwareTogglePainter(
                      position: _throw.value,
                      press: _press.value,
                      isDark: widget.isDark,
                      activeColor: widget.activeColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HardwareTogglePainter extends CustomPainter {
  static const double inset = 3.0;
  static const double travel = HardwareToggle.width - HardwareToggle.height; // = width - 2 * (inset + knob radius)

  /// 0 off, 1 on; may overshoot slightly while landing.
  final double position;

  /// 0..1: the finger pushing the knob down into the slot.
  final double press;
  final bool isDark;
  final Color activeColor;

  _HardwareTogglePainter({
    required this.position,
    this.press = 0,
    required this.isDark,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final lit = position.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    final slot = RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2));

    // The panel's edge catching the light just below the slot.
    canvas.drawRRect(
        slot.shift(const Offset(0, 0.8)), Paint()..color = Colors.white.withValues(alpha: isDark ? 0.08 : 0.6));
    // The slot: a dark channel cut into the panel.
    final channel = isDark ? const Color(0xFF111316) : const Color(0xFFB9B4A8);
    canvas.drawRRect(slot, Paint()..color = channel);
    // Lit from behind when on.
    if (lit > 0) {
      canvas.drawRRect(
        slot,
        Paint()
          ..shader = LinearGradient(
            colors: [
              activeColor.withValues(alpha: 0.55 * lit),
              activeColor.withValues(alpha: 0.22 * lit),
            ],
          ).createShader(rect),
      );
    }
    // Its walls: shadow under the top lip, light on the bottom one.
    canvas.save();
    canvas.clipRRect(slot);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: isDark ? 0.7 : 0.35),
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: isDark ? 0.05 : 0.25),
          ],
          stops: const [0, 0.35, 0.8, 1],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawRRect(
      slot.deflate(0.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = isDark ? Colors.black.withValues(alpha: 0.8) : const Color(0xFF8E897D),
    );
    // The knob.
    final pos = position.clamp(-0.12, 1.12);
    final r = (size.height / 2 - inset) * (1 - 0.05 * press); // pushed down, it sits a touch lower and smaller
    final c = Offset(size.height / 2 + travel * pos, size.height / 2 + 0.5 * press);

    // Its shadow on the slot floor, cast down and away from the light.
    // Pressed in, it sits closer to the floor: a tighter, darker shadow.
    canvas.drawCircle(
      c + Offset(0, 1.8 - 0.9 * press),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: (isDark ? 0.6 : 0.35) + 0.15 * press)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.2 - 1.0 * press),
    );

    final steelLight = isDark ? const Color(0xFF8A8F98) : const Color(0xFFF2F0EA);
    final steelDark = isDark ? const Color(0xFF3A3E45) : const Color(0xFFA9A59B);
    final amberLight = Color.lerp(activeColor, Colors.white, 0.45)!;
    final amberDark = Color.lerp(activeColor, Colors.black, 0.45)!;
    final knobRect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [
            Color.lerp(steelLight, amberLight, lit)!,
            Color.lerp(Color.lerp(steelLight, steelDark, 0.5)!, activeColor, lit)!,
            Color.lerp(steelDark, amberDark, lit)!,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(knobRect),
    );
    // A machined rim, and the glint of the light on its top.
    canvas.drawCircle(
      c,
      r - 0.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 1.4),
      3.6,
      1.6,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.45 + 0.15 * lit),
    );
    // The dimple in the middle of the bare knob; it fills with light when on.
    final dimple = r * 0.32;
    canvas.drawCircle(
      c,
      dimple,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.3, 0.4),
          colors: [
            Color.lerp(steelLight, amberLight, lit)!.withValues(alpha: 0.9),
            Color.lerp(const Color(0xFF1A1C20), amberDark, lit)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: dimple)),
    );
  }

  @override
  bool shouldRepaint(_HardwareTogglePainter old) =>
      old.position != position || old.press != press || old.isDark != isDark || old.activeColor != activeColor;
}
