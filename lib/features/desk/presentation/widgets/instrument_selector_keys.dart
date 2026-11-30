import 'package:flutter/material.dart';

import '../../../../app/theme/takt_typography.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';

/// A row of latching keys sunk in a bed milled into the console (DIAL / TASKS / VINYL on the desk, DISPENSER / VINYL
/// on the landscape console), like the band buttons of an old radio: the chosen one stays down and only its lamp
/// lights. Keys are cut from the edition's plate.
class InstrumentSelectorKeys extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final ChassisThemeState theme;

  /// False when [onSelect] gives its own haptic.
  final bool haptic;
  final double keyPadding;

  const InstrumentSelectorKeys({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelect,
    required this.theme,
    this.haptic = true,
    this.keyPadding = 14,
  });

  @override
  Widget build(BuildContext context) {
    final dark = theme.hasDarkChassis;
    final cap = HardwareCapStyle.fromChassis(theme);
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(theme.canvasColor, Colors.black, dark ? 0.5 : 0.2)!,
            Color.lerp(theme.canvasColor, Colors.black, dark ? 0.3 : 0.08)!,
          ],
        ),
        border: Border.all(color: theme.borderColor, width: 0.8),
        boxShadow: [
          // The bed's lower lip catching the light.
          BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.06 : 0.6), offset: const Offset(0, 0.8)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (index) {
          final isSelected = selectedIndex == index;
          return Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 4),
            child: HardwareKey(
              key: ValueKey('instrument_key_${labels[index].toLowerCase()}'),
              onPressed: () => onSelect(index),
              selected: isSelected,
              isDark: dark,
              style: cap,
              accent: theme.filamentColor,
              haptic: haptic,
              lamp: true,
              litFace: false, // radio buttons: only the lamp lights
              padding: EdgeInsets.fromLTRB(keyPadding, 4, keyPadding, 5),
              child: Text(
                labels[index],
                style: TaktTypography.controlLabel.copyWith(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  // Printed on the cap: the label does not light up, only the lamp does.
                  color: theme.chassisTextColor.withValues(alpha: isSelected ? 0.95 : 0.7),
                  letterSpacing: 1.0,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
