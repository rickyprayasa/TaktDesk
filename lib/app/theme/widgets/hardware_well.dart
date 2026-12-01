import 'package:flutter/material.dart';

import '../takt_colors.dart';

/// A recess milled into the panel, for readouts and instruments: a darker floor, a shadow cast by its top lip, and
/// light catching its bottom lip. The counterpart of the raised keys: what is read sits in, what is pressed stands up.
class HardwareWell extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? height;
  final Color? borderColor;

  const HardwareWell({
    super.key,
    required this.child,
    required this.isDark,
    this.padding = const EdgeInsets.all(10),
    this.radius = 6,
    this.height,
    this.borderColor,
  });

  /// The well's floor, top to bottom.
  static List<Color> floor(bool isDark) =>
      isDark ? const [Color(0xFF0D0F12), Color(0xFF16191D)] : const [Color(0xFFD3CFC5), Color(0xFFE2DFD6)];

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: floor(isDark)),
        border: Border.all(color: borderColor ?? (isDark ? TaktColors.slateBorder : TaktColors.lightChassisBorder), width: 0.8),
        boxShadow: [
          // the panel's edge below the recess, catching the light
          BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.65), offset: const Offset(0, 0.8)),
        ],
      ),
      child: Stack(
        children: [
          Padding(padding: padding, child: child),
          // the shadow under the top lip
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 7,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: isDark ? 0.45 : 0.16), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of indicator lamps (goal segments, LED meters): lit ones glow, unlit ones are dark glass.
class LedSegment extends StatelessWidget {
  final bool lit;
  final bool isDark;
  final Color color;
  final double height;

  const LedSegment({
    super.key,
    required this.lit,
    required this.isDark,
    this.color = TaktColors.filamentAmber,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1.8),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: lit
                ? [Color.lerp(color, Colors.white, 0.45)!, color]
                : (isDark ? const [Color(0xFF23262B), Color(0xFF15171A)] : const [Color(0xFFBDB8AD), Color(0xFFCFCBC1)]),
          ),
          border: Border.all(color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15), width: 0.6),
          boxShadow: lit ? [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 5)] : null,
        ),
      );
}
