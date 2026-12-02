import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../app/theme/takt_colors.dart';

/// An interactive 3D mechanical push-button crown modeled after classic Braun stopwatches.
///
/// Features 3 distinct physical positions:
/// - Position 0 (Normal / Flush): Sits flush against dial socket at top 12.0, collar height 4px.
/// - Position 1 (Start / Pressed): Depressed 4px into collar at top 16.0 when timer is running.
/// - Position 2 (Pulled Out): Crown cap elevates upward by 8px to top 4.0 with [Curves.easeOutBack] (160ms),
///   revealing an 8px polished metallic stem shaft.
///
/// Supports vertical drag gesture detection:
/// - Dragging up (dy < -8) invokes [onPullOut].
/// - Dragging down (dy > 8) invokes [onPushIn].
/// - Tapping invokes [onTap].
class CrownPushButton extends StatefulWidget {
  final bool isPressed;
  final bool isPulledOut;
  final VoidCallback onTap;
  final VoidCallback? onPullOut;
  final VoidCallback? onPushIn;
  final List<Color>? gradientColors;
  final Color? borderColor;
  final Color? stemColor;

  const CrownPushButton({
    super.key,
    required this.isPressed,
    this.isPulledOut = false,
    required this.onTap,
    this.onPullOut,
    this.onPushIn,
    this.gradientColors,
    this.borderColor,
    this.stemColor,
  }) : assert(!(isPressed && isPulledOut),
            'Crown cannot be simultaneously pressed and pulled out');

  @override
  State<CrownPushButton> createState() => _CrownPushButtonState();
}

class _CrownPushButtonState extends State<CrownPushButton>
    with TickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _pressAnimation;

  late final AnimationController _pullController;
  late final Animation<double> _pullAnimation;

  double _dragOffsetY = 0.0;
  bool _dragTriggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduce motion: the crown jumps between its rest / pressed / pulled positions.
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _pressController.duration = reduce ? Duration.zero : const Duration(milliseconds: 140);
    _pullController.duration = reduce ? Duration.zero : const Duration(milliseconds: 160);
  }

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _pressAnimation = Tween<double>(begin: 0.0, end: 4.0).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );

    if (widget.isPressed) {
      _pressController.value = 1.0;
    }

    _pullController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _pullAnimation = Tween<double>(begin: 0.0, end: -8.0).animate(
      CurvedAnimation(
        parent: _pullController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    if (widget.isPulledOut) {
      _pullController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant CrownPushButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPressed != oldWidget.isPressed) {
      if (widget.isPressed) {
        _pressController.forward();
      } else {
        _pressController.reverse();
      }
    }
    if (widget.isPulledOut != oldWidget.isPulledOut) {
      if (widget.isPulledOut) {
        _pullController.forward();
      } else {
        _pullController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _pressController.dispose();
    _pullController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _pressController.forward().then((_) {
      if (mounted && !widget.isPressed) {
        _pressController.reverse();
      }
    });
    widget.onTap();
  }

  void _handleDragStart(DragStartDetails details) {
    _dragOffsetY = 0.0;
    _dragTriggered = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    _dragOffsetY += details.delta.dy;
    if (!_dragTriggered) {
      if (_dragOffsetY < -8.0) {
        _dragTriggered = true;
        widget.onPullOut?.call();
      } else if (_dragOffsetY > 8.0) {
        _dragTriggered = true;
        widget.onPushIn?.call();
      }
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_dragTriggered && details.primaryVelocity != null) {
      if (details.primaryVelocity! < -200) {
        _dragTriggered = true;
        widget.onPullOut?.call();
      } else if (details.primaryVelocity! > 200) {
        _dragTriggered = true;
        widget.onPushIn?.call();
      }
    }
  }

  void _handleDragCancel() {
    _dragOffsetY = 0.0;
    _dragTriggered = false;
  }

  @override
  Widget build(BuildContext context) {
    // Light finishes (bone, cream, steel) need darker detailing, otherwise the
    // pale crown dissolves into the canvas and reads as floating.
    final isLightFinish =
        (widget.gradientColors?.first.computeLuminance() ?? 0.0) > 0.4;
    final stem = widget.stemColor ?? const Color(0xFF181A1D);
    final collarTop = Color.lerp(stem, Colors.black, isLightFinish ? 0.30 : 0.10)!;
    final collarBottom = Color.lerp(stem, Colors.black, isLightFinish ? 0.55 : 0.35)!;

    return Semantics(
      button: true,
      label: 'Crown button',
      hint: widget.isPressed ? 'Pause timer' : 'Start timer',
      onTap: _handleTap,
      child: GestureDetector(
        onTap: _handleTap,
        onVerticalDragStart: _handleDragStart,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        onVerticalDragCancel: _handleDragCancel,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 36,
          height: 28,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // Contact shadow where the collar enters the bezel socket. The
              // dial seats the collar ~2 px into the bezel (chrono_dial_widget),
              // so the crown reads as mounted, not hovering.
              Positioned(
                bottom: -3,
                child: IgnorePointer(
                  child: Container(
                    key: const Key('crown_socket_shadow'),
                    width: 26,
                    height: 7,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          Colors.black.withValues(alpha: isLightFinish ? 0.22 : 0.35),
                          Colors.black.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Stem Collar (stationary on bezel socket)
              Positioned(
                bottom: 0,
                child: Container(
                  key: const Key('crown_stem_collar'),
                  width: 16,
                  height: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [collarTop, collarBottom],
                    ),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(1)),
                  ),
                ),
              ),
              // Polished Metallic Stem Shaft (revealed when pulled out)
              Positioned(
                bottom: 4,
                child: Container(
                  key: const Key('crown_stem_shaft'),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0xFF7A7E85),
                        Color(0xFFE5E8EC),
                        Color(0xFFA0A5AC),
                        Color(0xFF5A5E65),
                      ],
                    ),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(1)),
                    border: Border.all(
                      color: const Color(0xFF40454D),
                      width: 0.5,
                    ),
                  ),
                ),
              ),
              // Crown Cap with ribbed knurling lines (elevates when pulled out, depresses when pressed)
              AnimatedBuilder(
                animation: Listenable.merge([_pressAnimation, _pullAnimation]),
                builder: (context, child) {
                  return Positioned(
                    top: 12.0 + _pressAnimation.value + _pullAnimation.value,
                    child: child!,
                  );
                },
                child: Container(
                  key: const Key('crown_cap'),
                  width: 32,
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4), bottom: Radius.circular(1.5)),
                    boxShadow: [
                      BoxShadow(
                        color: isLightFinish ? const Color(0x44000000) : const Color(0x55000000),
                        offset: const Offset(1, 2),
                        blurRadius: isLightFinish ? 2.5 : 2.0,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: CrownDrumPainter(
                      metal: widget.gradientColors ??
                          const [Color(0xFF424750), Color(0xFF2A2D33), Color(0xFF1E2125)],
                      edge: widget.borderColor ?? TaktColors.slateBorder,
                      lightFinish: isLightFinish,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The crown's drum, seen from the side as it stands up from the case: a turned metal cylinder lit from the left,
/// knurled with ridges that crowd together towards its sides as the surface turns away, its end catching the light.
/// Shared by the desk's crown and the opening's.
class CrownDrumPainter extends CustomPainter {
  /// The edition's plate metal, light to dark.
  final List<Color> metal;
  final Color edge;
  final bool lightFinish;

  const CrownDrumPainter({required this.metal, required this.edge, required this.lightFinish});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final body = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
      bottomLeft: const Radius.circular(1.5),
      bottomRight: const Radius.circular(1.5),
    );
    final hi = Color.lerp(metal.first, Colors.white, lightFinish ? 0.55 : 0.4)!;
    final mid = Color.lerp(metal.first, metal.last, 0.35)!;
    final lo = Color.lerp(metal.last, Colors.black, lightFinish ? 0.35 : 0.5)!;

    canvas.save();
    canvas.clipRRect(body);
    // The cylinder: a bright band left of centre, falling off where the surface turns away.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [lo, hi, mid, lo],
          stops: const [0.0, 0.3, 0.62, 1.0],
        ).createShader(rect),
    );
    // Knurling: each ridge lit on its left, shaded on its right.
    const ridges = 13;
    for (var i = 0; i < ridges; i++) {
      final t = (i + 0.5) / ridges * 2 - 1;
      final x = rect.center.dx + math.sin(t * math.pi / 2) * (size.width / 2 - 1.2);
      final facing = math.cos(t * math.pi / 2);
      canvas.drawLine(
        Offset(x + 0.5, 1.6),
        Offset(x + 0.5, size.height - 1.2),
        Paint()
          ..strokeWidth = 0.6 + 0.5 * facing
          ..color = Colors.black.withValues(alpha: (lightFinish ? 0.28 : 0.45) * (0.5 + 0.5 * facing)),
      );
      canvas.drawLine(
        Offset(x - 0.4, 1.6),
        Offset(x - 0.4, size.height - 1.2),
        Paint()
          ..strokeWidth = 0.4
          ..color = Colors.white.withValues(alpha: (lightFinish ? 0.5 : 0.18) * facing),
      );
    }
    // The end of the drum catches the light along its top; its foot is in the stem's shadow.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: lightFinish ? 0.45 : 0.18),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: lightFinish ? 0.2 : 0.35),
          ],
          stops: const [0.0, 0.18, 0.72, 1.0],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawRRect(
      body.deflate(0.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(CrownDrumPainter old) =>
      old.lightFinish != lightFinish || old.edge != edge || !_same(old.metal, metal);

  static bool _same(List<Color> a, List<Color> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
