import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:takt_desk/app/theme/takt_typography.dart';
import 'package:takt_desk/app/theme/theme_controller.dart';
import 'package:takt_desk/app/theme/takt_colors.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/core/focus/focus_lock_service.dart';
import '../../../../app/theme/widgets/hardware_key.dart';

enum _SilenceChoice { grantAccess, lockWithoutSilence }

class MonasticSwitchWidget extends ConsumerStatefulWidget {
  const MonasticSwitchWidget({super.key});

  @override
  ConsumerState<MonasticSwitchWidget> createState() => _MonasticSwitchWidgetState();
}

class _MonasticSwitchWidgetState extends ConsumerState<MonasticSwitchWidget> {
  late final AppLifecycleListener _lifecycle;

  /// The user went to Android settings to grant Do Not Disturb access from the
  /// pre-flight dialog. If access is granted when they come back, lock right
  /// away: that is what they asked for.
  bool _lockAfterGrant = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _onResume() async {
    if (!_lockAfterGrant) return;
    _lockAfterGrant = false;
    if (await ref.read(focusLockServiceProvider).isNotificationPolicyAccessGranted()) {
      await ref.read(focusLockProvider.notifier).engageLock();
    }
  }

  /// Lockdown silences calls and notifications only with Do Not Disturb
  /// access. Without it, ask before locking instead of failing silently.
  Future<void> _onTap() async {
    if (ref.read(focusLockProvider).isLocked || _checking) return;
    _checking = true;
    try {
      final service = ref.read(focusLockServiceProvider);
      if (await service.isNotificationPolicyAccessGranted()) {
        await ref.read(focusLockProvider.notifier).engageLock();
        return;
      }
      if (!mounted) return;
      final choice = await _showSilencePreflight(context, ref.read(chassisThemeProvider));
      if (choice == _SilenceChoice.lockWithoutSilence) {
        await ref.read(focusLockProvider.notifier).engageLock();
      } else if (choice == _SilenceChoice.grantAccess) {
        _lockAfterGrant = true;
        await service.openNotificationPolicySettings();
      }
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final focusState = ref.watch(focusLockProvider);
    final themeState = ref.watch(chassisThemeProvider);
    final isLocked = focusState.isLocked;

    final dark = themeState.hasDarkChassis;

    // A latching key with a pilot lamp: pressed, it stays down and the lamp glows for as long as the desk is locked.
    return Semantics(
      button: true,
      toggled: isLocked,
      enabled: !isLocked,
      label: isLocked ? 'Monastic Focus Engaged' : 'Monastic Focus Inactive',
      onTap: isLocked ? null : _onTap,
      excludeSemantics: true,
      child: HardwareKey(
        onPressed: isLocked ? null : _onTap,
        selected: isLocked,
        isDark: dark,
        style: HardwareCapStyle.fromChassis(themeState),
        accent: themeState.filamentColor,
        padding: const EdgeInsets.fromLTRB(12, 5, 14, 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HardwarePilotLamp(on: isLocked, isDark: dark, color: themeState.filamentColor, size: 10),
            const SizedBox(width: 8),
            Text(
              'MONASTIC',
              style: TaktTypography.labelSmall.copyWith(
                color: isLocked ? themeState.chassisTextColor : themeState.chassisTextColor.withValues(alpha: 0.6),
                fontSize: 9,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              isLocked ? 'ENGAGED' : 'LOCKDOWN',
              style: TaktTypography.labelSmall.copyWith(
                color: isLocked
                    ? TaktColors.readableAccent(themeState.filamentColor, onDark: themeState.hasDarkChassis)
                    : themeState.chassisTextColor.withValues(alpha: 0.72),
                fontSize: 9,
                letterSpacing: 1.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<_SilenceChoice?> _showSilencePreflight(BuildContext context, ChassisThemeState theme) {
  final isDark = theme.isDarkMode;
  TextStyle mono(double size, Color color, {FontWeight weight = FontWeight.w400}) => TextStyle(
        fontFamily: 'monospace',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.4,
      );
  return showDialog<_SilenceChoice>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      key: const ValueKey('lockdown_silence_preflight'),
      backgroundColor: theme.moduleChassisColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
        side: BorderSide(color: theme.borderColor),
      ),
      title: Text(
        'SILENCE CALLS TOO?',
        style: mono(13, theme.chassisTextColor, weight: FontWeight.w700).copyWith(letterSpacing: 1.0),
      ),
      content: Text(
        'Monastic Lockdown pins ZYKL to the screen. To also silence phone calls and notifications, '
        'Android needs to give ZYKL Do Not Disturb access. Without it, calls still ring through.',
        style: mono(11, theme.chassisMutedTextColor),
      ),
      actions: [
        TextButton(
          key: const ValueKey('lockdown_without_silence'),
          onPressed: () => Navigator.of(dialogCtx).pop(_SilenceChoice.lockWithoutSilence),
          child: Text('LOCK WITHOUT SILENCE', style: mono(11, theme.chassisMutedTextColor, weight: FontWeight.w600)),
        ),
        ElevatedButton(
          key: const ValueKey('lockdown_grant_dnd'),
          style: ElevatedButton.styleFrom(
            backgroundColor: TaktColors.amberText(isDark),
            foregroundColor: isDark ? TaktColors.chassisObsidian : TaktColors.warmBone,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.0)),
          ),
          onPressed: () => Navigator.of(dialogCtx).pop(_SilenceChoice.grantAccess),
          child: const Text(
            'GRANT ACCESS',
            style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 11),
          ),
        ),
      ],
    ),
  );
}
