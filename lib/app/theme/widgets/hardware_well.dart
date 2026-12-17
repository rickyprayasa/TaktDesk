import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../takt_colors.dart';
import '../theme_controller.dart';

/// A recess milled into the panel, for readouts and instruments: a darker floor, a shadow cast by its top lip, and
/// light catching its bottom lip. The counterpart of the raised keys: what is read sits in, what is pressed stands up.
class HardwareWell extends ConsumerWidget {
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

  /// The well's floor, top to bottom: the edition's sheet panel colour sunk a little (2026-12-17; it was one warm grey
  /// for every edition, which clashed inside the cool Carbon and Indigo sheets).
  static List<Color> floorOf(ChassisThemeState theme) {
    final s = theme.sheetPanelColor;
    final dark = theme.isDarkMode;
    return [Color.lerp(s, Colors.black, dark ? 0.45 : 0.08)!, Color.lerp(s, Colors.black, dark ? 0.2 : 0.02)!];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(chassisThemeProvider);
    final r = BorderRadius.circular(radius);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: floorOf(theme)),
        border: Border.all(color: borderColor ?? theme.borderColor, width: 0.8),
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
