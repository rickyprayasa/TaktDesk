import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/takt_colors.dart';

/// Which part of the deck a [VinylDeckPainter] draws. The player paints [base] once, caches [disc] in its own
/// layer and spins that layer with a transform (no repaint per frame), and repaints [arm] only while it moves.
/// [arm] also carries what must not turn with the record: the light on its grooves and the spindle.
enum VinylDeckLayer { all, base, disc, arm }

/// The ZYKL TP-01 turntable, drawn as hardware lit from the top left like the rest of the desk: a well milled into
/// the plinth, a thick turned-metal platter standing in it, the record, and a tonearm built from parts (base plate,
/// gimbal, tube, counterweight, headshell, rest post) that cast their shadows on the plinth below.
class VinylDeckPainter extends CustomPainter {
  final VinylDeckLayer layer;
  final double rotationAngle;
  final bool needleOnRecord;
  final Color labelColor;
  final double armProgress; // 0.0 (rest cradle) to 1.0 (on record)
  final List<Color>? tonearmGradient;
  final Color? armPivotBorderColor;
  final bool isDark;

  VinylDeckPainter({
    this.layer = VinylDeckLayer.all,
    required this.rotationAngle,
    required this.needleOnRecord,
    this.labelColor = TaktColors.mutedOchre,
    double? armProgress,
    this.tonearmGradient,
    this.armPivotBorderColor,
    this.isDark = true,
  }) : armProgress = armProgress ?? (needleOnRecord ? 1.0 : 0.0);

  /// Shadows fall down and a little to the right, away from the light.
  static Offset _cast(double height) => Offset(0.45 * height, height);

  // Turned metal: anthracite on the dark deck, bare aluminium on the light one.
  Color get _metalHi => isDark ? const Color(0xFF6E737C) : const Color(0xFFF7F8F9);
  Color get _metalMid => isDark ? const Color(0xFF34373E) : const Color(0xFFBEC2C8);
  Color get _metalLo => isDark ? const Color(0xFF16181B) : const Color(0xFF80858D);

  // Dark fittings (counterweight, gimbal cap, headshell): the same in every edition.
  Color get _fitHi => isDark ? const Color(0xFF666B75) : const Color(0xFF8A8F98);
  Color get _fitMid => isDark ? const Color(0xFF2E3138) : const Color(0xFF3C4048);
  Color get _fitLo => isDark ? const Color(0xFF121316) : const Color(0xFF1B1D21);

  Paint _shadow(double alpha, double blur) => Paint()
    ..color = Colors.black.withValues(alpha: alpha * (isDark ? 1.0 : 0.55))
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

  /// A raised edge: light along the top-left of a circle, dark along the bottom-right.
  Paint _bevel(Offset c, double r, {double width = 1.0, double lit = 0.5, double dark = 0.5}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: lit * (isDark ? 0.45 : 1.0)),
        Colors.transparent,
        Colors.black.withValues(alpha: dark * (isDark ? 1.0 : 0.6)),
      ],
    ).createShader(Rect.fromCircle(center: c, radius: r));

  /// A domed metal part seen from above, its brightest point towards the light.
  Paint _dome(Offset c, double r, Color hi, Color mid, Color lo) => Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.38, -0.45),
      radius: 1.05,
      colors: [hi, mid, lo],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(Rect.fromCircle(center: c, radius: r));

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.44, size.height * 0.5);
    final radius = math.min(size.width, size.height) * 0.41;
    final platterRadius = radius + 5;
    final wellRadius = platterRadius + 3.0;

    if (layer == VinylDeckLayer.all || layer == VinylDeckLayer.base) {
      _paintWellAndPlatter(canvas, center, platterRadius, wellRadius);
    }
    if (layer == VinylDeckLayer.all || layer == VinylDeckLayer.disc) {
      _paintRecord(canvas, center, radius, platterRadius);
    }
    if (layer == VinylDeckLayer.all || layer == VinylDeckLayer.arm) {
      _paintGloss(canvas, center, radius);
      _paintTonearm(canvas, size, center, radius);
    }
  }

  // ==========================================
  // Base: the well in the plinth and the platter standing in it
  // ==========================================
  void _paintWellAndPlatter(Canvas canvas, Offset c, double platterR, double wellR) {
    final well = Rect.fromCircle(center: c, radius: wellR);

    // The well: a darker floor, shadowed under its top lip.
    canvas.drawCircle(c, wellR, Paint()..color = Colors.black.withValues(alpha: isDark ? 0.3 : 0.1));
    canvas.save();
    canvas.clipPath(Path()..addOval(well));
    canvas.drawRect(
      well,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: isDark ? 0.5 : 0.22), Colors.transparent],
          stops: const [0.0, 0.4],
        ).createShader(well),
    );
    canvas.restore();
    // Its lip: in shade along the top, catching the light along the bottom.
    canvas.drawCircle(
      c,
      wellR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: isDark ? 0.65 : 0.3),
            Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
            Colors.white.withValues(alpha: isDark ? 0.1 : 0.75),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(well),
    );

    // The platter: its shadow on the floor of the well, its side wall showing below the rim (the platter's
    // thickness), then the top face.
    canvas.drawCircle(c + _cast(3.0), platterR, _shadow(0.65, 3.5));
    final wall = Rect.fromCircle(center: c + const Offset(0, 2.6), radius: platterR);
    canvas.drawCircle(
      wall.center,
      platterR,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(_metalMid, _metalLo, 0.3)!, _metalLo, Color.lerp(_metalLo, Colors.black, 0.4)!],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(wall),
    );

    // Top face, turned on a lathe: the fine rings catch the light in four lobes, brightest towards the light.
    final face = Rect.fromCircle(center: c, radius: platterR);
    canvas.drawCircle(
      c,
      platterR,
      Paint()
        ..shader = SweepGradient(
          colors: [
            _metalMid,
            Color.lerp(_metalMid, _metalHi, 0.45)!,
            _metalMid,
            _metalLo,
            _metalMid,
            _metalHi,
            _metalMid,
            _metalLo,
            _metalMid,
          ],
          stops: const [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0],
        ).createShader(face),
    );
    // A few turning rings across the rim.
    final rings = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = Colors.black.withValues(alpha: isDark ? 0.25 : 0.12);
    for (var r = platterR - 1.6; r > platterR - 5; r -= 1.3) {
      canvas.drawCircle(c, r, rings);
    }
    // The rim's chamfer.
    canvas.drawCircle(c, platterR - 0.5, _bevel(c, platterR, width: 1.1, lit: 0.9, dark: 0.55));
  }

  // ==========================================
  // Disc: what turns with the platter (painted once, rotated by the player)
  // ==========================================
  void _paintRecord(Canvas canvas, Offset c, double radius, double platterR) {
    // Stroboscope dots on the platter rim (33 1/3 RPM strobe).
    final strobePaint = Paint()..color = isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.3);
    const strobeCount = 54;
    for (int i = 0; i < strobeCount; i++) {
      final angle = (i * (2 * math.pi / strobeCount)) + rotationAngle;
      canvas.drawCircle(c + Offset(math.cos(angle), math.sin(angle)) * (platterR - 2.3), 0.8, strobePaint);
    }

    // The record lies on the platter: a thin shadow round its edge, then the vinyl.
    canvas.drawCircle(c + const Offset(0.3, 0.8), radius, _shadow(0.5, 1.2));
    canvas.drawCircle(c, radius, Paint()..color = const Color(0xFF0D0E11));

    // Concentric micro-grooves, the lead-out to the label.
    final groovePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (double r = radius * 0.42; r < radius - 2; r += 4.5) {
      canvas.drawCircle(c, r, groovePaint);
    }
    canvas.drawCircle(
      c,
      radius * 0.36,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // The label, with its index marks (they show it turning).
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotationAngle);
    final labelRadius = radius * 0.32;
    canvas.drawCircle(Offset.zero, labelRadius, Paint()..color = labelColor);
    final labelRingPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(Offset.zero, labelRadius * 0.75, labelRingPaint);
    canvas.drawCircle(Offset.zero, labelRadius * 0.45, labelRingPaint);
    final labelAccentPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(-labelRadius * 0.75, 0), Offset(labelRadius * 0.75, 0), labelAccentPaint);
    canvas.drawCircle(Offset(0, -labelRadius * 0.58), 2.0, labelAccentPaint);
    canvas.drawLine(Offset(0, -labelRadius * 0.45), Offset(0, -labelRadius * 0.75), labelAccentPaint);
    canvas.restore();
  }

  // ==========================================
  // Gloss: light on the record that stays put while it turns, and the spindle
  // ==========================================
  void _paintGloss(Canvas canvas, Offset c, double radius) {
    final labelR = radius * 0.32;
    final disc = Rect.fromCircle(center: c, radius: radius);
    // The grooves light up in a bow tie pointing at the light (and, fainter, away from it), as on a real record.
    final grooves = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: c, radius: radius - 1))
      ..addOval(Rect.fromCircle(center: c, radius: labelR + 1.5));
    final sheen = Colors.white.withValues(alpha: isDark ? 0.09 : 0.11);
    const clear = Color(0x00FFFFFF);
    canvas.drawPath(
      grooves,
      Paint()
        ..shader = SweepGradient(
          colors: [clear, sheen.withValues(alpha: sheen.a * 0.55), clear, clear, sheen, clear, clear],
          stops: const [0.05, 0.125, 0.2, 0.55, 0.625, 0.7, 1.0],
        ).createShader(disc),
    );
    // The record's edge catches a thin line of light towards the top left.
    canvas.drawCircle(
      c,
      radius - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..shader = SweepGradient(
          colors: [clear, clear, Colors.white.withValues(alpha: 0.22), clear, clear],
          stops: const [0.0, 0.5, 0.625, 0.75, 1.0],
        ).createShader(disc),
    );

    // Spindle: the hole in the label, and the polished pin standing up through it.
    canvas.drawCircle(c, 5.0, Paint()..color = const Color(0xFF141517));
    canvas.drawCircle(c + _cast(1.2), 3.4, _shadow(0.6, 0.9));
    canvas.drawCircle(c, 3.5, _dome(c, 3.5, Colors.white, const Color(0xFFCBD0D8), const Color(0xFF5E646F)));
  }

  // ==========================================
  // Tonearm
  // ==========================================
  void _paintTonearm(Canvas canvas, Size size, Offset center, double radius) {
    // The arm is a rigid tube of fixed length turning on its pivot: the stylus sits on the record's grooves when
    // playing, and the same length away, pointing down the deck, when parked on the rest post.
    final pivot = Offset(size.width * 0.86, size.height * 0.22);
    final play = center + Offset(radius * 0.52, 0);
    final armLength = (play - pivot).distance;
    final playAngle = math.atan2(play.dy - pivot.dy, play.dx - pivot.dx);
    const restAngle = math.pi * 0.54; // a little left of straight down
    final rest = pivot + Offset(math.cos(restAngle), math.sin(restAngle)) * armLength;

    // As a cue lever moves it: the arm rises off its support, swings across, and is let down gently.
    // [armProgress] runs linearly; 0..0.18 lifting, 0.18..0.82 swinging, 0.82..1 lowering (and back again).
    final p = armProgress.clamp(0.0, 1.0);
    final swing = Curves.easeInOutCubic.transform(((p - 0.18) / 0.64).clamp(0.0, 1.0));
    final raised = p < 0.18
        ? Curves.easeOut.transform(p / 0.18)
        : (p > 0.82 ? Curves.easeInOut.transform((1 - p) / 0.18) : 1.0);
    final angle = restAngle + (playAngle - restAngle) * swing;
    final tip = pivot + Offset(math.cos(angle), math.sin(angle)) * armLength;
    final lift = raised * 7.0;
    const pivotHeight = 5.0;
    // On the post the arm lies higher than on the record.
    final tipHeight = 3.5 - 2.0 * swing + lift;

    // On the darkest editions the plate's own metal is nearly the plinth's colour and the tube vanished into it:
    // a very dark metal is drawn as satin steel tinted by it, so the arm always reads against the deck.
    final metal = [
      for (final c in tonearmGradient ?? const [Color(0xFFF0ECE3), Color(0xFFBDC3CC), Color(0xFF8E95A0)])
        isDark && c.computeLuminance() < 0.06 ? Color.lerp(c, const Color(0xFF9DA3AC), 0.42)! : c,
    ];
    final tubeHi = Color.lerp(metal.first, Colors.white, isDark ? 0.35 : 0.2)!;
    final tubeMid = Color.lerp(metal.first, metal.last, 0.35)!;
    final tubeLo = Color.lerp(metal.last, Colors.black, isDark ? 0.45 : 0.3)!;

    final along = tip - pivot;
    final dir = along / along.distance;
    var side = Offset(-dir.dy, dir.dx);
    if (side.dx + side.dy > 0) side = -side; // the tube's side facing the light (up and left)
    final headAngle = math.atan2(dir.dy, dir.dx) + 0.42; // the headshell's offset angle
    final headAxis = Offset(math.cos(headAngle), math.sin(headAngle));
    final headCenter = tip + dir * 1.5;
    final weightCenter = pivot - dir * 16;

    // 1. The rest post, which the arm lies on when parked.
    _paintRestPost(canvas, rest);

    // 2. Shadows on the plinth, from the far parts to the pivot: softer and further off the higher a part rides.
    final tubeShadow = _shadow(0.5, 1.0 + lift * 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(pivot + _cast(pivotHeight), tip + _cast(tipHeight), tubeShadow);
    canvas.drawPath(_headshell(headCenter + _cast(tipHeight), headAngle), _shadow(0.5, 1.2 + lift * 0.25));
    canvas.drawPath(_weight(weightCenter + _cast(pivotHeight + 1), dir), _shadow(0.55, 1.6));

    // 3. The base plate the arm is mounted on: raised, chamfered, held by two screws.
    canvas.drawCircle(pivot + _cast(2.0), 13, _shadow(0.6, 2.2));
    canvas.drawCircle(pivot, 13, _dome(pivot, 13, _metalHi, _metalMid, _metalLo));
    canvas.drawCircle(pivot, 12.5, _bevel(pivot, 13, width: 1.0, lit: 0.9, dark: 0.6));
    canvas.drawCircle(
      pivot,
      13,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = (armPivotBorderColor ?? const Color(0xFF555B66)).withValues(alpha: 0.9),
    );
    for (final a in const [2.45, -0.75]) {
      _paintScrew(canvas, pivot + Offset(math.cos(a), math.sin(a)) * 9.6, 1.5, a);
    }

    // 4. The counterweight on its stub behind the pivot.
    final stub = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = tubeLo;
    canvas.drawLine(pivot, weightCenter - dir * 3, stub);
    // Shaded across its diameter: lit on the side towards the light.
    canvas.drawPath(
      _weight(weightCenter, dir),
      Paint()
        ..shader = ui.Gradient.linear(
          weightCenter + side * 5.5,
          weightCenter - side * 5.5,
          [_fitHi, _fitMid, _fitLo],
          const [0.0, 0.45, 1.0],
        ),
    );
    final ridge = Paint()
      ..strokeWidth = 0.6
      ..color = Colors.black.withValues(alpha: 0.45);
    for (final t in const [-2.2, 0.0, 2.2]) {
      final p = weightCenter + dir * t;
      canvas.drawLine(p + side * 5, p - side * 5, ridge);
    }
    // Its calibration ring, facing the pivot.
    final ring = weightCenter + dir * 3.6;
    canvas.drawLine(
      ring + side * 5,
      ring - side * 5,
      Paint()
        ..strokeWidth = 1.0
        ..color = TaktColors.filamentAmber.withValues(alpha: 0.85),
    );

    // 5. The arm tube: a polished cylinder, a bright band along the side towards the light.
    void stroke(double width, Color color, [double shift = 0]) => canvas.drawLine(
          pivot + side * shift,
          tip + side * shift,
          Paint()
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..color = color,
        );
    stroke(3.8, tubeLo);
    stroke(2.8, tubeMid, 0.2);
    stroke(1.3, tubeHi, 0.65);
    stroke(0.5, Colors.white.withValues(alpha: isDark ? 0.55 : 0.8), 0.9);

    // 6. The headshell, the cartridge under it, and the finger lift.
    final shell = _headshell(headCenter, headAngle);
    final shellBox = Rect.fromCircle(center: headCenter, radius: 6.5);
    canvas.drawPath(
      shell,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_fitHi, _fitMid, _fitLo],
        ).createShader(shellBox),
    );
    final cartridge = _box(headCenter + headAxis * 1.4, headAngle, 5.2, 3.8, 0.8);
    canvas.drawPath(
      cartridge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(TaktColors.filamentAmber, Colors.white, 0.35)!,
            TaktColors.filamentAmber,
            Color.lerp(TaktColors.filamentAmber, Colors.black, 0.35)!,
          ],
        ).createShader(shellBox),
    );
    // The finger lift sticks out on the side away from the record.
    var liftOut = Offset(-headAxis.dy, headAxis.dx);
    if ((headCenter + liftOut - center).distance < (headCenter - liftOut - center).distance) liftOut = -liftOut;
    final liftFrom = headCenter + headAxis * 2.5;
    canvas.drawLine(
      liftFrom + _cast(tipHeight) * 0.5,
      liftFrom + liftOut * 6 + _cast(tipHeight) * 0.5,
      _shadow(0.4, 0.8)..strokeWidth = 1.2,
    );
    canvas.drawLine(
      liftFrom,
      liftFrom + liftOut * 6,
      Paint()
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round
        ..color = tubeMid,
    );
    // The stylus.
    canvas.drawCircle(headCenter + headAxis * 4.2, 0.8, Paint()..color = Colors.white);

    // 7. The gimbal on top of the pivot: a turned ring and a domed cap.
    canvas.drawCircle(pivot + _cast(1.5), 7.6, _shadow(0.55, 1.2));
    canvas.drawCircle(pivot, 7.6, _dome(pivot, 7.6, _fitHi, _fitMid, _fitLo));
    canvas.drawCircle(pivot, 7.2, _bevel(pivot, 7.6, width: 0.9, lit: 0.8, dark: 0.5));
    canvas.drawCircle(pivot, 4.2, _dome(pivot, 4.2, Color.lerp(tubeHi, Colors.white, 0.3)!, tubeMid, tubeLo));
    canvas.drawCircle(pivot + const Offset(-1.4, -1.5), 0.9, Paint()..color = Colors.white.withValues(alpha: 0.75));
  }

  void _paintRestPost(Canvas canvas, Offset p) {
    // The post: a turned pillar standing on the plinth.
    canvas.drawCircle(p + _cast(4.0), 5.2, _shadow(0.55, 1.8));
    canvas.drawCircle(p, 5.2, _dome(p, 5.2, _metalHi, _metalMid, _metalLo));
    canvas.drawCircle(p, 4.9, _bevel(p, 5.2, width: 0.7, lit: 0.8, dark: 0.5));
    // The rubber U-clip on top, open towards the pivot: the arm drops between its prongs.
    final clip = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p + const Offset(-3.4, -0.6), width: 2.4, height: 7.2), const Radius.circular(1.1)))
      ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p + const Offset(3.4, -0.6), width: 2.4, height: 7.2), const Radius.circular(1.1)))
      ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p + const Offset(0, 2.4), width: 9.2, height: 2.4), const Radius.circular(1.1)));
    canvas.drawPath(clip.shift(_cast(1.4)), _shadow(0.6, 0.7));
    final clipBox = Rect.fromCenter(center: p, width: 10, height: 8);
    canvas.drawPath(
      clip,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF4A4D53), Color(0xFF1C1D20), Color(0xFF0E0F11)]
              : const [Color(0xFF5C5F66), Color(0xFF26282C), Color(0xFF141517)],
        ).createShader(clipBox),
    );
  }

  void _paintScrew(Canvas canvas, Offset p, double r, double slotAngle) {
    canvas.drawCircle(p + const Offset(0.2, 0.5), r, _shadow(0.5, 0.4));
    canvas.drawCircle(p, r, _dome(p, r, _metalHi, _metalMid, _metalLo));
    final slot = Offset(math.cos(slotAngle), math.sin(slotAngle)) * (r * 0.8);
    canvas.drawLine(
      p - slot,
      p + slot,
      Paint()
        ..strokeWidth = 0.45
        ..color = Colors.black.withValues(alpha: 0.6),
    );
  }

  /// A rectangle of [length] x [width] centred on [c], turned to [angle], with rounded corners.
  static Path _box(Offset c, double angle, double length, double width, double corner) {
    final m = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..rotateZ(angle);
    return (Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: length, height: width),
            Radius.circular(corner),
          )))
        .transform(m.storage);
  }

  static Path _headshell(Offset c, double angle) => _box(c, angle, 12.5, 7.0, 1.5);

  /// The counterweight: a short drum on the arm's axis.
  static Path _weight(Offset c, Offset dir) => _box(c, math.atan2(dir.dy, dir.dx), 9, 11, 2.2);

  @override
  bool shouldRepaint(covariant VinylDeckPainter oldDelegate) {
    final spins = layer == VinylDeckLayer.all || layer == VinylDeckLayer.disc;
    return oldDelegate.layer != layer ||
        (spins && oldDelegate.rotationAngle != rotationAngle) ||
        oldDelegate.needleOnRecord != needleOnRecord ||
        oldDelegate.armProgress != armProgress ||
        oldDelegate.labelColor != labelColor ||
        oldDelegate.isDark != isDark ||
        !listEquals(oldDelegate.tonearmGradient, tonearmGradient) ||
        oldDelegate.armPivotBorderColor != armPivotBorderColor;
  }
}
