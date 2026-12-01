import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/widgets/hardware_key.dart';
import 'package:takt_desk/core/audio/hardware_sound.dart';
import 'package:takt_desk/core/audio/sound_effect.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 160, child: child)))),
      );

  testWidgets('a key fires on tap, sinks while held, and does nothing when disabled', (tester) async {
    var presses = 0;
    await pump(tester, HardwareKey(key: const ValueKey('k'), onPressed: () => presses++, child: const Text('GO')));
    final before = tester.getTopLeft(find.text('GO'));
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('k'))));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('GO')).dy, greaterThan(before.dy), reason: 'the cap sinks under the finger');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(tester.getTopLeft(find.text('GO')).dy, before.dy);

    await pump(tester, const HardwareKey(key: ValueKey('k'), onPressed: null, child: Text('GO')));
    await tester.tap(find.byKey(const ValueKey('k')));
    await tester.pumpAndSettle();
    expect(presses, 1);
  });

  testWidgets('a selected key reads as selected', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
        tester,
        HardwareKey(
            key: const ValueKey('k'), onPressed: () {}, selected: true, lamp: true, child: const Text('5 MIN')));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('k'))),
      isSemantics(isButton: true, isSelected: true, isEnabled: true, hasTapAction: true, label: '5 MIN'),
    );
    handle.dispose();
  });

  testWidgets('round button fires, and not when disabled', (tester) async {
    var presses = 0;
    await pump(tester, HardwareRoundButton(key: const ValueKey('plus'), icon: Icons.add, onPressed: () => presses++));
    await tester.tap(find.byKey(const ValueKey('plus')));
    await tester.pumpAndSettle();
    expect(presses, 1);
    await pump(tester, const HardwareRoundButton(key: ValueKey('plus'), icon: Icons.add, onPressed: null));
    await tester.tap(find.byKey(const ValueKey('plus')));
    await tester.pumpAndSettle();
    expect(presses, 1);
  });

  testWidgets('pilot lamp reports on/off like a radio', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const HardwarePilotLamp(key: ValueKey('lamp'), on: true));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('lamp'))),
      isSemantics(hasCheckedState: true, isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    handle.dispose();
  });

  testWidgets('keys and round buttons play their own click, once, unless the caller gives the feedback',
      (tester) async {
    final played = <SoundEffect>[];
    HardwareSound.player = played.add;
    addTearDown(() => HardwareSound.player = null);

    await pump(tester, HardwareKey(key: const ValueKey('k'), onPressed: () {}, child: const Text('GO')));
    await tester.tap(find.byKey(const ValueKey('k')));
    await tester.pumpAndSettle();
    expect(played, [SoundEffect.keyPress]);

    await pump(tester, HardwareKey(key: const ValueKey('k'), onPressed: () {}, haptic: false, child: const Text('GO')));
    await tester.tap(find.byKey(const ValueKey('k')));
    await tester.pumpAndSettle();
    expect(played, [SoundEffect.keyPress], reason: 'the caller clicks itself');

    await pump(tester, HardwareRoundButton(key: const ValueKey('r'), icon: Icons.add, onPressed: () {}));
    await tester.tap(find.byKey(const ValueKey('r')));
    await tester.pumpAndSettle();
    expect(played, [SoundEffect.keyPress, SoundEffect.buttonPress]);

    await pump(tester, const HardwareRoundButton(key: ValueKey('r'), icon: Icons.add, onPressed: null));
    await tester.tap(find.byKey(const ValueKey('r')));
    await tester.pumpAndSettle();
    expect(played.length, 2, reason: 'a disabled button is silent');
  });
}
