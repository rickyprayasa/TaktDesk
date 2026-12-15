import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/takt_typography.dart';
import '../../../../app/theme/theme_controller.dart';

/// The ZYKL wordmark as thin letters cut from steel and fixed straight onto the chassis, no plate (tester mockups
/// 2026-12-11 and 2026-12-16; owner picked the thin steel 2026-12-16 after the bold shiny metal and the matte ink).
/// Each letter has a satin face, a thin side wall below it and a soft shadow on the panel.
///
/// The face is the only [Text] (so it reads and is found as 'ZYKL'); the wall, the lit top edge and the shadow are
/// painted behind it from the same text layout.
class ChassisWordmark extends ConsumerWidget {
  const ChassisWordmark({super.key, this.fontSize = 13.2});

  final double fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(chassisThemeProvider);
    final metal = BadgeMetal.of(dark: theme.hasDarkChassis);
    final style = TaktTypography.controlLabel.copyWith(
      fontSize: fontSize,
      letterSpacing: fontSize * 0.31, // spread wide, like separate cut letters
      fontWeight: FontWeight.w500,
      color: Colors.white,
      height: 1.0,
    );
    final scaler = MediaQuery.textScalerOf(context);

    return RepaintBoundary(
      child: CustomPaint(
        painter: _BadgeBackPainter(text: 'ZYKL', style: style, scaler: scaler, metal: metal),
        child: ShaderMask(
          key: const ValueKey('chassis_wordmark_face'),
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: metal.face,
            stops: metal.faceStops,
          ).createShader(rect),
          child: Text('ZYKL', style: style, textScaler: scaler, maxLines: 1, softWrap: false),
        ),
      ),
    );
  }
}

/// The colours of one badge metal.
@immutable
class BadgeMetal {
  const BadgeMetal({required this.face, required this.faceStops, required this.wall, required this.edge, required this.shadow});

  /// Top to bottom across the letter face.
  final List<Color> face;
  final List<double> faceStops;

  /// The side wall seen below the face.
  final Color wall;

  /// The thin lit edge along the top of each letter.
  final Color edge;

  /// The shadow the letters cast on the panel.
  final Color shadow;

  /// Satin steel, the same in every edition: a soft brushed band across the middle (no chrome horizon), a thin cut
  /// edge and a faint lit top. Darker steel on light chassis so the letters keep their contrast.
  static BadgeMetal of({required bool dark}) => dark
      ? BadgeMetal(
          face: const [Color(0xFFD6D9DE), Color(0xFFBCC0C6), Color(0xFFB0B4BB), Color(0xFFC4C8CE)],
          faceStops: const [0.0, 0.48, 0.55, 1.0],
          wall: const Color(0xFF2B2E34),
          edge: Colors.white.withValues(alpha: 0.12),
          shadow: Colors.black.withValues(alpha: 0.6),
        )
      : BadgeMetal(
          face: const [Color(0xFF5A5F67), Color(0xFF474C54), Color(0xFF3F444B), Color(0xFF4F545C)],
          faceStops: const [0.0, 0.48, 0.55, 1.0],
          wall: const Color(0xFF22262B),
          edge: Colors.white.withValues(alpha: 0.35),
          shadow: Colors.black.withValues(alpha: 0.25),
        );
}

class _BadgeBackPainter extends CustomPainter {
  _BadgeBackPainter({required this.text, required this.style, required this.scaler, required this.metal});

  final String text;
  final TextStyle style;
  final TextScaler scaler;
  final BadgeMetal metal;

  void _layer(Canvas canvas, Color color, Offset at, {double blur = 0}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          color: blur == 0 ? color : null,
          foreground: blur == 0 ? null : (Paint()
            ..color = color
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)),
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    painter.paint(canvas, at);
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = scaler.scale(style.fontSize ?? 12) / 12; // depth grows with the letters
    _layer(canvas, metal.shadow, Offset(0.3 * s, 1.4 * s), blur: 1.1 * s); // cast on the panel
    _layer(canvas, metal.wall, Offset(0, 0.6 * s)); // side wall, a little below the face
    if (metal.edge.a > 0) _layer(canvas, metal.edge, Offset(0, -0.25 * s)); // lit top edge
  }

  @override
  bool shouldRepaint(_BadgeBackPainter old) =>
      old.text != text || old.style != style || old.scaler != scaler || old.metal != metal;
}
