import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/widgets/hardware_toggle.dart';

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
    expect(node, containsSemantics(hasToggledState: true, isToggled: false, hasTapAction: true));
    tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    handle.dispose();
  });
}
