import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/theme/theme_controller.dart';
import '../../app/theme/widgets/material_texture_painter.dart';

/// Home-screen widget colours for a chassis theme (ARGB ints): the module chassis of the edition in the current
/// light/dark mode, readable text on it, the edition's filament (status text) and needle colours.
Map<String, Object> widgetThemePayload(ChassisThemeState theme) {
  final chassis = theme.moduleChassisColor;
  final dark = chassis.computeLuminance() < 0.45;
  return {
    'dark': dark,
    'chassis': chassis.toARGB32(),
    'text': (dark ? const Color(0xFFF2EFE9) : const Color(0xFF1B1E23)).toARGB32(),
    'muted': (dark ? const Color(0xFF8E8E93) : const Color(0xFF5E5B55)).toARGB32(),
    'accent': theme.filamentColor.toARGB32(),
    'needle': theme.needleColor.toARGB32(),
    'border': theme.borderColor.toARGB32(),
  };
}

const MethodChannel widgetThemeChannel = MethodChannel('com.zykl.app/widget_theme');

/// Sends the widget colours whenever the light/dark mode or the edition changes (and once on start).
final widgetThemeSyncProvider = Provider.autoDispose<void>((ref) {
  ref.listen<ChassisThemeState>(
    chassisThemeProvider,
    (previous, theme) {
      final payload = widgetThemePayload(theme);
      if (previous != null && _samePayload(widgetThemePayload(previous), payload)) return;
      widgetThemeChannel.invokeMethod<bool>('updateWidgetTheme', payload).catchError((Object _) => false);
      sendWidgetTexture(theme);
    },
    fireImmediately: true,
  );
});

bool _samePayload(Map<String, Object> a, Map<String, Object> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// The widget texture is drawn at this many pixels per dp; the widgets crop it at the same scale, so the grain is the
/// same size on every widget.
const double widgetTexturePxPerDp = 2.5;

/// Texture area in dp (square): larger than any widget side we crop from it.
const double widgetTextureDp = 480;

/// Bump when the painter changes, so phones redraw the cached files.
const int _textureVersion = 1;

/// The edition's chassis surface as PNG bytes: the module colour with the same [MaterialTexturePainter] as the app's
/// panels (home-screen widgets cannot run Flutter painters, so they get this picture instead).
Future<Uint8List> renderWidgetTexture(ChassisThemeState theme) async {
  const px = widgetTextureDp * widgetTexturePxPerDp;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(widgetTexturePxPerDp);
  const size = Size(widgetTextureDp, widgetTextureDp);
  canvas.drawRect(Offset.zero & size, Paint()..color = theme.moduleChassisColor);
  MaterialTexturePainter(
    textureType: theme.textureType,
    isDark: theme.isDarkMode,
    chassisColor: theme.moduleChassisColor,
    vignette: false, // the widgets add their own light and rim
  ).paint(canvas, size);
  final image = await recorder.endRecording().toImage(px.round(), px.round());
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Writes the texture for [theme] once (cached by edition and mode) and tells the widgets where it is. Quietly does
/// nothing where there is no app storage (tests) or no native side.
Future<void> sendWidgetTexture(ChassisThemeState theme) async {
  try {
    final dir = await getApplicationSupportDirectory();
    final name = 'widget_texture_v${_textureVersion}_${theme.edition.type.name}_${theme.isDarkMode ? 'dark' : 'light'}.png';
    final file = File('${dir.path}/$name');
    if (!file.existsSync()) {
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsBytes(await renderWidgetTexture(theme), flush: true);
      await tmp.rename(file.path); // the widgets never read a half-written file
    }
    await widgetThemeChannel.invokeMethod<bool>('updateWidgetTexture', {
      'path': file.path,
      'pxPerDp': widgetTexturePxPerDp,
    });
  } catch (_) {
    // No texture: the widgets keep their plain chassis colour.
  }
}
