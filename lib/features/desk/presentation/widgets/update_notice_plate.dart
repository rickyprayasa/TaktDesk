import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../../app/theme/widgets/material_chassis_box.dart' show slabEdge;
import '../../../../core/focus/focus_lock_controller.dart';
import '../../../../core/update/app_update_controller.dart';
import '../../../timer/presentation/chrono_dial_controller.dart';

/// A small service plate in the desk's dock when Google Play has a new version: a pilot lamp, the state printed on
/// it, a light pipe while it downloads, and keys to UPDATE / RESTART or put it off till LATER. Never shown while the
/// timer runs or the desk is locked: an update can wait for the end of a focus session.
class UpdateNoticePlate extends ConsumerWidget {
  const UpdateNoticePlate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider);
    final running = ref.watch(chronoDialProvider.select((s) => s.isRunning));
    final locked = ref.watch(focusLockProvider.select((s) => s.isLocked));
    final show = update.hasNotice && !running && !locked;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: show ? _Plate(update: update) : const SizedBox(width: double.infinity),
    );
  }
}

class _Plate extends ConsumerWidget {
  final AppUpdateState update;

  const _Plate({required this.update});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(chassisThemeProvider);
    final dark = theme.hasDarkChassis;
    final cap = HardwareCapStyle.fromChassis(theme);
    final controller = ref.read(appUpdateProvider.notifier);
    final ink = theme.chassisTextColor;
    final muted = theme.chassisMutedTextColor;
    final phase = update.phase;
    final percent = (update.progress * 100).round();

    final (subtitle, action, onAction) = switch (phase) {
      UpdatePhase.downloading => ('DOWNLOADING… $percent%', null, null),
      UpdatePhase.downloaded => ('READY · RESTART TO INSTALL', 'RESTART', controller.restart),
      UpdatePhase.failed => ('DOWNLOAD FAILED · TRY AGAIN', 'RETRY', controller.update),
      _ => ('A NEW VERSION IS ON GOOGLE PLAY', 'UPDATE', controller.update),
    };

    TextStyle mono(double size, Color color, [FontWeight w = FontWeight.w700]) =>
        TextStyle(fontFamily: 'monospace', fontSize: size, fontWeight: w, letterSpacing: 0.9, color: color);

    Widget key(String label, VoidCallback? onPressed, ValueKey<String> k, {bool primary = false}) => HardwareKey(
          key: k,
          onPressed: onPressed,
          isDark: dark,
          style: cap,
          accent: theme.filamentColor,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(label, style: mono(8.5, primary ? ink : ink.withValues(alpha: 0.75))),
        );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        key: const ValueKey('update_notice_plate'),
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: theme.borderColor),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: theme.plateGradient),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
              offset: const Offset(0, 2),
              blurRadius: 4,
            ),
            ...slabEdge(theme.plateGradient.last, dark: dark, thickness: 2.5),
          ],
        ),
        child: Row(
          children: [
            HardwarePilotLamp(
              on: phase == UpdatePhase.available || phase == UpdatePhase.downloaded,
              isDark: dark,
              color: theme.filamentColor,
              size: 12,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('SOFTWARE UPDATE', style: mono(9.5, ink)),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    key: const ValueKey('update_notice_status'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mono(8, muted, FontWeight.w600),
                  ),
                  if (phase == UpdatePhase.downloading) ...[
                    const SizedBox(height: 5),
                    _Pipe(progress: update.progress, dark: dark, cap: cap),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            key('LATER', controller.later, const ValueKey('update_later')),
            if (action != null) ...[
              const SizedBox(width: 6),
              key(action, onAction, const ValueKey('update_action'), primary: true),
            ],
          ],
        ),
      ),
    );
  }
}

/// The light pipe the download runs along (same build as the unlatch bar's).
class _Pipe extends StatelessWidget {
  final double progress;
  final bool dark;
  final HardwareCapStyle cap;

  const _Pipe({required this.progress, required this.dark, required this.cap});

  @override
  Widget build(BuildContext context) => Container(
        height: 4,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: Color.lerp(cap.bottom, Colors.black, dark ? 0.55 : 0.35),
          boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.06 : 0.5), offset: const Offset(0, 0.6))],
        ),
        alignment: Alignment.centerLeft,
        child: progress <= 0
            ? null
            : FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(colors: [
                      TaktColors.filamentAmber.withValues(alpha: 0.75),
                      Color.lerp(TaktColors.filamentAmber, Colors.white, 0.45)!,
                    ]),
                    boxShadow: [BoxShadow(color: TaktColors.filamentAmber.withValues(alpha: 0.7), blurRadius: 5)],
                  ),
                ),
              ),
      );
}
