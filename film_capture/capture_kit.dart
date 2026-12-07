// Frame-exact capture of the real ZYKL widgets for the promo film, without a
// device or screen recording. Run a clip with:
//
//   flutter test film_capture/<clip>_clip_test.dart
//
// (kept out of test/ so the normal suite never runs it). Frames are written as
// PNG at 3x (1152x2400 for the 384x800 logical phone), plus touches.json with
// the finger position per frame so the film can auto-zoom on the action.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const Size kPhoneLogical = Size(384, 800); // 0.48 aspect = the film's phone screen (540x1125)
/// 3x for the film; pass --dart-define=FILM_PR=1 for a fast smoke run.
final double kPixelRatio = double.parse(const String.fromEnvironment('FILM_PR', defaultValue: '3'));
const int kFps = 30;
const Duration kFrame = Duration(microseconds: 1000000 ~/ kFps);

/// Real fonts instead of the test "Ahem" boxes. 'monospace' is the app's main
/// family; Noto Sans Mono is the Android system monospace family.
Future<void> loadFilmFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/home/tuneeca/RSQUARE/flutter';
  final material = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await load('monospace', [
    '/usr/share/fonts/truetype/noto/NotoSansMono-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansMono-Bold.ttf',
  ]);
  for (final family in ['Roboto', 'sans-serif']) {
    await load(family, [
      '$material/Roboto-Regular.ttf',
      '$material/Roboto-Medium.ttf',
      '$material/Roboto-Bold.ttf',
    ]);
  }
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
}

/// A status bar's height in logical px reserved at the top (the app lays out below it, as on a phone), for
/// captures shown in a device frame that draws its own status bar: --dart-define=FILM_TOP_INSET=28. 0 by default.
final double kTopInset = double.parse(const String.fromEnvironment('FILM_TOP_INSET', defaultValue: '0'));

/// The logical view size: the phone by default; --dart-define=FILM_VIEW=800x1280 renders a tablet (10" portrait;
/// 600x960 = 7") with the app's own tablet layout, for the Play Store tablet images.
final Size kViewLogical = () {
  const v = String.fromEnvironment('FILM_VIEW');
  if (v.isEmpty) return kPhoneLogical;
  final p = v.split('x').map(double.parse).toList();
  return Size(p[0], p[1]);
}();

/// Sets the test view to the phone size (or FILM_VIEW) at [kPixelRatio].
void usePhoneView(WidgetTester tester) {
  tester.view.physicalSize = kViewLogical * kPixelRatio;
  tester.view.devicePixelRatio = kPixelRatio;
  if (kTopInset > 0) {
    tester.view.padding = FakeViewPadding(top: kTopInset * kPixelRatio);
    tester.view.viewPadding = FakeViewPadding(top: kTopInset * kPixelRatio);
  }
  addTearDown(tester.view.reset);
}

/// Scriptable finger: drives real pointer events and remembers its position
/// for touches.json. One call per frame keeps gestures frame-accurate.
class FilmFinger {
  final WidgetTester tester;
  TestGesture? _g;
  Offset? position;
  bool get isDown => _g != null;

  FilmFinger(this.tester);

  Future<void> down(Offset p) async {
    _g = await tester.startGesture(p);
    position = p;
  }

  Future<void> moveTo(Offset p) async {
    await _g?.moveTo(p);
    position = p;
  }

  Future<void> up() async {
    await _g?.up();
    _g = null;
  }

  void hide() => position = null;
}

/// Captures frames of the widget under [boundaryKey].
class FilmRecorder {
  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final Directory dir;
  final FilmFinger finger;
  final List<Map<String, Object?>> _touches = [];
  int frame = 0;

  /// Camera target set by the clip script: [x, y] (0..1 of the screen) and zoom.
  /// The compositor eases toward it, so a clip says where to look, not how.
  List<double>? cam;

  /// On-screen caption chapter set by the clip script (e.g. the step being shown).
  String? chapter;

  /// App sound events since the last frame (logged by the film AudioService).
  final List<String> sfx = [];

  FilmRecorder(this.tester, this.boundaryKey, String outDir, this.finger)
      : dir = Directory(outDir)..createSync(recursive: true);

  Future<void> capture() async {
    frame++;
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final ui.Image img = await boundary.toImage(pixelRatio: kPixelRatio);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      File('${dir.path}/${frame.toString().padLeft(4, '0')}.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
    final p = finger.position;
    _touches.add({
      'f': frame,
      if (p != null) 'x': (p.dx / kPhoneLogical.width).toStringAsFixed(4),
      if (p != null) 'y': (p.dy / kPhoneLogical.height).toStringAsFixed(4),
      'down': finger.isDown,
      if (cam != null) 'cam': cam,
      if (chapter != null) 'ch': chapter,
      if (sfx.isNotEmpty) 'sfx': [...sfx],
    });
    sfx.clear();
  }

  void finish() {
    File('${dir.path}/touches.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert({'fps': kFps, 'frames': frame, 'touches': _touches}),
    );
  }
}
