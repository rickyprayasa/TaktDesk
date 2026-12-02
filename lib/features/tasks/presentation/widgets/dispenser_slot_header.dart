import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/takt_typography.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../../app/theme/widgets/hardware_parts.dart';
import '../../../../app/theme/widgets/material_chassis_box.dart' show slabEdge;

/// Top control housing and recessed aperture mouth for the thermal paper dispenser.
class DispenserSlotHeader extends ConsumerWidget {
  final int taskCount;
  final int maxTasks;
  final VoidCallback? onAddTap;
  final Color? borderColor;

  const DispenserSlotHeader({
    super.key,
    required this.taskCount,
    this.maxTasks = 5,
    required this.onAddTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    final effectiveBorderColor = borderColor ?? themeState.borderColor;
    final isFull = taskCount >= maxTasks;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Control & Capacity Bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Model Label
            Expanded(
              child: Text(
                'DISPENSER: 5 MAX',
                style: TaktTypography.controlLabel.copyWith(
                  color: themeState.chassisTextColor,
                ),
              ),
            ),
            // One lamp per slip in the dispenser; all five turn ochre when it is full.
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(maxTasks, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: HardwareLed(
                    lit: index < taskCount,
                    isDark: themeState.isDarkMode,
                    color: isFull ? TaktColors.mutedOchre : themeState.filamentColor,
                  ),
                );
              }),
            ),
            const SizedBox(width: 10),
            // The feed button: prints a new slip.
            Tooltip(
              message: 'Add task',
              child: HardwareRoundButton(
                key: const ValueKey('dispenser_add_button'),
                icon: Icons.add,
                onPressed: onAddTap,
                isDark: themeState.isDarkMode,
                style: HardwareCapStyle.fromChassis(themeState),
                iconColor: themeState.chassisTextColor,
                size: 26,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 2. The printer's mouth, where the slips come out.
        PaperSlot(
          key: const ValueKey('dispenser_aperture_slit'),
          borderColor: effectiveBorderColor,
        ),
      ],
    );
  }
}

/// The printer's mouth: a raised bezel screwed to the panel with the slot the paper comes out of cut into it, dark
/// inside, the bright edge of the cutter blade along its lower lip. On the dispenser and on the print sheet.
class PaperSlot extends ConsumerWidget {
  final Color? borderColor;

  const PaperSlot({super.key, this.borderColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    return Container(
      height: 14,
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: themeState.plateGradient,
        ),
        border: Border.all(color: borderColor ?? themeState.borderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: themeState.isDarkMode ? 0.45 : 0.14),
            offset: const Offset(0, 2),
            blurRadius: 3,
          ),
          ...slabEdge(themeState.plateGradient.last, dark: themeState.isDarkMode, thickness: 1.8),
        ],
      ),
      // the bezel carries the edition's surface figure, like the keys
      child: HardwareCapStyle.fromChassis(themeState).figured(
        Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
        children: [
          HardwareScrew(color: themeState.rivetColor, size: 4, slotAngle: 0.5),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1.5),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF020203), Color(0xFF0C0D0F), Color(0xFF1A1C20)],
                  stops: [0.0, 0.6, 1.0],
                ),
                boxShadow: [
                  // the cutter blade's edge, catching the light along the lower lip
                  BoxShadow(
                    color: Colors.white.withValues(alpha: themeState.isDarkMode ? 0.22 : 0.75),
                    offset: const Offset(0, 0.9),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          HardwareScrew(color: themeState.rivetColor, size: 4, slotAngle: -0.4),
        ],
        ),
        ),
        BorderRadius.circular(4),
      ),
    );
  }
}
