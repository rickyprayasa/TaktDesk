import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/features/desk/presentation/widgets/chassis_wordmark.dart';

/// The ZYKL letters stand on the chassis in a matte ink (owner 2026-12-14: no metal shine).
void main() {
  test('matte: the face is one flat ink, the same in every edition', () {
    for (final dark in [true, false]) {
      final steel = BadgeMetal.of(HardwareEditionType.industrialMonoSteel, dark: dark);
      final face = steel.face.map((c) => c.computeLuminance()).toList();
      expect((face.first - face.last).abs(), lessThan(0.05), reason: 'no shine across the letters');
      expect(BadgeMetal.of(HardwareEditionType.rawBrassPatina, dark: dark).face, steel.face);
    }
  });

  test('dark ink on a light chassis, light ink on a dark one', () {
    expect(BadgeMetal.of(HardwareEditionType.braunClassic, dark: false).face.first.computeLuminance(), lessThan(0.1));
    expect(BadgeMetal.of(HardwareEditionType.braunClassic, dark: true).face.first.computeLuminance(), greaterThan(0.5));
  });
}
