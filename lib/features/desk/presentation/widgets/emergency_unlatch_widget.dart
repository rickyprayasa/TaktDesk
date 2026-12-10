import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:takt_desk/app/theme/takt_colors.dart';
import 'package:takt_desk/app/theme/takt_typography.dart';
import 'package:takt_desk/app/theme/theme_controller.dart';
import 'package:takt_desk/app/theme/widgets/hardware_key.dart';
import 'package:takt_desk/core/audio/audio_service.dart';
import 'package:takt_desk/core/audio/sound_effect.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/core/haptics/haptic_service.dart';

class EmergencyUnlatchWidget extends ConsumerStatefulWidget {
  const EmergencyUnlatchWidget({super.key});

  @override
  ConsumerState<EmergencyUnlatchWidget> createState() => _EmergencyUnlatchWidgetState();
}

class _EmergencyUnlatchWidgetState extends ConsumerState<EmergencyUnlatchWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;
  int _lastTickSecond = 0;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _holdController.addListener(() {
      if (!mounted) return;
      final progress = _holdController.value;
      ref.read(focusLockProvider.notifier).updateHoldProgress(progress);

      final currentTick = (progress * 10).floor();
      if (currentTick != _lastTickSecond && currentTick > 0 && currentTick < 10) {
        _lastTickSecond = currentTick;
        HapticService.lightClick();
      }
    });

    _holdController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _isCompleted = true;
        ref.read(audioServiceProvider).play(SoundEffect.switchClick);
        HapticService.heavyClick();
        ref.read(focusLockProvider.notifier).completeUnlock();
        _holdController.reset();
      }
    });
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent _) {
    _isCompleted = false;
    _lastTickSecond = 0;
    _holdController.forward();
  }

  void _onPointerUpOrCancel(PointerEvent _) {
    if (!_isCompleted && (_holdController.isAnimating || _holdController.value < 1.0)) {
      _holdController.reset();
      if (mounted) {
        ref.read(focusLockProvider.notifier).cancelHold();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final focusState = ref.watch(focusLockProvider);
    if (!focusState.isLocked) {
      return const SizedBox.shrink();
    }

    final themeState = ref.watch(chassisThemeProvider);
    final dark = themeState.hasDarkChassis;
    final cap = HardwareCapStyle.fromChassis(themeState);

    // A release bar sunk in a bed milled into the console, knurled grips at both ends. Holding it presses it down;
    // the time held runs along a light pipe in the bar, the only thing that lights up.
    return AnimatedBuilder(
      animation: _holdController,
      builder: (context, _) {
        final progress = _holdController.value;
        final holding = progress > 0.0;
        const travel = 3.0;
        final sink = holding ? 2.2 : 0.0;
        final ink = themeState.chassisTextColor.withValues(alpha: holding ? 0.95 : 0.8);
        final warning = dark ? TaktColors.mutedOchre : const Color(0xFFBF5700);

        final bar = Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                holding ? Color.lerp(cap.top, Colors.black, dark ? 0.06 : 0.035)! : cap.top,
                holding ? Color.lerp(cap.bottom, Colors.black, dark ? 0.05 : 0.03)! : cap.bottom,
              ],
            ),
            border: Border.all(color: cap.edge, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: dark ? 0.07 : 0.7),
                offset: const Offset(0, -0.6),
                spreadRadius: -0.2,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
          child: Row(
            children: [
              _KnurlGrip(dark: dark, cap: cap),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Scales down in a narrow console pane (landscape with the timer running), never overflows.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.power_settings_new_rounded, size: 12.5, color: warning),
                            const SizedBox(width: 7),
                            Text(
                              holding ? 'HOLDING... ${(5 - (progress * 5)).toStringAsFixed(1)}s' : 'HOLD 5s TO UNLATCH',
                              style: TaktTypography.labelSmall.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                fontSize: 9.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      _LightPipe(progress: progress, dark: dark, cap: cap),
                    ],
                  ),
                ),
              ),
              _KnurlGrip(dark: dark, cap: cap),
            ],
          ),
        );

        return Semantics(
          button: true,
          label: holding
              ? 'Emergency unlatch, holding ${(5 - (progress * 5)).toStringAsFixed(1)} seconds remaining'
              : 'Emergency unlatch, hold 5 seconds to unlock',
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerUp: _onPointerUpOrCancel,
            onPointerCancel: _onPointerUpOrCancel,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  // The bed the bar sits in.
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  height: 50,
                  padding: const EdgeInsets.fromLTRB(5, 5, 5, 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(themeState.canvasColor, Colors.black, dark ? 0.5 : 0.2)!,
                        Color.lerp(themeState.canvasColor, Colors.black, dark ? 0.3 : 0.08)!,
                      ],
                    ),
                    border: Border.all(color: themeState.borderColor, width: 0.8),
                    boxShadow: [
                      BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.06 : 0.6), offset: const Offset(0, 0.8)),
                    ],
                  ),
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 90),
                    curve: Curves.easeOut,
                    padding: EdgeInsets.only(top: sink),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOut,
                      // The bar's front face under it, shortening as it is pressed into the bed.
                      padding: EdgeInsets.only(bottom: travel - sink),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: cap.skirt,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: (dark ? 0.45 : 0.18) * (holding ? 0.5 : 1)),
                            offset: Offset(0, holding ? 0.6 : 1.5),
                            blurRadius: holding ? 1.2 : 2.5,
                          ),
                        ],
                      ),
                      child: bar,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A knurled grip pad at the end of the release bar: fine ridges cut into a shallow recess.
class _KnurlGrip extends StatelessWidget {
  final bool dark;
  final HardwareCapStyle cap;

  const _KnurlGrip({required this.dark, required this.cap});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 22, height: double.infinity, child: CustomPaint(painter: _KnurlPainter(dark: dark, cap: cap)));
}

class _KnurlPainter extends CustomPainter {
  final bool dark;
  final HardwareCapStyle cap;

  _KnurlPainter({required this.dark, required this.cap});

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3));
    canvas.drawRRect(r, Paint()..color = Color.lerp(cap.bottom, Colors.black, dark ? 0.35 : 0.15)!);
    canvas.save();
    canvas.clipRRect(r);
    final shade = Paint()
      ..strokeWidth = 1.2
      ..color = Colors.black.withValues(alpha: dark ? 0.5 : 0.25);
    final lit = Paint()
      ..strokeWidth = 0.7
      ..color = Colors.white.withValues(alpha: dark ? 0.14 : 0.55);
    for (var x = 2.5; x < size.width - 1; x += 3.2) {
      canvas.drawLine(Offset(x + 0.8, 1.5), Offset(x + 0.8, size.height - 1.5), shade);
      canvas.drawLine(Offset(x, 1.5), Offset(x, size.height - 1.5), lit);
    }
    // the recess: shadow under its top edge
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: dark ? 0.35 : 0.15), Colors.transparent],
          stops: const [0, 0.35],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_KnurlPainter old) => old.dark != dark || old.cap.bottom != cap.bottom;
}

/// The light pipe set into the bar: dark glass at rest, filling with amber light from the left as the bar is held.
class _LightPipe extends StatelessWidget {
  final double progress;
  final bool dark;
  final HardwareCapStyle cap;

  const _LightPipe({required this.progress, required this.dark, required this.cap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: Color.lerp(cap.bottom, Colors.black, dark ? 0.55 : 0.35),
        boxShadow: [
          BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.06 : 0.5), offset: const Offset(0, 0.6)),
        ],
      ),
      alignment: Alignment.centerLeft,
      child: progress <= 0
          ? null
          : FractionallySizedBox(
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      TaktColors.filamentAmber.withValues(alpha: 0.75),
                      Color.lerp(TaktColors.filamentAmber, Colors.white, 0.45)!,
                    ],
                  ),
                  boxShadow: [BoxShadow(color: TaktColors.filamentAmber.withValues(alpha: 0.7), blurRadius: 5)],
                ),
              ),
            ),
    );
  }
}
