import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../core/audio/sound_effect.dart';
import '../../../../core/haptics/haptic_service.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../domain/focus_analytics_models.dart';
import '../focus_analytics_controller.dart';
import '../../../settings/presentation/widgets/studio_pro_dialog.dart';
import 'focus_bar_chart_widget.dart';
import 'focus_year_heatmap.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../../app/theme/widgets/hardware_well.dart';
import '../../../../core/audio/hardware_sound.dart';

/// Modal dialog presenting Dieter Rams modernist focus analytics & reports.
class FocusAnalyticsDialog extends ConsumerWidget {
  const FocusAnalyticsDialog({super.key});

  static Future<void> show(BuildContext context) {
    // Slip titles may have changed (renamed, deleted) since the last session was recorded.
    ProviderScope.containerOf(context, listen: false)
        .read(focusAnalyticsControllerProvider.notifier)
        .reloadSlipTitles();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.70),
      barrierDismissible: true,
      builder: (ctx) => const FocusAnalyticsDialog(),
    );
  }

  String _formatTotalTime(int totalMinutes) {
    if (totalMinutes <= 0) return '0 MIN';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
    if (hours > 0) return '${hours}h';
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    final isDark = themeState.isDarkMode;
    final state = ref.watch(focusAnalyticsControllerProvider);
    final notifier = ref.read(focusAnalyticsControllerProvider.notifier);
    final dailyGoal = ref.watch(deskPreferencesControllerProvider.select((p) => p.dailyGoalCycles));
    final isPro = ref.watch(deskPreferencesControllerProvider.select((p) => p.isProSimulated));

    final bgColor = isDark ? TaktColors.basaltSlate : const Color(0xFFEDEAE2);
    final panelBg = isDark ? const Color(0xFF16191D) : const Color(0xFFE2DFD6);
    final borderColor = isDark ? TaktColors.slateBorder : TaktColors.lightChassisBorder;
    final primaryTextColor = isDark ? TaktColors.warmBone : const Color(0xFF141618);
    final secondaryTextColor = isDark ? const Color(0xFF9E9B93) : const Color(0xFF2D3139);

    return Dialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
        side: BorderSide(color: borderColor, width: 1.0),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'FOCUS ANALYTICS',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: primaryTextColor,
                    ),
                  ),
                  HardwareRoundButton(
                    key: const ValueKey('focus_analytics_close_btn'),
                    icon: Icons.close,
                    size: 28,
                    isDark: isDark,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Period selector: radio keys in a bed, only the chosen one's lamp lit (DAY / WEEK / MONTH / YEAR)
              Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: HardwareWell.floor(isDark),
                  ),
                  border: Border.all(color: borderColor, width: 0.8),
                  boxShadow: [
                    BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.65), offset: const Offset(0, 0.8)),
                  ],
                ),
                child: Row(
                  children: [
                    for (final p in FocusAnalyticsPeriod.values)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: p == FocusAnalyticsPeriod.values.first ? 0 : 4),
                          child: HardwareKey(
                            key: ValueKey('focus_period_${p.name}'),
                            onPressed: () => notifier.setPeriod(p),
                            selected: state.period == p,
                            isDark: isDark,
                            lamp: true,
                            padding: const EdgeInsets.fromLTRB(2, 4, 2, 5),
                            child: Text(
                              p.label,
                              style: HardwareKey.labelStyle(
                                color: state.period == p ? primaryTextColor : secondaryTextColor,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Date Navigation Row (< Date Range >): round buttons either side of a readout window
              Row(
                children: [
                  HardwareRoundButton(
                    key: const ValueKey('focus_nav_prev'),
                    icon: Icons.chevron_left,
                    size: 30,
                    isDark: isDark,
                    onPressed: notifier.previousPeriod,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HardwareSound.play(SoundEffect.keyPress);
                        HapticService.selectionClick();
                        notifier.resetToToday();
                      },
                      child: HardwareWell(
                        isDark: isDark,
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Center(
                          child: Text(
                            state.dateRangeLabel,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: primaryTextColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  HardwareRoundButton(
                    key: const ValueKey('focus_nav_next'),
                    icon: Icons.chevron_right,
                    size: 30,
                    isDark: isDark,
                    onPressed: notifier.nextPeriod,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Primary Telemetry Summary Banner
              HardwareWell(
                isDark: isDark,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL FOCUS TIME',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 8.0,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          // A year can run to "1234h 56m"; it shrinks rather than overflow.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatTotalTime(state.totalMinutes),
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 20.0,
                                fontWeight: FontWeight.w800,
                                color: TaktColors.amberText(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'COMPLETION RATE',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 8.0,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${(state.completionRate * 100).round()}%',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 18.0,
                            fontWeight: FontWeight.w700,
                            color: primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Daily goal meter + streak (always "today", independent of period)
              _GoalStreakPanel(
                todayCycles: state.todayCycles,
                goal: dailyGoal,
                currentStreak: state.currentStreak,
                bestStreak: state.bestStreak,
                isDark: isDark,
                panelBg: panelBg,
                borderColor: borderColor,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
              const SizedBox(height: 12),

              // Bar Chart Histogram
              FocusBarChartWidget(
                bars: state.bars,
                isDark: isDark,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                height: 135.0,
              ),
              // YEAR: every day of the year on one grid (Studio PRO; a dimmed sample with an unlock otherwise).
              if (state.period == FocusAnalyticsPeriod.year) ...[
                const SizedBox(height: 8),
                if (isPro)
                  FocusYearHeatmap(
                    year: state.selectedDate.year,
                    minutes: state.heatmapMinutes,
                    todayIndex: state.heatmapTodayIndex,
                    isDark: isDark,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                  )
                else
                  _LockedYearHeatmap(
                    year: state.selectedDate.year,
                    isDark: isDark,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    onUnlock: () {
                      HapticService.selectionClick();
                      showStudioProDialog(
                        context,
                        ref,
                        feature: 'year heatmap',
                        isDark: isDark,
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                      );
                    },
                  ),
              ],
              const SizedBox(height: 12),

              // 4-Card Industrial Metrics Grid
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'TOTAL SESSIONS',
                      value: '${state.totalSessions}',
                      isDark: isDark,
                      panelBg: panelBg,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricCard(
                      label: 'COMPLETED CYCLES',
                      value: '${state.completedSessions}',
                      isDark: isDark,
                      panelBg: panelBg,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'DAILY AVERAGE',
                      value: '${state.dailyAverageMinutes.toStringAsFixed(0)} MIN',
                      isDark: isDark,
                      panelBg: panelBg,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricCard(
                      label: 'BEST FOCUS',
                      value: state.bestDayLabel,
                      isDark: isDark,
                      panelBg: panelBg,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _TopSlipsPanel(
                slips: state.topSlips,
                totalMinutes: state.totalMinutes,
                isDark: isDark,
                panelBg: panelBg,
                borderColor: borderColor,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The heatmap for non-PRO owners: a dimmed made-up year (not their data) under an unlock plate.
class _LockedYearHeatmap extends StatelessWidget {
  final int year;
  final bool isDark;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onUnlock;

  const _LockedYearHeatmap({
    required this.year,
    required this.isDark,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onUnlock,
  });

  /// A fixed pseudo-random sample, the same on every phone.
  static final List<int> _sample = () {
    var seed = 7;
    return List<int>.generate(366, (_) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return const [0, 0, 0, 15, 30, 60, 120][seed % 7];
    });
  }();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: Opacity(
            opacity: 0.3,
            child: FocusYearHeatmap(
              year: year,
              minutes: _sample,
              todayIndex: -1,
              isDark: isDark,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              interactive: false,
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'YEAR HEATMAP · STUDIO PRO',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              key: const ValueKey('analytics_heatmap_unlock'),
              onPressed: onUnlock,
              icon: Icon(Icons.lock_outline, size: 14, color: TaktColors.amberText(isDark)),
              label: Text(
                'UNLOCK',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: TaktColors.amberText(isDark),
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 40),
                backgroundColor: isDark ? const Color(0xE616191D) : const Color(0xE6EDEAE2),
                side: BorderSide(color: TaktColors.filamentAmber.withValues(alpha: 0.6), width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The slips that took the most focus in the period, with their share of the period's focus time.
class _TopSlipsPanel extends StatelessWidget {
  final List<FocusSlipShare> slips;
  final int totalMinutes;
  final bool isDark;
  final Color panelBg;
  final Color borderColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _TopSlipsPanel({
    required this.slips,
    required this.totalMinutes,
    required this.isDark,
    required this.panelBg,
    required this.borderColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  static String _duration(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '${m}m';
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 7.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: secondaryTextColor,
    );
    final track = isDark ? const Color(0xFF2A2E34) : const Color(0xFFCFCBC1);
    return HardwareWell(
      key: const ValueKey('analytics_top_slips'),
      isDark: isDark,
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('TOP SLIPS', style: labelStyle),
          const SizedBox(height: 6),
          if (slips.isEmpty)
            Text(
              'Focus counts for the slip marked NOW in the dispenser.',
              key: const ValueKey('analytics_top_slips_empty'),
              style: labelStyle.copyWith(fontSize: 8.5, letterSpacing: 0.2),
            )
          else
            for (var i = 0; i < slips.length; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              Semantics(
                label: '${slips[i].title}: ${_duration(slips[i].minutes)}',
                excludeSemantics: true,
                child: Column(
                  key: ValueKey('analytics_top_slip_$i'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            slips[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
                              color: primaryTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          totalMinutes > 0
                              ? '${_duration(slips[i].minutes)} · ${(slips[i].minutes * 100 / totalMinutes).round()}%'
                              : _duration(slips[i].minutes),
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: i == 0 ? TaktColors.amberText(isDark) : primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Share of the period's focus time.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(1.5),
                      child: LinearProgressIndicator(
                        value: totalMinutes > 0 ? (slips[i].minutes / totalMinutes).clamp(0.0, 1.0) : 0.0,
                        minHeight: 4,
                        backgroundColor: track,
                        valueColor: AlwaysStoppedAnimation(
                          i == 0
                              ? TaktColors.filamentAmber
                              : (isDark ? TaktColors.warmBone : const Color(0xFF4A4D53)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  final Color panelBg;
  final Color borderColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.isDark,
    required this.panelBg,
    required this.borderColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return HardwareWell(
      isDark: isDark,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 7.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: secondaryTextColor,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: primaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalStreakPanel extends StatelessWidget {
  final int todayCycles;
  final int goal;
  final int currentStreak;
  final int bestStreak;
  final bool isDark;
  final Color panelBg;
  final Color borderColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _GoalStreakPanel({
    required this.todayCycles,
    required this.goal,
    required this.currentStreak,
    required this.bestStreak,
    required this.isDark,
    required this.panelBg,
    required this.borderColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final met = todayCycles >= goal;
    final labelStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 7.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: secondaryTextColor,
    );
    return HardwareWell(
      key: const ValueKey('analytics_goal_streak_panel'),
      isDark: isDark,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(met ? "TODAY'S GOAL · MET" : "TODAY'S GOAL", style: labelStyle),
                const SizedBox(height: 3),
                Text(
                  '$todayCycles / $goal CYCLES',
                  key: const ValueKey('analytics_goal_value'),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: met ? TaktColors.amberText(isDark) : primaryTextColor,
                  ),
                ),
                const SizedBox(height: 6),
                // One segment per goal cycle, like a row of indicator lamps
                Row(
                  children: List.generate(goal, (i) {
                    final lit = i < todayCycles;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i == goal - 1 ? 0 : 3),
                        child: LedSegment(lit: lit, isDark: isDark),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('FOCUS STREAK', style: labelStyle),
              const SizedBox(height: 3),
              Text(
                currentStreak == 1 ? '1 DAY' : '$currentStreak DAYS',
                key: const ValueKey('analytics_streak_value'),
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                  color: currentStreak > 0 ? TaktColors.amberText(isDark) : primaryTextColor,
                ),
              ),
              const SizedBox(height: 4),
              Text('BEST $bestStreak', style: labelStyle),
            ],
          ),
        ],
      ),
    );
  }
}
