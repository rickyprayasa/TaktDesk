import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../settings/presentation/takt_settings_sheet.dart';

/// The round push button that opens the Service Hatch sheet: a domed cap cut from the edition's plate, the tune
/// symbol engraved in it.
class SettingsRivetButton extends ConsumerWidget {
  const SettingsRivetButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(chassisThemeProvider);
    final dark = themeState.hasDarkChassis;

    return Tooltip(
      message: 'Settings',
      child: HardwareRoundButton(
        icon: Icons.tune,
        size: 32,
        isDark: dark,
        style: HardwareCapStyle.fromChassis(themeState),
        iconColor: dark ? TaktColors.warmBone : const Color(0xFF2C3038),
        onPressed: () {
          final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (ctx) => TaktSettingsSheet(isLandscape: isLandscape),
          );
        },
      ),
    );
  }
}
