import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../takt_colors.dart';
import 'hardware_key.dart';
import 'material_chassis_box.dart' show slabEdge;

/// A small LED behind a lens: dark glass when off, glowing [color] when lit. The light of every indicator on the
/// desk, so only lamps light up, never whole keys or labels.
class HardwareLed extends StatelessWidget {
  final bool lit;
  final bool isDark;
  final Color color;
  final double size;

  const HardwareLed({
    super.key,
    required this.lit,
    required this.isDark,
    this.color = TaktColors.filamentAmber,
    this.size = 5,
  });

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: lit
                ? [Color.lerp(color, Colors.white, 0.6)!, color]
                : (isDark
                    ? const [Color(0xFF3A3D43), Color(0xFF141518)]
                    : const [Color(0xFFB9B4A9), Color(0xFF8C877D)]),
          ),
          border: Border.all(color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.25), width: 0.5),
          boxShadow: [
            // the light catching the rim of the hole the lens sits in
            BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.6), offset: const Offset(0, 0.6)),
            if (lit) BoxShadow(color: color.withValues(alpha: 0.8), blurRadius: size * 0.9),
          ],
        ),
      );
}

/// A domed screw head with its slot, lit from the top left like the chassis rivets.
class HardwareScrew extends StatelessWidget {
  final Color color;
  final double size;

  /// The slot's angle in radians: screws never line up.
  final double slotAngle;

  const HardwareScrew({super.key, required this.color, this.size = 5, this.slotAngle = 0.35});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.4, -0.45),
              radius: 0.9,
              colors: [Color.lerp(color, Colors.white, 0.45)!, color, Color.lerp(color, Colors.black, 0.35)!],
              stops: const [0.0, 0.55, 1.0],
            ),
            boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 0.6), blurRadius: 0.8)],
          ),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment(-math.sin(slotAngle), math.cos(slotAngle)),
              end: Alignment(math.sin(slotAngle), -math.cos(slotAngle)),
              colors: [
                Colors.transparent,
                Colors.transparent,
                Colors.black.withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.45),
                Colors.transparent,
                Colors.transparent,
              ],
              stops: const [0.0, 0.42, 0.42, 0.58, 0.58, 1.0],
            ),
          ),
        ),
      );
}

/// The front of a pull-out drawer (the record drawer, the slip archive): a raised panel screwed to the drawer, with a
/// recessed finger pull that carries the label and a lamp that is lit while the drawer is out. It presses in like a
/// key; [onPressed] gives the drawer's own sound.
class HardwareDrawerFront extends StatelessWidget {
  final String label;
  final bool open;
  final VoidCallback onPressed;
  final bool isDark;
  final HardwareCapStyle cap;
  final Color ink;
  final Color screwColor;
  final Color accent;
  final double height;
  final Key? screwLeftKey;
  final Key? screwRightKey;
  final Key? pullKey;

  const HardwareDrawerFront({
    super.key,
    required this.label,
    required this.open,
    required this.onPressed,
    required this.isDark,
    required this.cap,
    required this.ink,
    required this.screwColor,
    this.accent = TaktColors.filamentAmber,
    this.height = 30,
    this.screwLeftKey,
    this.screwRightKey,
    this.pullKey,
  });

  @override
  Widget build(BuildContext context) {
    // The pull: a groove milled into the front, its upper lip in shade, its lower lip catching the light.
    final pull = Container(
      key: pullKey,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(cap.bottom, Colors.black, isDark ? 0.6 : 0.22)!,
            Color.lerp(cap.bottom, Colors.black, isDark ? 0.35 : 0.08)!,
          ],
        ),
        border: Border.all(color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14), width: 0.6),
        boxShadow: [
          BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.07 : 0.7), offset: const Offset(0, 0.8)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HardwareLed(lit: open, isDark: isDark, color: accent),
          const SizedBox(width: 7),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 9.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: ink,
                  // engraved: a light edge under the cut
                  shadows: [Shadow(color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.55), offset: const Offset(0, 0.7))],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return HardwareKey(
      onPressed: onPressed,
      isDark: isDark,
      style: cap,
      // the drawer makes its own sound (slide out, latch shut)
      haptic: false,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: height - 1.6,
        child: Row(
          children: [
            HardwareScrew(key: screwLeftKey, color: screwColor, slotAngle: 0.35),
            const SizedBox(width: 8),
            Expanded(child: Center(child: pull)),
            const SizedBox(width: 8),
            HardwareScrew(key: screwRightKey, color: screwColor, slotAngle: -0.6),
          ],
        ),
      ),
    );
  }
}

/// A raised escutcheon plate screwed to the deck, framing a control set into it (the record level wheel).
class HardwareEscutcheon extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final List<Color> plate;
  final Color border;
  final Color screwColor;
  final EdgeInsets padding;

  /// The edition's surface figure on the plate (see [HardwareCapStyle.texture]), or null.
  final HardwareCapStyle? figure;

  const HardwareEscutcheon({
    super.key,
    required this.child,
    required this.isDark,
    required this.plate,
    required this.border,
    required this.screwColor,
    this.padding = const EdgeInsets.fromLTRB(4, 12, 4, 12),
    this.figure,
  });

  Widget _figured(Widget face, BorderRadius radius) => figure?.figured(face, radius) ?? face;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: plate),
          border: Border.all(color: border, width: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
              offset: const Offset(0, 2),
              blurRadius: 3,
            ),
            ...slabEdge(plate.last, dark: isDark, thickness: 2.0),
          ],
        ),
        child: _figured(Stack(
          children: [
            // the chamfer catching the light along the top
            Positioned(
              top: 0,
              left: 5,
              right: 5,
              child: Container(height: 0.8, color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.6)),
            ),
            Padding(padding: padding, child: child),
            Positioned(
              top: (padding.top - 5) / 2,
              left: 0,
              right: 0,
              child: Center(child: HardwareScrew(color: screwColor, slotAngle: 1.1)),
            ),
            Positioned(
              bottom: (padding.bottom - 5) / 2,
              left: 0,
              right: 0,
              child: Center(child: HardwareScrew(color: screwColor, slotAngle: -0.15)),
            ),
          ],
        ), BorderRadius.circular(6)),
      );
}
