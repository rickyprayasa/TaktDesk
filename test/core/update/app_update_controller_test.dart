import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/update/app_update_controller.dart';
import 'package:takt_desk/core/update/app_update_service.dart';

import 'fake_app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('not installed from Play: nothing to show', () async {
    final c = AppUpdateController(FakeAppUpdateService(AppUpdateInfo.unsupported));
    addTearDown(c.dispose);
    await c.check();
    expect(c.state.phase, UpdatePhase.unsupported);
    expect(c.state.hasNotice, isFalse);
  });

  test('up to date: nothing to show', () async {
    final c = AppUpdateController(FakeAppUpdateService(const AppUpdateInfo(availability: 'none')));
    addTearDown(c.dispose);
    await c.check();
    expect(c.state.phase, UpdatePhase.upToDate);
    expect(c.state.hasNotice, isFalse);
  });

  test('an update is offered, downloads in the background, then installs on RESTART', () async {
    final play = FakeAppUpdateService(flexibleUpdate);
    final c = AppUpdateController(play);
    addTearDown(c.dispose);
    await c.check();
    expect(c.state.phase, UpdatePhase.available);
    expect(c.state.versionCode, 13);
    expect(c.state.hasNotice, isTrue);
    expect(play.started, isEmpty, reason: 'a normal release waits for the owner');

    await c.update();
    expect(play.started, [false], reason: 'the flexible download');
    expect(c.state.phase, UpdatePhase.downloading);

    play.progressCtl.add(const InstallProgress('downloading', 40, 100));
    await pumpEventQueue();
    expect(c.state.progress, closeTo(0.4, 1e-9));

    c.later();
    expect(c.state.hasNotice, isFalse);
    play.progressCtl.add(const InstallProgress('downloaded', 100, 100));
    await pumpEventQueue();
    expect(c.state.phase, UpdatePhase.downloaded);
    expect(c.state.hasNotice, isTrue, reason: 'a finished download is news, even after LATER');

    await c.restart();
    expect(play.completed, 1);
    expect(c.state.phase, UpdatePhase.installing);
  });

  test('a critical release opens the full-screen update, but never during focus or a lockdown', () async {
    const critical = AppUpdateInfo(
      availability: 'available',
      versionCode: 14,
      flexibleAllowed: true,
      immediateAllowed: true,
      priority: 4,
    );
    final play = FakeAppUpdateService(critical);
    var busy = true;
    final c = AppUpdateController(play, busy: () => busy);
    addTearDown(c.dispose);
    await c.check();
    expect(play.started, isEmpty, reason: 'busy: offered on the notice instead');
    expect(c.state.phase, UpdatePhase.available);

    busy = false;
    await c.check(manual: true);
    expect(play.started, isEmpty, reason: 'a manual check never jumps into a full-screen update');
    await c.check();
    expect(play.started, [true]);
  });

  test('backing out of Play before anything downloads keeps the offer; a failure shows RETRY', () async {
    final play = FakeAppUpdateService(flexibleUpdate);
    final c = AppUpdateController(play);
    addTearDown(c.dispose);
    await c.check();
    await c.update();
    play.flowCtl.add('cancelled');
    await pumpEventQueue();
    expect(c.state.phase, UpdatePhase.available);

    play.startResult = false;
    await c.update();
    expect(c.state.phase, UpdatePhase.failed);
    expect(c.state.hasNotice, isTrue);
  });

  test('coming back to a download that finished meanwhile offers RESTART', () async {
    final play = FakeAppUpdateService(const AppUpdateInfo(availability: 'none'));
    final c = AppUpdateController(play);
    addTearDown(c.dispose);
    play.resumeCtl.add(const AppUpdateInfo(availability: 'available', versionCode: 13, installStatus: 'downloaded'));
    await pumpEventQueue();
    expect(c.state.phase, UpdatePhase.downloaded);
    expect(c.state.hasNotice, isTrue);
  });
}
