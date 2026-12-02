import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/database/app_database.dart';
import 'package:takt_desk/features/timer/domain/pomodoro_phase.dart';
import 'package:takt_desk/features/timer/domain/pomodoro_profile.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_controller.dart';

/// #15 (WhatsApp tester, 2026-12-02): a CUSTOM rhythm, or any preset, must survive an app restart.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// A fresh app start on the same database: a new controller that restores what was saved.
  Future<ChronoDialController> start() async {
    final c = ChronoDialController(null, db);
    await c.restoreProfile();
    return c;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  test('a fresh install starts on 25/5', () async {
    final c = await start();
    addTearDown(c.dispose);
    expect(c.state.profile, PomodoroProfile.classic);
    expect(c.state.targetMinutes, 25);
    await settle();
  });

  test('a CUSTOM rhythm comes back after a restart, with its own minutes', () async {
    final first = await start();
    first.updateCustomDurations(
        focusMinutes: 40, shortBreakMinutes: 8, longBreakMinutes: 20, longBreakInterval: 3, activate: true);
    await settle();
    first.dispose();

    final again = await start();
    addTearDown(again.dispose);
    expect(again.state.profile.type, PomodoroProfileType.custom);
    expect(again.state.profile.focusMinutes, 40);
    expect(again.state.profile.shortBreakMinutes, 8);
    expect(again.state.profile.longBreakMinutes, 20);
    expect(again.state.profile.longBreakInterval, 3);
    expect(again.state.targetMinutes, 40);
    expect(again.state.remainingSeconds, 40 * 60);
    expect(again.state.phase, PomodoroPhase.focus);
  });

  test('a preset is remembered too, and the CUSTOM minutes are kept for later', () async {
    final first = await start();
    first.updateCustomDurations(focusMinutes: 35, activate: true);
    first.setProfile(PomodoroProfile.monastic);
    await settle();
    first.dispose();

    final again = await start();
    addTearDown(again.dispose);
    expect(again.state.profile, PomodoroProfile.monastic);
    expect(again.state.targetMinutes, 50);
    expect(again.state.customProfile.focusMinutes, 35, reason: 'CUSTOM keeps its own minutes');
  });

  test('nothing is overwritten before the saved rhythm is restored', () async {
    final first = await start();
    first.setProfile(PomodoroProfile.sprint);
    await settle();
    first.dispose();

    // A controller that never restored (e.g. a test or a provider that is torn down at once) changes state...
    final unrestored = ChronoDialController(null, db);
    unrestored.setProfile(PomodoroProfile.classic);
    await settle();
    unrestored.dispose();

    final again = await start();
    addTearDown(again.dispose);
    expect(again.state.profile, PomodoroProfile.sprint, reason: '...but writes nothing');
  });
}
