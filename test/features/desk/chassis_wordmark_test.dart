import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/features/desk/presentation/widgets/chassis_wordmark.dart';

/// The ZYKL letters are thin satin steel on the chassis (owner 2026-12-16).
void main() {
  test('satin, not chrome: the brushed band stays soft', () {
    for (final dark in [true, false]) {
      final face = BadgeMetal.of(dark: dark).face.map((c) => c.computeLuminance()).toList();
      final spread = face.reduce((a, b) => a > b ? a : b) - face.reduce((a, b) => a < b ? a : b);
      expect(spread, lessThan(0.25), reason: 'no hard chrome horizon across the letters');
    }
  });

  test('dark steel on a light chassis, light steel on a dark one', () {
    for (final c in BadgeMetal.of(dark: false).face) {
      expect(c.computeLuminance(), lessThan(0.12));
    }
    for (final c in BadgeMetal.of(dark: true).face) {
      expect(c.computeLuminance(), greaterThan(0.4));
    }
  });
}
