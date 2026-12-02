import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/takt_colors.dart';
import '../../../app/theme/takt_typography.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/widgets/hardware_key.dart';
import '../../../app/theme/widgets/hardware_parts.dart';
import '../../../core/haptics/haptic_service.dart';
import 'receipt_runner_painter.dart';
import 'widgets/dispenser_slot_header.dart';

/// The print sheet: the dispenser's printer, pulled up from the bottom of the desk. A panel of the edition's
/// chassis, screwed together, with the blank slip coming out of its slot to type on and a FEED PAPER key whose lamp
/// lights once there is something to print.
class TaskInputSheet extends ConsumerStatefulWidget {
  final ValueChanged<String> onSubmitted;

  const TaskInputSheet({super.key, required this.onSubmitted});

  @override
  ConsumerState<TaskInputSheet> createState() => _TaskInputSheetState();
}

class _TaskInputSheetState extends ConsumerState<TaskInputSheet> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The FEED PAPER lamp follows the slip: lit once there is something on it.
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// [fromKey]: the FEED PAPER key already gave its click and haptic.
  void _submit({bool fromKey = false}) {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      if (!fromKey) HapticService.mechanicalPress();
      widget.onSubmitted(text);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(chassisThemeProvider);
    final dark = theme.isDarkMode;
    final ink = theme.chassisTextColor;
    final cap = HardwareCapStyle.fromChassis(theme);
    final ready = _controller.text.trim().isNotEmpty;
    final lamp = dark ? theme.filamentColor : const Color(0xFFC86000);

    TextStyle engraved(double size, Color color, {double spacing = 1.2}) => TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
          fontSize: size,
          letterSpacing: spacing,
          color: color,
          shadows: [Shadow(color: Colors.white.withValues(alpha: dark ? 0.06 : 0.6), offset: const Offset(0, 0.7))],
        );

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: theme.moduleChassisColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border.all(color: theme.borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.55 : 0.22),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The panel's top corners are screwed down.
          Positioned(top: 2, left: -8, child: HardwareScrew(color: theme.rivetColor, size: 6, slotAngle: 0.35)),
          Positioned(top: 2, right: -8, child: HardwareScrew(color: theme.rivetColor, size: 6, slotAngle: -0.6)),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. The grip: a groove milled across the top edge.
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2.5),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: dark
                          ? const [Color(0xFF060708), Color(0xFF1A1C20)]
                          : [Color.lerp(theme.moduleChassisColor, Colors.black, 0.25)!, theme.moduleChassisColor],
                    ),
                    boxShadow: [
                      BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.07 : 0.7), offset: const Offset(0, 0.8)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 2. Header: the printer's lamp and name, and the ESC key.
              Row(
                children: [
                  HardwareLed(lit: true, isDark: dark, color: lamp, size: 6),
                  const SizedBox(width: 8),
                  Expanded(child: Text('PRINT TASK RECEIPT', style: engraved(11, ink, spacing: 1.4))),
                  Text('ESC', style: engraved(9, theme.chassisMutedTextColor, spacing: 0.8)),
                  const SizedBox(width: 6),
                  HardwareRoundButton(
                    key: const ValueKey('task_sheet_close'),
                    icon: Icons.close,
                    onPressed: () => Navigator.of(context).pop(),
                    isDark: dark,
                    style: cap,
                    iconColor: ink,
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 3. The printer's slot, and the blank slip coming out of it to type on.
              const PaperSlot(),
              CustomPaint(
                painter: ReceiptRunnerPainter(tearProgress: 0.0),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#NEW // ZYKL DISPENSER',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: TaktColors.thermalCarbon.withValues(alpha: 0.55),
                              letterSpacing: 0.6,
                            ),
                          ),
                          Text(
                            'THERMAL SLIP',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 8.0,
                              fontWeight: FontWeight.w700,
                              color: TaktColors.thermalCarbon.withValues(alpha: 0.40),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(height: 1, color: TaktColors.thermalCarbon.withValues(alpha: 0.15)),
                      const SizedBox(height: 6),
                      // Typed straight onto the paper.
                      TextField(
                        controller: _controller,
                        autofocus: true,
                        maxLength: 48,
                        style: TaktTypography.receiptBody.copyWith(
                          color: TaktColors.thermalCarbon,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        cursorColor: TaktColors.filamentAmber,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 4),
                          hintText: 'Enter mission objective...',
                          hintStyle: TextStyle(
                            fontFamily: 'monospace',
                            color: TaktColors.thermalCarbon.withValues(alpha: 0.35),
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          counterStyle: TextStyle(
                            fontFamily: 'monospace',
                            color: TaktColors.thermalCarbon.withValues(alpha: 0.50),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. FEED PAPER: a long key; its lamp lights once the slip has something to print.
              HardwareKey(
                key: const ValueKey('task_feed_paper'),
                onPressed: () => _submit(fromKey: true),
                isDark: dark,
                style: cap,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  height: 38.4,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HardwareLed(lit: ready, isDark: dark, color: lamp, size: 6),
                      const SizedBox(width: 10),
                      Icon(Icons.keyboard_return_rounded, size: 15, color: ink.withValues(alpha: 0.85)),
                      const SizedBox(width: 8),
                      Text('FEED PAPER (PRINT)', style: engraved(11.5, ink)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
