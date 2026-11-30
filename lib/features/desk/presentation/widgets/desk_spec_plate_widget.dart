import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/material_chassis_box.dart' show slabEdge;
import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/sound_effect.dart';
import '../../../../core/haptics/haptic_service.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../../settings/presentation/takt_settings_sheet.dart';
import 'desk_telemetry_dialog.dart';

/// Industrial spec plate anchoring the lower desk canvas.
///
/// Features debossed brushed aluminum / slate aesthetics, corner rivet accents,
/// Germanic manufacturer metadata stamp, an analog daily focus tally
/// accompanied by a 4-micro-LED quadrant progress meter. Tapping the plate
/// opens the modal dot-matrix telemetry audit log receipt slip without
/// vertically expanding or shifting the stationary desk canvas layout.
class DeskSpecPlateWidget extends ConsumerWidget {
  const DeskSpecPlateWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    final isDark = themeState.isDarkMode;
    final statsAsync = ref.watch(todayFocusStatsProvider);
    final stats = statsAsync.valueOrNull ?? const TodayFocusStats(completedCount: 0, totalMinutes: 0);

    final completedCount = stats.completedCount;
    final goal = ref.watch(deskPreferencesControllerProvider.select((p) => p.dailyGoalCycles));
    // The 4 LEDs are quarters of the daily goal; all lit once the goal is met.
    final activeLeds = goal <= 0 ? 0 : ((completedCount.clamp(0, goal) * 4) / goal).floor();

    final plateLuminance = (themeState.edition.plateGradientLight[0].computeLuminance() +
            themeState.edition.plateGradientLight.last.computeLuminance()) /
        2;
    final isDarkPlate = isDark || plateLuminance < 0.45;

    final primaryTextColor = isDarkPlate ? TaktColors.warmBone : TaktColors.chassisObsidian;
    final secondaryTextColor = isDarkPlate
        ? TaktColors.warmBone.withValues(alpha: 0.70)
        : const Color(0xFF2D3139);

    final borderColor = isDark ? themeState.edition.darkBorder : themeState.edition.lightBorder;
    final rivetColor = isDark ? themeState.edition.rivetDark : themeState.edition.rivetLight;

    final plateContainer = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7.0),
        border: Border.all(color: borderColor, width: 1.0),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? themeState.edition.plateGradientDark
              : themeState.edition.plateGradientLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            offset: const Offset(0, 2),
            blurRadius: 4.0,
          ),
          ...slabEdge(
            (isDark ? themeState.edition.plateGradientDark : themeState.edition.plateGradientLight).last,
            dark: isDarkPlate,
            thickness: 2.5,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('desk_spec_plate_surface'),
          borderRadius: BorderRadius.circular(7.0),
          onTap: () {
            ref.read(audioServiceProvider).play(SoundEffect.dialClick);
            HapticService.selectionClick();
            DeskTelemetryDialog.show(context);
          },
          child: Stack(
            children: [
              // Corner mechanical rivets
              Positioned(top: 4, left: 4, child: _RivetDot(color: rivetColor, isDark: isDarkPlate)),
              Positioned(top: 4, right: 4, child: _RivetDot(color: rivetColor, isDark: isDarkPlate)),
              Positioned(bottom: 4, left: 4, child: _RivetDot(color: rivetColor, isDark: isDarkPlate)),
              Positioned(bottom: 4, right: 4, child: _RivetDot(color: rivetColor, isDark: isDarkPlate)),

              // Main Plate Content
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left Column: Manufacturer Stamp
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              themeState.edition.title,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9.0,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: primaryTextColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              themeState.edition.yearLabel,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 7.8,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 1),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${themeState.edition.subtitle} · STEREO 44.1kHz',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 7.0,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.4,
                                color: secondaryTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Right Column: Daily Focus Tally & Quadrant LEDs. Its own tap target
                    // opens the daily goal sheet; the rest of the plate opens the log.
                    InkWell(
                      key: const ValueKey('desk_spec_plate_goal'),
                      borderRadius: BorderRadius.circular(4),
                      onTap: () {
                        ref.read(audioServiceProvider).play(SoundEffect.dialClick);
                        showDailyGoalSheet(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 4 Micro-LED indicators
                        Row(
                          key: const ValueKey('spec_plate_led_row'),
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(4, (i) {
                            final isLit = i < activeLeds;
                            return Container(
                              key: ValueKey('spec_plate_led_$i'),
                              margin: EdgeInsets.only(left: i == 0 ? 0 : 3.5),
                              width: 5.5,
                              height: 5.5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isLit
                                    ? themeState.filamentColor
                                    : TaktColors.basaltSlate,
                                border: Border.all(
                                  color: isLit
                                      ? const Color(0xFFFFD59E)
                                      : TaktColors.chassisObsidian,
                                  width: 0.8,
                                ),
                                boxShadow: isLit
                                    ? [
                                        BoxShadow(
                                          color: themeState.filamentColor.withValues(alpha: 0.8),
                                          blurRadius: 4.0,
                                          spreadRadius: 1.0,
                                        ),
                                      ]
                                    : null,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            'TODAY: ${stats.completedCount} / $goal CYCLES',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: primaryTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            stats.streakDays > 0
                                ? '${stats.totalMinutes} MIN FOCUSED · ${stats.streakDays}D STREAK'
                                : '${stats.totalMinutes} MIN FOCUSED',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 7.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                              color: secondaryTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: plateContainer,
      ),
    );
  }
}

class _RivetDot extends StatelessWidget {
  final Color color;
  final bool isDark;

  const _RivetDot({required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3.5,
      height: 3.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33FFFFFF) : const Color(0x66FFFFFF),
            offset: const Offset(0.5, 0.5),
            blurRadius: 0.5,
          ),
        ],
      ),
    );
  }
}
