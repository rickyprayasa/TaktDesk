import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/audio/audio_service.dart';
import 'package:takt_desk/core/database/app_database.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/core/focus/focus_lock_service.dart';
import 'package:takt_desk/core/services/timer_background_service.dart';
import 'package:takt_desk/features/timer/domain/pomodoro_phase.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_controller.dart';

class _Lock extends FocusLockService {
  @override
  Future<bool> enableFocusLock() async => true;
  @override
  Future<bool> disableFocusLock() async => true;
}

class _Background extends TimerBackgroundService {
  @override
  Future<bool> start({
    required double remainingSeconds,
    required int targetMinutes,
    required PomodoroPhase phase,
    required int cycleCount,
    required String profileName,
    String alarmChimeId = 'braunBell',
    bool autoStartNext = false,
    int? sessionId,
  }) async =>
      true;

  @override
  Future<bool> stop() async => true;

  @override
  Future<void> showPaused({
    required double remainingSeconds,
    required int targetMinutes,
    required PomodoroPhase phase,
    required int cycleCount,
    required String profileName,
    String alarmChimeId = 'braunBell',
  }) async {}

  @override
  Future<void> clearPaused() async {}
}

/// Monastic Lockdown and the timer as one control (tester feedback 2026-12-10): engaging the lockdown starts the
/// focus countdown, releasing it by hand pauses a running focus. The countdown's own release at 00:00 does not.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;
  late ChronoDialController dial;
  late FocusLockController lock;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      audioServiceProvider.overrideWithValue(AudioService(isMock: true)),
      focusLockServiceProvider.overrideWithValue(_Lock()),
      timerBackgroundServiceProvider.overrideWithValue(_Background()),
    ]);
    dial = container.read(chronoDialProvider.notifier);
    lock = container.read(focusLockProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('engaging the lockdown starts the focus countdown', () async {
    expect(container.read(chronoDialProvider).isRunning, isFalse);
    await lock.engageLock();
    final s = container.read(chronoDialProvider);
    expect(s.isRunning, isTrue);
    expect(s.phase, PomodoroPhase.focus);
  });

  test('a dial standing on a break gives way to focus when the lockdown engages', () async {
    dial.setPhase(PomodoroPhase.shortBreak);
    await lock.engageLock();
    final s = container.read(chronoDialProvider);
    expect(s.phase, PomodoroPhase.focus);
    expect(s.isRunning, isTrue);
  });

  test('a paused focus resumes where it stood', () async {
    dial.start();
    dial.tick(120);
    dial.pause();
    final left = container.read(chronoDialProvider).remainingSeconds;
    await lock.engageLock();
    final s = container.read(chronoDialProvider);
    expect(s.isRunning, isTrue);
    expect(s.remainingSeconds, closeTo(left, 1));
  });

  test('a running timer is left alone', () async {
    dial.setPhase(PomodoroPhase.shortBreak);
    dial.start();
    await lock.engageLock();
    final s = container.read(chronoDialProvider);
    expect(s.phase, PomodoroPhase.shortBreak);
    expect(s.isRunning, isTrue);
  });

  test('releasing the lockdown by hand pauses a running focus, minutes kept', () async {
    await lock.engageLock();
    dial.tick(300);
    await lock.completeUnlock();
    final s = container.read(chronoDialProvider);
    expect(container.read(focusLockProvider).isLocked, isFalse);
    expect(s.isRunning, isFalse);
    expect(s.phase, PomodoroPhase.focus);
    expect(s.remainingSeconds, closeTo(s.targetMinutes * 60.0 - 300, 1)); // pause flushes a few real ms
  });

  test('releasing the lockdown during a break keeps the break running', () async {
    dial.setPhase(PomodoroPhase.shortBreak);
    dial.start();
    await lock.engageLock();
    await lock.completeUnlock();
    expect(container.read(chronoDialProvider).isRunning, isTrue);
  });

  test("the countdown's own release at 00:00 does not pause anything", () async {
    await lock.engageLock();
    await lock.completeUnlock(byTimer: true);
    expect(container.read(focusLockProvider).isLocked, isFalse);
    expect(container.read(chronoDialProvider).isRunning, isTrue);
  });
}
