import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../domain/focus_analytics_models.dart';
import '../../../../app/motion.dart';
import '../../../../app/theme/widgets/hardware_well.dart';

/// Industrial Dieter Rams-styled histogram presenting focus duration distribution.
class FocusBarChartWidget extends ConsumerWidget {
  final List<FocusBarData> bars;
  final bool isDark;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final double height;

  const FocusBarChartWidget({
    super.key,
    required this.bars,
    required this.isDark,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    this.height = 140.0,
  });

  String _formatDuration(int minutes) {
    if (minutes <= 0) return '';
    if (minutes >= 60) {
      final hours = minutes / 60.0;
      return hours % 1 == 0 ? '${hours.toInt()}h' : '${hours.toStringAsFixed(1)}h';
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(chassisThemeProvider);
    if (bars.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'NO TELEMETRY LOGGED',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              color: secondaryTextColor,
            ),
          ),
        ),
      );
    }

    int maxVal = 0;
    for (final b in bars) {
      if (b.valueMinutes > maxVal) maxVal = b.valueMinutes;
    }
    if (maxVal == 0) maxVal = 60; // baseline scale 60m

    // Empty bar tracks in the edition's sheet colour, a touch off the well floor (2026-12-17).
    final trackBg = Color.lerp(theme.sheetPanelColor, isDark ? Colors.black : Colors.white, isDark ? 0.25 : 0.12)!;
    final trackBorder = theme.borderColor;

    // The chart sits in a recess of the panel; each day is a slot milled into its floor, the time a lit column in it.
    return HardwareWell(
      height: height,
      isDark: isDark,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      borderColor: trackBorder,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: bars.map((bar) {
          final factor = (bar.valueMinutes / maxVal).clamp(0.0, 1.0);
          final isAmber = bar.isHighlighted || bar.isToday;

          final fillColor = bar.valueMinutes > 0
              ? (isAmber ? TaktColors.filamentAmber : (isDark ? TaktColors.warmBone : const Color(0xFF4A4D53)))
              : Colors.transparent;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: Column(
                children: [
                  // Value label above bar
                  SizedBox(
                    height: 14,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatDuration(bar.valueMinutes),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 8.5,
                          fontWeight: bar.isHighlighted ? FontWeight.w800 : FontWeight.w600,
                          color: isAmber ? TaktColors.amberText(isDark) : secondaryTextColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Vertical pill track
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4.0),
                        // the slot: darker at the top, where its lip shades it
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color.lerp(trackBg, Colors.black, isDark ? 0.45 : 0.12)!, trackBg],
                        ),
                        border: Border.all(color: trackBorder.withValues(alpha: 0.6), width: 0.8),
                        boxShadow: [
                          BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.04 : 0.55), offset: const Offset(0, 0.6)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: factor),
                        duration: motion(context, const Duration(milliseconds: 350)),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, _) {
                          return FractionallySizedBox(
                            heightFactor: val,
                            widthFactor: 1.0,
                            child: Container(
                              margin: const EdgeInsets.all(1.2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2.6),
                                // a rounded column, lit from the top-left: bright edge, then the colour, darker round
                                // the back
                                gradient: bar.valueMinutes > 0
                                    ? LinearGradient(
                                        colors: [
                                          Color.lerp(fillColor, Colors.white, 0.35)!,
                                          fillColor,
                                          Color.lerp(fillColor, Colors.black, 0.25)!,
                                        ],
                                        stops: const [0, 0.45, 1],
                                      )
                                    : null,
                                boxShadow: isAmber && bar.valueMinutes > 0
                                    ? [
                                        BoxShadow(
                                          color: TaktColors.filamentAmber.withValues(alpha: 0.45),
                                          blurRadius: 6.0,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Bottom label
                  SizedBox(
                    height: 14,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        bar.label,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 8.5,
                          fontWeight: bar.isToday ? FontWeight.w800 : FontWeight.w600,
                          color: bar.isToday
                              ? TaktColors.amberText(isDark)
                              : (bar.isHighlighted ? primaryTextColor : secondaryTextColor),
                        ),
                      ),
                    ),
                  ),

                  // Today indicator: a small lamp under the column
                  Container(
                    width: 4,
                    height: 4,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: bar.isToday
                          ? RadialGradient(
                              center: const Alignment(-0.3, -0.4),
                              colors: [Color.lerp(TaktColors.filamentAmber, Colors.white, 0.6)!, TaktColors.filamentAmber],
                            )
                          : null,
                      boxShadow: bar.isToday
                          ? [BoxShadow(color: TaktColors.filamentAmber.withValues(alpha: 0.8), blurRadius: 4)]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
