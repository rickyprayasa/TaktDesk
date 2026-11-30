import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../settings/presentation/settings_controller.dart';

/// The finish key: a push key with a pilot lamp that is lit in the dark finish. Toggles dark / light.
class ChassisThemeSwitch extends ConsumerWidget {
  const ChassisThemeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    final isDark = themeState.isDarkMode;

    final dark = themeState.hasDarkChassis;

    // A push key with a pilot lamp: lit in the dark finish, out in the light one.
    return Semantics(
      button: true,
      label: isDark ? 'Switch to light theme' : 'Switch to dark theme',
      excludeSemantics: true,
      child: HardwareKey(
        onPressed: () => ref.read(deskPreferencesControllerProvider.notifier).toggleDarkMode(),
        isDark: dark,
        style: HardwareCapStyle.fromChassis(themeState),
        accent: themeState.filamentColor,
        padding: const EdgeInsets.fromLTRB(7, 4, 9, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HardwarePilotLamp(on: isDark, isDark: dark, color: TaktColors.filamentAmber, size: 13),
            const SizedBox(width: 6),
            Text(
              isDark ? 'DARK' : 'LIGHT',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                color: themeState.chassisTextColor,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
