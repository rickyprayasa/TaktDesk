import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/features/desk/presentation/widgets/chassis_wordmark.dart';

/// Tester suggestion 2026-12-11: ZYKL as cut metal letters on the chassis, in the edition's metal.
void main() {
  test('brass and copper editions get their own metal, every other edition chrome', () {
    final chromeLight = BadgeMetal.of(HardwareEditionType.industrialMonoSteel, dark: false);
    final chromeDark = BadgeMetal.of(HardwareEditionType.industrialMonoSteel, dark: true);
    final brass = BadgeMetal.of(HardwareEditionType.rawBrassPatina, dark: true);
    final copper = BadgeMetal.of(HardwareEditionType.copperHearthAsh, dark: true);
    expect(BadgeMetal.of(HardwareEditionType.midCenturyWalnut, dark: true).face, chromeDark.face);
    expect(brass.face, isNot(chromeDark.face));
    expect(copper.face, isNot(brass.face));
    expect(chromeLight.face, isNot(chromeDark.face));
  });

  test('on a light chassis the chrome carries a dark horizon so the letters read', () {
    final face = BadgeMetal.of(HardwareEditionType.braunClassic, dark: false).face;
    expect(face.map((c) => c.computeLuminance()).reduce((a, b) => a < b ? a : b), lessThan(0.05));
  });
}
