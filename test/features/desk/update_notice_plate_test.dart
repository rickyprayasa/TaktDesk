import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/database/app_database.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/core/focus/focus_lock_service.dart';
import 'package:takt_desk/core/update/app_update_controller.dart';
import 'package:takt_desk/core/update/app_update_service.dart';
import 'package:takt_desk/features/desk/presentation/widgets/update_notice_plate.dart';

import '../../core/update/fake_app_update_service.dart';

class _Lock extends FocusLockService {
  @override
  Future<bool> enableFocusLock() async => true;
  @override
  Future<bool> disableFocusLock() async => true;
  @override
  Future<bool> isNotificationPolicyAccessGranted() async => true;
}

void main() {
  testWidgets('the desk notice offers the update, shows the download, then RESTART; hidden in a lockdown',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final play = FakeAppUpdateService(flexibleUpdate);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      focusLockServiceProvider.overrideWithValue(_Lock()),
      appUpdateServiceProvider.overrideWithValue(play),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: UpdateNoticePlate())),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('update_notice_plate')), findsNothing, reason: 'not checked yet');

    await container.read(appUpdateProvider.notifier).check();
    await tester.pumpAndSettle();
    expect(find.text('A NEW VERSION IS ON GOOGLE PLAY'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('update_action')));
    await tester.pumpAndSettle();
    expect(play.started, [false]);
    play.progressCtl.add(const InstallProgress('downloading', 42, 100));
    await tester.pumpAndSettle();
    expect(find.text('DOWNLOADING… 42%'), findsOneWidget);
    expect(find.byKey(const ValueKey('update_action')), findsNothing, reason: 'nothing to press while it downloads');

    play.progressCtl.add(const InstallProgress('downloaded', 100, 100));
    await tester.pumpAndSettle();
    expect(find.text('RESTART'), findsOneWidget);

    await container.read(focusLockProvider.notifier).engageLock();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('update_notice_plate')), findsNothing, reason: 'never during a lockdown');
    await container.read(focusLockProvider.notifier).completeUnlock();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('update_action')));
    await tester.pumpAndSettle();
    expect(play.completed, 1);
  });

  testWidgets('LATER puts the notice away', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      focusLockServiceProvider.overrideWithValue(_Lock()),
      appUpdateServiceProvider.overrideWithValue(FakeAppUpdateService(flexibleUpdate)),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: UpdateNoticePlate())),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await container.read(appUpdateProvider.notifier).check();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('update_later')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('update_notice_plate')), findsNothing);
  });

  testWidgets('fits a 360 px phone in every state', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final play = FakeAppUpdateService(flexibleUpdate);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      focusLockServiceProvider.overrideWithValue(_Lock()),
      appUpdateServiceProvider.overrideWithValue(play),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Scaffold(body: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UpdateNoticePlate())),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await container.read(appUpdateProvider.notifier).check();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await container.read(appUpdateProvider.notifier).update();
    play.progressCtl.add(const InstallProgress('downloading', 42, 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    play.progressCtl.add(const InstallProgress('downloaded', 100, 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
