import 'package:flutter/material.dart';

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

class _HardwareToggleState extends State<HardwareToggle> with SingleTickerProviderStateMixin {
  late final AnimationController _throw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
    value: widget.value ? 1 : 0,
  );

  /// How far the current drag has travelled, so a slow push sets it as surely as a flick.
  double _dragDx = 0;

  @override
  void didUpdateWidget(HardwareToggle old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      // A small overshoot as the knob lands in its detent.
      _throw.animateTo(widget.value ? 1 : 0, curve: Curves.easeOutBack);
    }
  }

  @override
  void dispose() {
    _throw.dispose();
    super.dispose();
  }

  void _set(bool next) {
    final onChanged = widget.onChanged;
    if (onChanged == null || next == widget.value) return;
    HapticService.selectionClick();
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      onTap: enabled ? () => _set(!widget.value) : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _set(!widget.value),
          onHorizontalDragStart: (_) => _dragDx = 0,
          onHorizontalDragUpdate: (d) => _dragDx += d.delta.dx,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (_dragDx.abs() > 6) {
              _set(_dragDx > 0);
            } else if (v.abs() > 50) {
              _set(v > 0);
            }
          },
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: SizedBox(
              width: HardwareToggle.width,
              height: HardwareToggle.height,
              child: AnimatedBuilder(
                animation: _throw,
                builder: (context, _) => CustomPaint(
                  painter: _HardwareTogglePainter(
                    position: _throw.value,
                    isDark: widget.isDark,
                    activeColor: widget.activeColor,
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
  /// 0 off, 1 on; may overshoot slightly while landing.
  final double position;
  final bool isDark;
  final Color activeColor;

  _HardwareTogglePainter({required this.position, required this.isDark, required this.activeColor});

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
    const inset = 3.0;
    final r = size.height / 2 - inset;
    final travel = size.width - 2 * (inset + r);
    final c = Offset(inset + r + travel * position, size.height / 2);

    // Its shadow on the slot floor, cast down and away from the light.
    canvas.drawCircle(
      c + const Offset(0, 1.8),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.6 : 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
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
      old.position != position || old.isDark != isDark || old.activeColor != activeColor;
}
