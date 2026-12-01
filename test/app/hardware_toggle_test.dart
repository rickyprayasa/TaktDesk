import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/widgets/hardware_toggle.dart';
import 'package:takt_desk/core/audio/hardware_sound.dart';
import 'package:takt_desk/core/audio/sound_effect.dart';

void main() {
  Future<List<bool>> pumpToggle(WidgetTester tester, bool value, {bool enabled = true}) async {
    final changes = <bool>[];
    var current = value;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: StatefulBuilder(
            builder: (context, setState) => HardwareToggle(
              key: const ValueKey('toggle'),
              value: current,
              onChanged: enabled
                  ? (v) => setState(() {
                        current = v;
                        changes.add(v);
                      })
                  : null,
            ),
          ),
        ),
      ),
    ));
    return changes;
  }

  testWidgets('a tap flips it, and again flips it back', (tester) async {
    final changes = await pumpToggle(tester, false);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
  });

  testWidgets('a flick sets it the way it was thrown', (tester) async {
    final changes = await pumpToggle(tester, false);
    await tester.fling(find.byKey(const ValueKey('toggle')), const Offset(-30, 0), 400);
    await tester.pumpAndSettle();
    expect(changes, isEmpty, reason: 'already off');
    await tester.fling(find.byKey(const ValueKey('toggle')), const Offset(30, 0), 400);
    await tester.pumpAndSettle();
    expect(changes, [true]);
  });

  testWidgets('pushed slowly, the knob goes where it is let go', (tester) async {
    final changes = await pumpToggle(tester, false);
    await tester.timedDrag(find.byKey(const ValueKey('toggle')), const Offset(30, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(changes, [true], reason: 'let go past the middle');
    await tester.timedDrag(find.byKey(const ValueKey('toggle')), const Offset(-30, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
  });

  testWidgets('if the owner refuses the change, it settles back', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: HardwareToggle(key: const ValueKey('toggle'), value: false, onChanged: (_) => calls++),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    expect(calls, 2, reason: 'still off, so a tap asks to turn it on again');
  });

  testWidgets('disabled, it does nothing', (tester) async {
    final changes = await pumpToggle(tester, true, enabled: false);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
  });

  testWidgets('reads as a switch to a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    final changes = await pumpToggle(tester, false);
    final node = tester.getSemantics(find.byKey(const ValueKey('toggle')));
    expect(node, isSemantics(hasToggledState: true, isToggled: false, hasTapAction: true));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    handle.dispose();
  });

  testWidgets('the switch clicks when the knob lands, once per throw', (tester) async {
    final played = <SoundEffect>[];
    HardwareSound.player = played.add;
    addTearDown(() => HardwareSound.player = null);
    await pumpToggle(tester, false);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pump(const Duration(milliseconds: 40));
    expect(played, isEmpty, reason: 'not yet landed');
    await tester.pumpAndSettle();
    expect(played, [SoundEffect.toggleThrow]);
    await tester.tap(find.byKey(const ValueKey('toggle')));
    await tester.pumpAndSettle();
    expect(played, [SoundEffect.toggleThrow, SoundEffect.toggleThrow]);
  });
}
