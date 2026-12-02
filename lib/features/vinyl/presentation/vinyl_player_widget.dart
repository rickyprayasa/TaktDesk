import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'vinyl_controller.dart';
import 'vinyl_deck_painter.dart';
import '../../../app/theme/takt_typography.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/widgets/hardware_key.dart';
import '../../../app/theme/widgets/hardware_parts.dart';
import '../../../app/theme/widgets/material_chassis_box.dart';
import '../../../app/theme/widgets/thumb_wheel.dart';
import 'widgets/vinyl_disc_drawer_widget.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/audio/sound_effect.dart';
import '../../../core/services/display_service.dart';

class VinylPlayerWidget extends ConsumerStatefulWidget {
  const VinylPlayerWidget({super.key});

  @override
  ConsumerState<VinylPlayerWidget> createState() => _VinylPlayerWidgetState();
}

class _VinylPlayerWidgetState extends ConsumerState<VinylPlayerWidget> with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final AnimationController _armController;
  late final Animation<double> _armAnimation;
  final ValueNotifier<double> _rotationNotifier = ValueNotifier<double>(0.0);
  Duration _lastElapsed = Duration.zero;

  /// The record level is always shown top right, above the wheel, where the thumb turning it never covers it
  /// (a WhatsApp user's request: the old readout on the status line sat under the thumb). While the wheel turns, and a
  /// moment after, it lights up.
  bool _adjusting = false;
  Timer? _levelTimer;

  void _onLevel(double v, {bool end = false}) {
    ref.read(deskPreferencesControllerProvider.notifier).setRecordLevel(v, persist: end);
    _levelTimer?.cancel();
    if (!_adjusting) setState(() => _adjusting = true);
    if (end) {
      _levelTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _adjusting = false);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // The painter eases each stage of the cue (lift, swing, lower) itself, so the controller runs linearly.
    _armController = AnimationController(
      vsync: this,
      duration: VinylController.armTravel,
    );
    _armAnimation = _armController;

    if (ref.read(vinylProvider).needleOnRecord) {
      _armController.value = 1.0;
    }

    _ticker = createTicker((elapsed) {
      if (!mounted) return;
      if (_lastElapsed != Duration.zero) {
        final delta = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
        const speed = 3.49; // ~33 1/3 RPM in rad/sec
        _rotationNotifier.value = (_rotationNotifier.value + delta * speed) % (2 * math.pi);
      }
      _lastElapsed = elapsed;
    });
  }

  /// System "remove animations" setting: the platter stays still (the tonearm
  /// and strobe still show the playing state) and no per-frame ticker runs.
  bool _reduceMotion = false;

  /// Desk clock has dimmed the screen: the platter rests (nobody is watching it spin, the ticker ran all night).
  bool _deskDimmed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncPlatter(ref.read(vinylProvider).needleOnRecord);
  }

  void _syncPlatter(bool needleOnRecord) {
    final shouldSpin = needleOnRecord && !_reduceMotion && !_deskDimmed;
    if (shouldSpin && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!shouldSpin && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _levelTimer?.cancel();
    _ticker.dispose();
    _armController.dispose();
    _rotationNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(deskClockDimmedProvider, (_, dimmed) {
      _deskDimmed = dimmed;
      _syncPlatter(ref.read(vinylProvider).needleOnRecord);
    });
    ref.listen<bool>(
      vinylProvider.select((s) => s.needleOnRecord),
      (previous, needleOnRecord) {
        if (needleOnRecord) {
          _armController.forward();
        } else {
          _armController.reverse();
        }
        _syncPlatter(needleOnRecord);
      },
    );

    final state = ref.watch(vinylProvider);
    final controller = ref.read(vinylProvider.notifier);
    final themeState = ref.watch(chassisThemeProvider);

    return MaterialChassisBox(
      key: const ValueKey('vinyl_player_deck_chassis'),
      rivetKeyPrefix: 'vinyl_rivet',
      width: 340,
      borderRadius: BorderRadius.circular(10),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Turntable Deck Top Banner
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'ZYKL TP-01',
                  style: TaktTypography.controlLabel.copyWith(
                    color: themeState.chassisTextColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HardwareLed(
                    lit: state.needleOnRecord,
                    isDark: themeState.isDarkMode,
                    color: themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFB45309),
                  ),
                  const SizedBox(width: 5),
                  // Padded to three digits so the lamp beside it never shifts between 95% and 100%.
                  Text(
                    'VOL ${(ref.watch(deskPreferencesControllerProvider.select((p) => p.recordLevel)) * 100).round().toString().padLeft(3)}%',
                    key: const ValueKey('vinyl_volume_readout'),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      fontWeight: _adjusting ? FontWeight.w800 : FontWeight.w600,
                      color: state.needleOnRecord || _adjusting
                          ? (themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFB45309))
                          : themeState.chassisMutedTextColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Interactive Turntable Platter and Tonearm
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 280 wide where there is room; on a narrower desk the deck gives way (it is drawn to its size), never
              // the level wheel beside it.
              Flexible(
                child: Semantics(
                button: true,
                label: state.needleOnRecord ? 'Lift tonearm' : 'Drop needle',
                child: GestureDetector(
                  onTap: () => controller.toggleNeedle(),
                  child: SizedBox(
                    width: 280,
                    height: 155,
                    // Three layers: the static deck is painted once, the record is painted once into its own
                    // layer and only rotated per frame (compositing, no repaint), the tonearm repaints while it moves.
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: VinylDeckPainter(
                              layer: VinylDeckLayer.base,
                              rotationAngle: 0,
                              needleOnRecord: state.needleOnRecord,
                              isDark: themeState.isDarkMode,
                            ),
                          ),
                        ),
                        RepaintBoundary(
                          child: ValueListenableBuilder<double>(
                            valueListenable: _rotationNotifier,
                            builder: (context, angle, disc) => Transform.rotate(
                              key: const ValueKey('vinyl_disc_spin'),
                              angle: angle,
                              // the record's centre: (0.44 w, 0.5 h) in the painter
                              alignment: const Alignment(-0.12, 0),
                              child: disc,
                            ),
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: VinylDeckPainter(
                                  layer: VinylDeckLayer.disc,
                                  rotationAngle: 0,
                                  needleOnRecord: state.needleOnRecord,
                                  // The record on the platter wears its own label, as its sleeve in the drawer.
                                  labelColor: state.currentTrack.labelColor,
                                  isDark: themeState.isDarkMode,
                                ),
                              ),
                            ),
                          ),
                        ),
                        RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _armAnimation,
                            builder: (context, _) => CustomPaint(
                              painter: VinylDeckPainter(
                                layer: VinylDeckLayer.arm,
                                rotationAngle: 0,
                                needleOnRecord: state.needleOnRecord,
                                armProgress: _armAnimation.value,
                                tonearmGradient: themeState.hardwareMetal,
                                armPivotBorderColor: themeState.borderColor,
                                isDark: themeState.isDarkMode,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ),
              const SizedBox(width: 4),
              // The record's own level, on the deck beside the tonearm: up for more. Set in a plate screwed to the
              // plinth, like the tonearm's base.
              Semantics(
                label: 'Record volume',
                child: SizedBox(
                  width: 29,
                  height: 155,
                  child: HardwareEscutcheon(
                    isDark: themeState.isDarkMode,
                    plate: themeState.plateGradient,
                    border: themeState.borderColor,
                    screwColor: themeState.rivetColor,
                    figure: HardwareCapStyle.fromChassis(themeState),
                    child: ThumbWheel(
                    key: const ValueKey('vinyl_record_level_wheel'),
                    axis: Axis.vertical,
                    height: 20,
                    pixelsPerStep: 14,
                    value: ref.watch(deskPreferencesControllerProvider.select((p) => p.recordLevel)),
                    isDark: themeState.isDarkMode,
                    // Same material and edge as the tonearm beside it, in every edition.
                    surface: themeState.plateGradient,
                    borderColor: themeState.borderColor,
                    onChanged: _onLevel,
                    onChangeEnd: (v) => _onLevel(v, end: true),
                    onDetent: () => ref.read(audioServiceProvider).play(SoundEffect.wheelDetent),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Track Name and Status Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  state.currentTrack.name.toUpperCase(),
                  style: TaktTypography.controlLabel.copyWith(
                    fontSize: 10,
                    color: state.needleOnRecord
                        ? (themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFB45309))
                        : themeState.chassisTextColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                state.needleOnRecord ? '33 RPM // ON' : '33 RPM // STANDBY',
                key: const ValueKey('vinyl_status_readout'),
                style: TaktTypography.controlLabel.copyWith(
                  fontSize: 9,
                  color: state.needleOnRecord
                      ? (themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFB45309))
                      : themeState.chassisMutedTextColor,
                ),
              ),
            ],
          ),
          // Slide-Out Archival Disc Drawer
          const VinylDiscDrawerWidget(),
        ],
      ),
    );
  }
}
