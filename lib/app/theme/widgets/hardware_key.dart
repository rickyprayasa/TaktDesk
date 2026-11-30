import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';

import '../../../core/haptics/haptic_service.dart';
import '../takt_colors.dart';
import '../theme_controller.dart';

/// The keycap material for [HardwareKey] and [HardwareRoundButton]: the cap's face from [top] to [bottom], the
/// [skirt] (the key's body seen below the cap) and the [edge] round the cap.
class HardwareCapStyle {
  final Color top;
  final Color bottom;
  final Color skirt;
  final Color edge;

  const HardwareCapStyle({required this.top, required this.bottom, required this.skirt, required this.edge});

  /// The settings panel's neutral keys.
  factory HardwareCapStyle.neutral(bool isDark) => isDark
      ? const HardwareCapStyle(
          top: Color(0xFF353940), bottom: Color(0xFF26292E), skirt: Color(0xFF0E0F12), edge: Color(0xFF45494F))
      : const HardwareCapStyle(
          top: Color(0xFFF7F5EF), bottom: Color(0xFFE2DED4), skirt: Color(0xFFA8A398), edge: Color(0xFFC9C4B8));

  /// Keys on the desk, cut from the edition's own plate so they belong to every finish.
  factory HardwareCapStyle.fromChassis(ChassisThemeState theme) {
    final plate = theme.plateGradient;
    final dark = theme.hasDarkChassis;
    return HardwareCapStyle(
      top: Color.lerp(plate.first, Colors.white, dark ? 0.07 : 0.3)!,
      bottom: plate.last,
      skirt: Color.lerp(theme.canvasColor, Colors.black, dark ? 0.55 : 0.35)!,
      edge: theme.borderColor,
    );
  }
}

/// A raised push key, like the keys on a tape deck: a cap standing on its skirt that sinks when pressed.
/// [selected] latches it down with its lamp lit, for a row of keys where one is chosen. Null [onPressed] = disabled.
class HardwareKey extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool isDark;

  /// The cap's material; the neutral settings-panel caps by default.
  final HardwareCapStyle? style;

  /// False when [onPressed] gives its own haptic, so a press is felt once.
  final bool haptic;

  /// A small lamp above the label, lit when [selected]; for selector rows.
  final bool lamp;

  /// False for radio-style keys: when [selected] only the lamp lights; the cap stays plain metal, sits lower and
  /// a touch darker, like the band buttons on an old radio.
  final bool litFace;

  /// The lit colour, and the tint of the cap when latched.
  final Color accent;
  final EdgeInsetsGeometry padding;
  final double? height;

  const HardwareKey({
    super.key,
    required this.child,
    required this.onPressed,
    this.onLongPress,
    this.selected = false,
    this.isDark = true,
    this.style,
    this.haptic = true,
    this.lamp = false,
    this.litFace = true,
    this.accent = TaktColors.filamentAmber,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    this.height,
  });

  /// The text style a key's label uses, for callers building their own [child].
  static TextStyle labelStyle({required Color color, double fontSize = 9.5}) => TextStyle(
        fontFamily: 'monospace',
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
        color: color,
      );

  @override
  State<HardwareKey> createState() => _HardwareKeyState();
}

class _HardwareKeyState extends State<HardwareKey> {
  bool _down = false;

  static const double _travel = 3.0; // how far the cap stands above its skirt
  static const double _latched = 1.8; // how far a latched key sinks

  void _press(bool down) {
    if (widget.onPressed == null || down == _down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final cap = widget.style ?? HardwareCapStyle.neutral(widget.isDark);
    // A radio key latches deeper: it is held down, not lit up.
    final latched = widget.litFace ? _latched : _travel - 0.6;
    final sink = _down ? _travel - 0.4 : (widget.selected ? latched : 0.0);
    final lit = widget.selected;
    final glow = lit && widget.litFace;
    final held = lit && !widget.litFace;
    final radius = BorderRadius.circular(5);

    final top = glow
        ? Color.lerp(cap.top, widget.accent, widget.isDark ? 0.16 : 0.22)!
        : (held ? Color.lerp(cap.top, Colors.black, widget.isDark ? 0.12 : 0.06)! : cap.top);
    final bottom = glow
        ? Color.lerp(cap.bottom, widget.accent, widget.isDark ? 0.10 : 0.16)!
        : (held ? Color.lerp(cap.bottom, Colors.black, widget.isDark ? 0.08 : 0.04)! : cap.bottom);

    Widget face = AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, sink, 0),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        border: Border.all(
          color: glow ? widget.accent.withValues(alpha: 0.85) : cap.edge,
          width: glow ? 1.1 : 0.8,
        ),
        boxShadow: [
          // The light catching the top edge of the cap.
          BoxShadow(
            color: Colors.white.withValues(alpha: widget.isDark ? 0.07 : 0.7),
            offset: const Offset(0, -0.6),
            blurRadius: 0,
            spreadRadius: -0.2,
          ),
          if (glow) BoxShadow(color: widget.accent.withValues(alpha: widget.isDark ? 0.22 : 0.18), blurRadius: 8),
        ],
      ),
      padding: widget.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.lamp)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(bottom: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.4),
                  colors: lit
                      ? [Color.lerp(widget.accent, Colors.white, 0.6)!, widget.accent]
                      : [cap.edge, cap.skirt.withValues(alpha: 0.8)],
                ),
                boxShadow: lit ? [BoxShadow(color: widget.accent.withValues(alpha: 0.8), blurRadius: 4)] : null,
              ),
            ),
          widget.child,
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: enabled,
      child: _PressSensor(
        onPress: _press,
        onTap: widget.onPressed,
        onLongPress: widget.onLongPress,
        haptic: widget.haptic,
        child: Opacity(
          // A latched key stays lit while the row is locked (e.g. the running profile).
          opacity: enabled || widget.selected ? 1 : 0.5,
          child: Container(
            height: widget.height == null ? null : widget.height! + _travel,
            padding: const EdgeInsets.only(bottom: _travel),
            decoration: BoxDecoration(
              // The skirt: the key's body below the cap, seen as a dark band under it, with its own shadow.
              borderRadius: radius,
              color: cap.skirt,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: widget.isDark ? 0.45 : 0.18),
                  offset: const Offset(0, 1.5),
                  blurRadius: 2.5,
                ),
              ],
            ),
            child: face,
          ),
        ),
      ),
    );
  }
}

/// A round push button for steppers (−/+): a domed cap with the symbol engraved in it, sinking when pressed.
class HardwareRoundButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isDark;
  final double size;

  /// The cap's material; the neutral settings-panel caps by default.
  final HardwareCapStyle? style;

  /// The engraved symbol's colour; a warm bone on dark caps, graphite on light ones by default.
  final Color? iconColor;

  const HardwareRoundButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.isDark = true,
    this.size = 26,
    this.style,
    this.iconColor,
  });

  @override
  State<HardwareRoundButton> createState() => _HardwareRoundButtonState();
}

class _HardwareRoundButtonState extends State<HardwareRoundButton> {
  bool _down = false;

  void _press(bool down) {
    if (widget.onPressed == null || down == _down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final cap = widget.style ?? HardwareCapStyle.neutral(widget.isDark);
    final s = widget.size;
    final engraved = widget.iconColor ?? (widget.isDark ? const Color(0xFFD9D5CB) : const Color(0xFF2D3139));
    return Semantics(
      button: true,
      enabled: enabled,
      child: _PressSensor(
        onPress: _press,
        onTap: widget.onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: s + 4,
            height: s + 4,
            child: Center(
              child: Container(
                width: s,
                height: s,
                // The collar the button sits in.
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cap.skirt,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: widget.isDark ? 0.06 : 0.6),
                      offset: const Offset(0, 0.8),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(1.6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 70),
                  transform: Matrix4.translationValues(0, _down ? 0.8 : 0, 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -0.45),
                      radius: 1.0,
                      colors: _down
                          ? [cap.bottom, cap.top]
                          : [Color.lerp(cap.top, Colors.white, widget.isDark ? 0.12 : 0.4)!, cap.bottom],
                    ),
                    border: Border.all(color: cap.edge, width: 0.6),
                    boxShadow: _down
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: widget.isDark ? 0.5 : 0.22),
                              offset: const Offset(0, 1.2),
                              blurRadius: 1.5,
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  // Engraved: a light edge under the dark cut (one Icon, so finders see one).
                  child: Icon(
                    widget.icon,
                    size: s * 0.5,
                    color: engraved,
                    shadows: [
                      Shadow(
                        color: Colors.white.withValues(alpha: widget.isDark ? 0.08 : 0.7),
                        offset: const Offset(0, 0.7),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pilot lamp behind a domed glass lens in a metal bezel: dark when off, glowing [color] when on.
/// Used where a radio button would be: the lit lamp marks the chosen row.
class HardwarePilotLamp extends StatelessWidget {
  final bool on;
  final bool isDark;
  final Color color;
  final double size;

  const HardwarePilotLamp({
    super.key,
    required this.on,
    this.isDark = true,
    this.color = TaktColors.filamentAmber,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: on,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.14),
        // The bezel.
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                isDark ? const [Color(0xFF6E737C), Color(0xFF24272C)] : const [Color(0xFFFFFFFF), Color(0xFF9E998E)],
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2), offset: const Offset(0, 1), blurRadius: 1.5),
            if (on) BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: size * 0.6),
          ],
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          // The lens.
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.35),
              radius: 0.95,
              colors: on
                  ? [Color.lerp(color, Colors.white, 0.75)!, color, Color.lerp(color, Colors.black, 0.35)!]
                  : (isDark
                      ? const [Color(0xFF4A4D52), Color(0xFF1C1E22), Color(0xFF0C0D0F)]
                      : const [Color(0xFFBDB8AD), Color(0xFF7D786E), Color(0xFF55514A)]),
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sinks a key the moment the finger lands (a plain tap recogniser inside a scroll view only reports the press after
/// 100 ms, or at release, which makes keys feel dead), lets it back up on release or once the finger starts to
/// scroll, and fires [onTap] with a click.
class _PressSensor extends StatefulWidget {
  final ValueChanged<bool> onPress;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool haptic;
  final Widget child;

  const _PressSensor({
    required this.onPress,
    required this.onTap,
    this.onLongPress,
    this.haptic = true,
    required this.child,
  });

  @override
  State<_PressSensor> createState() => _PressSensorState();
}

class _PressSensorState extends State<_PressSensor> {
  Offset? _downAt;

  void _release() {
    _downAt = null;
    widget.onPress(false);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return Listener(
      onPointerDown: (e) {
        _downAt = e.position;
        widget.onPress(true);
      },
      onPointerMove: (e) {
        final at = _downAt;
        if (at != null && (e.position - at).distance > kTouchSlop) _release();
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                if (widget.haptic) HapticService.selectionClick();
                onTap();
              },
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                HapticService.mechanicalPress();
                widget.onLongPress!();
              },
        child: widget.child,
      ),
    );
  }
}
