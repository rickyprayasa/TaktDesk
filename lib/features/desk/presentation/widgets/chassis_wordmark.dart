import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/hardware_edition.dart';
import '../../../../app/theme/takt_typography.dart';
import '../../../../app/theme/theme_controller.dart';

/// The ZYKL wordmark as a badge of cut metal letters fixed to the chassis, like the name on an old radio or amplifier
/// (tester suggestion 2026-12-11: it was the one flat thing on a screen of hardware). Each letter has a face that
/// catches the light, a short side wall below it and a soft shadow on the panel. The metal follows the edition:
/// polished brass and copper for those two, chrome on every other one.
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

  static BadgeMetal of(HardwareEditionType type, {required bool dark}) => switch (type) {
        HardwareEditionType.rawBrassPatina => BadgeMetal(
            face: const [Color(0xFFF6E3A8), Color(0xFFD9B565), Color(0xFF8C6A2C), Color(0xFFC9A257)],
            faceStops: _stops,
            wall: const Color(0xFF5E4519),
            edge: const Color(0xFFFFF4D2).withValues(alpha: dark ? 0.55 : 0.85),
            shadow: Colors.black.withValues(alpha: dark ? 0.7 : 0.35),
          ),
        HardwareEditionType.copperHearthAsh => BadgeMetal(
            face: const [Color(0xFFF6C3A2), Color(0xFFD48A62), Color(0xFF8A4B2E), Color(0xFFC77E58)],
            faceStops: _stops,
            wall: const Color(0xFF55291A),
            edge: const Color(0xFFFFE2CF).withValues(alpha: dark ? 0.55 : 0.85),
            shadow: Colors.black.withValues(alpha: dark ? 0.7 : 0.35),
          ),
        // Chrome: a bright sky on top, the dark horizon line through the middle, the floor's glow below.
        _ => dark
            ? BadgeMetal(
                face: const [Color(0xFFF4F5F6), Color(0xFFB9BEC5), Color(0xFF6A7079), Color(0xFFC3C8CE)],
                faceStops: _stops,
                wall: const Color(0xFF2A2D32),
                edge: Colors.white.withValues(alpha: 0.5),
                shadow: Colors.black.withValues(alpha: 0.75),
              )
            : BadgeMetal(
                face: const [Color(0xFFDCE0E4), Color(0xFF8D939B), Color(0xFF30353C), Color(0xFF7D838C)],
                faceStops: _stops,
                wall: const Color(0xFF23262B),
                edge: Colors.white.withValues(alpha: 0.95),
                shadow: Colors.black.withValues(alpha: 0.38),
              ),
      };

  static const _stops = [0.0, 0.46, 0.54, 1.0];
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
    _layer(canvas, metal.shadow, Offset(0.4 * s, 1.9 * s), blur: 1.3 * s); // cast on the panel
    _layer(canvas, metal.wall, Offset(0, 0.6 * s)); // side wall, a little below the face
    _layer(canvas, metal.wall, Offset(0, 1.1 * s));
    _layer(canvas, metal.edge, Offset(0, -0.45 * s)); // lit top edge
  }

  @override
  bool shouldRepaint(_BadgeBackPainter old) =>
      old.text != text || old.style != style || old.scaler != scaler || old.metal != metal;
}
