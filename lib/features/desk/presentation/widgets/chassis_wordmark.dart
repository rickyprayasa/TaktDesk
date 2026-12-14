import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/hardware_edition.dart';
import '../../../../app/theme/takt_typography.dart';
import '../../../../app/theme/theme_controller.dart';

/// The ZYKL wordmark as raised letters fixed straight onto the chassis, no plate (tester suggestion 2026-12-11).
/// Matte ink (owner 2026-12-14: the metal shine looked wrong): each letter has a flat face, a short side wall below it
/// and a soft shadow on the panel.
///
/// The face is the only [Text] (so it reads and is found as 'ZYKL'); the wall, the lit top edge and the shadow are
/// painted behind it from the same text layout.
class ChassisWordmark extends ConsumerWidget {
  const ChassisWordmark({super.key, this.fontSize = 12.0, this.letterSpacing = 2.0});

  final double fontSize;
  final double letterSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(chassisThemeProvider);
    final metal = BadgeMetal.of(theme.edition.type, dark: theme.hasDarkChassis);
    final style = TaktTypography.controlLabel.copyWith(
      fontSize: fontSize,
      letterSpacing: letterSpacing,
      fontWeight: FontWeight.w900,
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

  /// Matte (owner 2026-12-14: the metal shine looked wrong): one flat ink colour, the letters still stand a little off
  /// the panel with a short side wall and a soft shadow. Same ink as the old flat wordmark, in every edition.
  static BadgeMetal of(HardwareEditionType type, {required bool dark}) => dark
      ? BadgeMetal(
          face: const [Color(0xFFDAD6CD), Color(0xFFD5D1C8)],
          faceStops: const [0.0, 1.0],
          wall: const Color(0xFF0E0F11).withValues(alpha: 0.9),
          edge: Colors.transparent,
          shadow: Colors.black.withValues(alpha: 0.55),
        )
      : BadgeMetal(
          face: const [Color(0xFF30343B), Color(0xFF2A2E35)],
          faceStops: const [0.0, 1.0],
          wall: const Color(0xFF15171B),
          edge: Colors.white.withValues(alpha: 0.6),
          shadow: Colors.black.withValues(alpha: 0.22),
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
        if (metal.edge.a > 0) _layer(canvas, metal.edge, Offset(0, -0.4 * s)); // lit top edge
  }

  @override
  bool shouldRepaint(_BadgeBackPainter old) =>
      old.text != text || old.style != style || old.scaler != scaler || old.metal != metal;
}
