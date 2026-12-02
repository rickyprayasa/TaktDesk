import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/hardware_edition.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/sound_effect.dart';
import '../../../../core/haptics/haptic_service.dart';
import '../../desk/presentation/desk_canvas_screen.dart';
import '../../timer/presentation/chrono_dial_painter.dart';
import '../../timer/presentation/widgets/crown_push_button.dart';
import '../../timer/presentation/widgets/mechanical_flip_digit.dart';
import '../../desk/presentation/desk_clock_host.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import '../../settings/presentation/settings_controller.dart';

/// 4.2 s cinematic boot of the instrument (owner asked for a calmer opening
/// than the original 1.8 s). Tap anywhere to skip.
///
///      0 –  700 ms  the chassis warms up in the edition's filament colour
///    250 – 1500 ms  light sweeps across the bezel
///    400 – 1700 ms  face fades in, ticks draw in clockwise
///   1100 – 2900 ms  needle winds one full turn and seats on 25 with a spring overshoot;
///                   escapement ticks at 3/6/9/12, a "clack" when it seats
///   2500 – 3300 ms  "ZYKL" tightens (letter-spacing 10 -> 6), then
///   2900 – 3700 ms  "POMODORO FOCUS TIMER" and
///   3300 – 4000 ms  "QUIET TIME. PHYSICAL INTENT."
///   4000 – 4200 ms  hold, then a 900 ms pull-back into the desk
///
/// Doubles as the warm-up for saved preferences: it only hands over to the desk
/// once they are applied, so the finish, haptics and sound are already the
/// user's own. With system "remove animations" on it shows a static lockup.
class TaktOpeningScreen extends ConsumerStatefulWidget {
  final bool autoNavigate;
  final VoidCallback? onComplete;

  const TaktOpeningScreen({
    super.key,
    this.autoNavigate = true,
    this.onComplete,
  });

  @override
  ConsumerState<TaktOpeningScreen> createState() => _TaktOpeningScreenState();
}

/// Native splash colour (android/app/src/main/res/.../launch_background.xml),
/// so the hand-off from the system splash to Flutter is seamless.
const _splashColor = Color(0xFF121316);

const _totalMs = 4200.0;

/// Moment the needle seats on 25 (end of the wind-up).
const _seatMs = 2900.0;
Interval _at(double fromMs, double toMs, [Curve curve = Curves.linear]) =>
    Interval(fromMs / _totalMs, toMs / _totalMs, curve: curve);

/// Needle travel: one full turn plus 25 minutes (150°), overshooting by 9°.
const _seatTurns = 1 + 25 / 60;
const _overshootTurns = 9 / 360;

class _TaktOpeningScreenState extends ConsumerState<TaktOpeningScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _led;
  late final Animation<double> _bezelSweep;
  late final Animation<double> _face;
  late final Animation<double> _tickReveal;
  late final Animation<double> _needleTurns;
  late final Animation<double> _wordmark;
  late final Animation<double> _descriptor;
  late final Animation<double> _brandLine;
  late final Animation<double> _canvasTint;

  bool _hasNavigated = false;
  bool _prefsReady = false;
  bool _animationDone = false;
  bool _seated = false;
  int _lastQuarter = 0;
  Timer? _prefsTimeout;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

    _led = CurvedAnimation(parent: _controller, curve: _at(0, 700, Curves.easeInOut));
    _bezelSweep = CurvedAnimation(parent: _controller, curve: _at(250, 1500, Curves.easeInOutCubic));
    _face = CurvedAnimation(parent: _controller, curve: _at(400, 1700, Curves.easeOutCubic));
    _tickReveal = CurvedAnimation(parent: _controller, curve: _at(500, 1800, Curves.easeOutCubic));
    _needleTurns = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: _seatTurns + _overshootTurns).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 1450,
      ),
      TweenSequenceItem(
        tween: Tween(begin: _seatTurns + _overshootTurns, end: _seatTurns).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 350,
      ),
    ]).animate(CurvedAnimation(parent: _controller, curve: _at(1100, _seatMs)));
    _wordmark = CurvedAnimation(parent: _controller, curve: _at(2500, 3300, Curves.easeOutCubic));
    _descriptor = CurvedAnimation(parent: _controller, curve: _at(2900, 3700, Curves.easeOut));
    _brandLine = CurvedAnimation(parent: _controller, curve: _at(3300, 4000, Curves.easeOut));
    _canvasTint = CurvedAnimation(parent: _controller, curve: _at(0, 900, Curves.easeOut));

    _controller.addListener(_handleMechanics);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationDone = true;
        _maybeFinish();
      }
    });

    // Load saved preferences in parallel with the animation
    ref.read(deskPreferencesControllerProvider.notifier).ready.catchError((_) {}).whenComplete(() {
      if (!mounted) return;
      _prefsReady = true;
      _maybeFinish();
    });
    // Never hold the user on the opening because storage is slow
    _prefsTimeout = Timer(const Duration(milliseconds: 3000), () {
      _prefsReady = true;
      _maybeFinish();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Reduced motion: static lockup, short pause, no haptics
      _seated = true;
      _controller.value = 1.0;
      Future.delayed(const Duration(milliseconds: 600), () {
        _animationDone = true;
        _maybeFinish();
      });
    } else {
      _controller.forward();
    }
  }

  /// Escapement ticks as the needle passes 3/6/9/12 on its first turn, then a
  /// clack when it seats. Only once preferences are known, so a user who turned
  /// haptics or foley off never gets them here either.
  void _handleMechanics() {
    final turns = _needleTurns.value;
    final quarter = (turns * 4).floor().clamp(0, 4);
    if (quarter > _lastQuarter) {
      _lastQuarter = quarter;
      if (_prefsReady) HapticService.selectionClick();
    }
    if (!_seated && _controller.value >= _seatMs / _totalMs) {
      _seated = true;
      if (_prefsReady) {
        HapticService.mechanicalPress();
        ref.read(audioServiceProvider).playFoley(SoundEffect.dialClick);
      }
    }
  }

  void _maybeFinish() {
    if (_animationDone && _prefsReady) _finishAndNavigate();
  }

  void _finishAndNavigate() {
    if (_hasNavigated) return;
    _hasNavigated = true;
    _prefsTimeout?.cancel();

    widget.onComplete?.call();

    if (widget.autoNavigate && mounted) {
      // First run (read with the preferences this screen already waits for): the walkthrough before the desk.
      final onboarding = ref.read(deskPreferencesControllerProvider).needsOnboarding;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          // Reduce motion: cut straight to the desk instead of the 900 ms fade + scale.
          transitionDuration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          pageBuilder: (context, animation, secondaryAnimation) =>
              onboarding ? const OnboardingScreen() : const DeskClockHost(child: DeskCanvasScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeInOutCubic);
            // The desk settles in as if the camera pulls back from the dial
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween(begin: 1.06, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        ),
      );
    }
  }

  void _handleTapToSkip() {
    if (_prefsReady) HapticService.selectionClick();
    _controller.stop();
    _prefsReady = true; // skipping means "take me in now"
    _finishAndNavigate();
  }

  @override
  void dispose() {
    _prefsTimeout?.cancel();
    _controller.removeListener(_handleMechanics);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(chassisThemeProvider);
    final isDark = themeState.isDarkMode;
    final filament = themeState.filamentColor;
    final targetBg = isDark ? _splashColor : const Color(0xFFE5E2DA);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final bg = Color.lerp(_splashColor, targetBg, _canvasTint.value)!;
        return Scaffold(
          backgroundColor: bg,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTapToSkip,
            child: SafeArea(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 0.9,
                          colors: isDark
                              ? [
                                  Color.lerp(const Color(0xFF181A1E), filament, 0.04 * _led.value)!,
                                  _splashColor,
                                ]
                              : const [Color(0xFFEDE9E0), Color(0xFFDDD9CF)],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: 0.92 + 0.08 * _face.value,
                          child: Opacity(
                            opacity: _face.value,
                            child: SizedBox(
                              key: const ValueKey('opening_dial_canvas'),
                              width: 264,
                              height: 288, // the dial plus the crown standing above it
                              child: _OpeningDial(
                                theme: themeState,
                                needleTurns: _needleTurns.value,
                                tickReveal: _tickReveal.value,
                                bezelSweep: _bezelSweep.value,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildBrandLockup(isDark, filament),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 24,
                    child: Opacity(
                      opacity: _face.value,
                      child: Text(
                        '[ TAP ANYWHERE TO SKIP ]',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.0,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          // >= 4.5:1 against the canvas in both finishes
                          color: isDark ? TaktColors.warmBone.withValues(alpha: 0.62) : const Color(0xFF5E636C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBrandLockup(bool isDark, Color filament) {
    final w = _wordmark.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: w,
          child: Transform.translate(
            offset: Offset(0, 6 * (1 - w)),
            child: Text(
              'ZYKL',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 22.0,
                fontWeight: FontWeight.w900,
                letterSpacing: 10.0 - 4.0 * w,
                color: isDark ? TaktColors.warmBone : const Color(0xFF1E2126),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Opacity(
          opacity: _descriptor.value,
          child: Text(
            'POMODORO FOCUS TIMER',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.0,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
              color: filament,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Opacity(
          opacity: _brandLine.value,
          child: Text(
            'QUIET TIME. PHYSICAL INTENT.',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 7.8,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: isDark ? TaktColors.warmBone.withValues(alpha: 0.55) : const Color(0xFF5E636C),
            ),
          ),
        ),
      ],
    );
  }
}

/// The boot dial: the desk's own dial (same painters, same crown, same counter), so the hand-over to the desk shows
/// one instrument. The opening only adds its moves: ticks drawing in, a band of light round the bezel, the hand
/// winding a full turn to 25 (picked out in the filament colour), and the filament halo once the hand is live.
class _OpeningDial extends StatelessWidget {
  final ChassisThemeState theme;
  final double needleTurns;
  final double tickReveal;
  final double bezelSweep;

  const _OpeningDial({
    required this.theme,
    required this.needleTurns,
    required this.tickReveal,
    required this.bezelSweep,
  });

  @override
  Widget build(BuildContext context) {
    const dial = Size(264, 264);
    final dark = theme.isDarkMode;
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 24,
          child: SizedBox.fromSize(
            size: dial,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: ChronoDialPainter(
                    remainingSeconds: 25 * 60,
                    targetMinutes: 25,
                    isRunning: needleTurns > 0,
                    needleColor: theme.needleColor,
                    filamentColor: theme.filamentColor,
                    outerBezelGradient: theme.hardwareMetal,
                    innerBezelColor: theme.borderColor,
                    textureType: theme.textureType,
                    isDark: dark,
                    dialFaceColor: ChronoDialPainter.lightFaceFor(theme.edition.type),
                    darkDialFaceColor: theme.edition.darkDialFace,
                    drawHand: false,
                    tickReveal: tickReveal,
                    bezelSweep: bezelSweep,
                    accentMinute: 25,
                  ),
                ),
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, 40.0),
                    child: const MechanicalCounterDisplay(minutes: 25, seconds: 0, isDialInset: true),
                  ),
                ),
                CustomPaint(
                  painter: ChronoDialHandPainter(
                    // the hand's angle in minutes: a full turn is an hour
                    remainingSeconds: needleTurns * 3600,
                    needleColor: theme.needleColor,
                    hubCapColor: dark ? const Color(0xFF22252A) : const Color(0xFF2B2E34),
                    isDark: dark,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 6,
          child: IgnorePointer(
            child: CrownPushButton(
              isPressed: false,
              onTap: () {},
              gradientColors: theme.hardwareMetal,
              borderColor: theme.borderColor,
              stemColor: theme.moduleChassisColor,
            ),
          ),
        ),
      ],
    );
  }
}
