import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../timer/presentation/chrono_dial_controller.dart';

/// The status lamp beside the ZYKL wordmark shows the timer and nothing else: dark while it stands by or is paused,
/// filament amber breathing while a focus session runs, patina green breathing while a break runs (the dial, the
/// split-flap and the profile LEDs use the same two colours). The same in every theme; Monastic Lockdown has its own
/// pilot lamp on the MONASTIC key. It is the same glass pilot lamp as the DARK switch's, at the same size, so it reads
/// at a glance (it was a 6 px dot). With "remove animations" on, it glows steady.
class TimerStatusLed extends ConsumerWidget {
  const TimerStatusLed({super.key, this.size = 13});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(chronoDialControllerProvider.select((s) => (s.isRunning, s.isBreak)));
    final darkChassis = ref.watch(chassisThemeProvider.select((t) => t.hasDarkChassis));
    final running = timer.$1;
    final color = timer.$2 ? TaktColors.patinaOlive : TaktColors.filamentAmber;
    final label = running ? (timer.$2 ? 'Break running' : 'Focus running') : 'Timer on standby';
    final still = MediaQuery.maybeDisableAnimationsOf(context) == true;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(right: 9),
        child: RepaintBoundary(
          // The unlit lamp, with the lit one over it: only the lens and its glow breathe, the bezel stays.
          child: Stack(
            clipBehavior: Clip.none, // the lit lamp's glow spills past its bezel
            children: [
              HardwarePilotLamp(on: false, isDark: darkChassis, size: size),
              AnimatedOpacity(
                key: const ValueKey('desk_status_led_lit'),
                opacity: running ? 1.0 : 0.0,
                duration: still ? Duration.zero : const Duration(milliseconds: 300),
                child: _Breathing(
                  active: running && !still,
                  child: HardwarePilotLamp(
                    key: const ValueKey('desk_status_led'),
                    on: true,
                    isDark: darkChassis,
                    color: color,
                    size: size,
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

/// A slow breath: full glow to [_low] and back, [_half] each way (one breath every 3 s, close to a resting breath).
/// Stops at full glow, so the next start never begins half dimmed.
class _Breathing extends StatefulWidget {
  const _Breathing({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing> with SingleTickerProviderStateMixin {
  static const _half = Duration(milliseconds: 1500);
  static const _low = 0.3;

  late final AnimationController _breath = AnimationController(vsync: this, duration: _half);
  late final Animation<double> _opacity =
      Tween<double>(begin: 1.0, end: _low).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    if (widget.active) _breath.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_Breathing old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (widget.active) {
      _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 0.0;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        key: const ValueKey('desk_status_led_breath'),
        opacity: _opacity,
        child: widget.child,
      );
}
