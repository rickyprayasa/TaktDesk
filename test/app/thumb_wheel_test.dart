import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/widgets/thumb_wheel.dart';

void main() {
  Future<List<double>> pumpWheel(WidgetTester tester, double value, {List<double>? ends}) async {
    final changes = <double>[];
    var current = value;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) => ThumbWheel(
                key: const ValueKey('wheel'),
                value: current,
                onChanged: (v) => setState(() {
                  current = v;
                  changes.add(v);
                }),
                onChangeEnd: ends?.add,
              ),
            ),
          ),
        ),
      ),
    ));
    return changes;
  }

  testWidgets('dragging left raises the value in 5% detents; dragging right lowers it', (tester) async {
    final ends = <double>[];
    final changes = await pumpWheel(tester, 0.5, ends: ends);
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(-66, 0));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.65, 1e-9), reason: '66 px = 3 detents of 22 px');
    expect(changes.map((v) => (v * 100).round() % 5), everyElement(0));
    expect(ends.single, closeTo(0.65, 1e-9));

    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.2, 1e-9), reason: '200 px = 9 detents');
  });

  testWidgets('stops at 0 and 100', (tester) async {
    final changes = await pumpWheel(tester, 0.9);
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(changes.last, 1.0);
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(2000, 0));
    await tester.pumpAndSettle();
    expect(changes.last, 0.0);
  });

  testWidgets('a tap on either side moves one step', (tester) async {
    final changes = await pumpWheel(tester, 0.5);
    final rect = tester.getRect(find.byKey(const ValueKey('wheel')));
    await tester.tapAt(rect.centerRight - const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.55, 1e-9));
    await tester.tapAt(rect.centerLeft + const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.5, 1e-9));
  });

  testWidgets('screen readers get a slider with its percentage and step actions', (tester) async {
    final handle = tester.ensureSemantics();
    final changes = await pumpWheel(tester, 0.8);
    final node = tester.getSemantics(find.byKey(const ValueKey('wheel')));
    expect(node.value, '80%');
    expect(node.increasedValue, '85%');
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.85, 1e-9));
    handle.dispose();
  });

  testWidgets('upright (vinyl deck): pushing up and tapping the upper half raise the level', (tester) async {
    final changes = <double>[];
    var current = 0.5;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 24,
            height: 155,
            child: StatefulBuilder(
              builder: (context, setState) => ThumbWheel(
                key: const ValueKey('wheel'),
                axis: Axis.vertical,
                height: 24,
                pixelsPerStep: 14,
                value: current,
                onChanged: (v) => setState(() {
                  current = v;
                  changes.add(v);
                }),
              ),
            ),
          ),
        ),
      ),
    ));
    final wheel = find.byKey(const ValueKey('wheel'));
    expect(tester.getSize(wheel), const Size(24, 155));

    await tester.drag(wheel, const Offset(0, -42));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.65, 1e-9), reason: '42 px up = 3 detents of 14 px');

    await tester.drag(wheel, const Offset(0, 84));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.35, 1e-9));

    final rect = tester.getRect(wheel);
    await tester.tapAt(rect.topCenter + const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.4, 1e-9));
    await tester.tapAt(rect.bottomCenter - const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(changes.last, closeTo(0.35, 1e-9));
  });

  testWidgets('every detent it clicks into calls onDetent once (the crown ratchet plays on it)', (tester) async {
    var clicks = 0;
    var current = 0.5;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, setState) => ThumbWheel(
                key: const ValueKey('wheel'),
                value: current,
                onChanged: (v) => setState(() => current = v),
                onDetent: () => clicks++,
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(-66, 0));
    await tester.pumpAndSettle();
    expect(current, closeTo(0.65, 1e-9));
    expect(clicks, 3, reason: 'three detents, three clicks');
    final rect = tester.getRect(find.byKey(const ValueKey('wheel')));
    await tester.tapAt(rect.centerRight - const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(clicks, 4, reason: 'a tap steps one detent');
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    final atTop = clicks;
    await tester.drag(find.byKey(const ValueKey('wheel')), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(clicks, atTop, reason: 'no click past the end stop');
  });
}
