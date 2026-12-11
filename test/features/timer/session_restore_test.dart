import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/audio/audio_service.dart';
import 'package:takt_desk/core/database/app_database.dart';
import 'package:takt_desk/core/services/timer_background_service.dart';
import 'package:takt_desk/features/timer/domain/live_session.dart';
import 'package:takt_desk/features/timer/domain/pomodoro_phase.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_controller.dart';

/// The native timer service: what it reports, what it is asked to start.
class _Native extends TimerBackgroundService {
  NativeTimerStatus? reported;
  final List<({double remaining, int? sessionId})> starts = [];
  List<({DateTime startedAt, int targetMinutes})> pending = [];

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
  }) async {
    starts.add((remaining: remainingSeconds, sessionId: sessionId));
    return true;
  }

  @override
  Future<bool> stop() async => true;

  @override
  Future<NativeTimerStatus?> status() async => reported;

  @override
  Future<List<({DateTime startedAt, int targetMinutes})>> takePendingSessions() async {
    final taken = pending;
    pending = [];
    return taken;
  }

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

/// Tester report 2026-12-11: the session was lost when the app was minimised (and killed in the background) or
/// swiped away from recents. Where the dial stands is now saved and put back when the app opens again.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _Native native;
  late MemoryLiveSessionStore store;
  late ChronoDialController dial;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    native = _Native();
    store = MemoryLiveSessionStore();
    dial = ChronoDialController(AudioService(isMock: true), db, null, null, null, native, store);
  });

  tearDown(() async {
    if (dial.mounted) dial.dispose();
    await db.close();
  });

  Future<List<TimerSession>> sessionsSoon({int expect = 1}) async {
    for (var i = 0; i < 50; i++) {
      final rows = await db.select(db.timerSessions).get();
      if (rows.length >= expect) return rows;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return db.select(db.timerSessions).get();
  }

  LiveSession running({
    required Duration endsIn,
    PomodoroPhase phase = PomodoroPhase.focus,
    int cycle = 2,
    int target = 25,
    DateTime? startedAt,
    int? nativeId = 7,
  }) =>
      LiveSession(
        phase: phase,
        cycleCount: cycle,
        targetMinutes: target,
        running: true,
        remainingSeconds: 0,
        endsAt: DateTime.now().add(endsIn),
        startedAt: startedAt,
        nativeSessionId: nativeId,
      );

  group('a session that was running', () {
    test('comes back running with the time it has left, and the timer service is started again', () async {
      store.saved = running(endsIn: const Duration(minutes: 10));
      await dial.restoreSession();
      final s = dial.state;
      expect(s.isRunning, isTrue);
      expect(s.phase, PomodoroPhase.focus);
      expect(s.cycleCount, 2);
      expect(s.remainingSeconds, closeTo(600, 2));
      expect(native.starts, hasLength(1));
      expect(native.starts.single.remaining, closeTo(600, 2));
    });

    test('takes the exact time from a timer service that outlived the app, without restarting it', () async {
      store.saved = running(endsIn: const Duration(minutes: 10));
      native.reported = const NativeTimerStatus(remainingSeconds: 590, running: true, sessionId: 7);
      await dial.restoreSession();
      expect(dial.state.isRunning, isTrue);
      expect(dial.state.remainingSeconds, 590);
      expect(native.starts, isEmpty);
    });

    test('the timer service having rung its end counts over a wall clock a few seconds behind', () async {
      store.saved = running(endsIn: const Duration(seconds: 3));
      native.reported = const NativeTimerStatus(remainingSeconds: -1, running: false, sessionId: 7);
      await dial.restoreSession();
      expect(dial.state.isRunning, isFalse);
      expect(dial.state.phase, PomodoroPhase.shortBreak);
      expect(native.starts, isEmpty, reason: 'it must not ring a second time');
    });

    test('that ran out while the app was closed counts once, and the dial stands on the break', () async {
      final began = DateTime.now().subtract(const Duration(minutes: 30));
      store.saved = running(endsIn: const Duration(minutes: -5), startedAt: began);
      await dial.restoreSession();
      final s = dial.state;
      expect(s.isRunning, isFalse);
      expect(s.phase, PomodoroPhase.shortBreak);
      expect(s.cycleCount, 2);
      expect(s.remainingSeconds, 5 * 60);
      final rows = await sessionsSoon();
      expect(rows, hasLength(1));
      expect(rows.single.isFinished, isTrue);
      expect(rows.single.elapsedSeconds, 25 * 60);
      expect(rows.single.startedAt.difference(began).inSeconds.abs(), lessThanOrEqualTo(1)); // stored to the second
      expect(native.starts, isEmpty);
    });

    test('is not counted twice when the timer service already recorded it at its end', () async {
      final saved = running(endsIn: const Duration(minutes: -5));
      store.saved = saved;
      native.pending = [(startedAt: saved.endsAt!.subtract(const Duration(minutes: 25)), targetMinutes: 25)];
      await dial.restoreSession();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(await db.select(db.timerSessions).get(), hasLength(1));
      expect(dial.state.phase, PomodoroPhase.shortBreak);
    });

    test('the last focus of the cycle leads to the long break; a break that ran out leads to focus', () async {
      store.saved = running(endsIn: const Duration(minutes: -1), cycle: 4);
      await dial.restoreSession();
      expect(dial.state.phase, PomodoroPhase.longBreak);

      dial.dispose();
      dial = ChronoDialController(AudioService(isMock: true), db, null, null, null, native, store);
      store.saved = running(endsIn: const Duration(minutes: -1), phase: PomodoroPhase.shortBreak, cycle: 2, target: 5);
      await dial.restoreSession();
      expect(dial.state.phase, PomodoroPhase.focus);
      expect(dial.state.cycleCount, 3);
      expect(dial.state.isRunning, isFalse);
    });
  });

  test('a paused focus comes back paused, and its session goes on from its first start', () async {
    final began = DateTime.now().subtract(const Duration(minutes: 20));
    store.saved = LiveSession(
      phase: PomodoroPhase.focus,
      cycleCount: 3,
      targetMinutes: 25,
      running: false,
      remainingSeconds: 900,
      startedAt: began,
    );
    await dial.restoreSession();
    expect(dial.state.isRunning, isFalse);
    expect(dial.state.remainingSeconds, 900);
    expect(dial.state.cycleCount, 3);

    dial.reset(); // abandoning it records the 10 minutes focused, from when it began
    final rows = await sessionsSoon();
    expect(rows.single.isFinished, isFalse);
    expect(rows.single.elapsedSeconds, 600);
    expect(rows.single.startedAt.difference(began).inSeconds.abs(), lessThanOrEqualTo(1)); // stored to the second
  });

  test('a dial standing on a break keeps its place in the cycle', () async {
    store.saved = const LiveSession(
      phase: PomodoroPhase.longBreak,
      cycleCount: 4,
      targetMinutes: 15,
      running: false,
      remainingSeconds: 15 * 60,
    );
    await dial.restoreSession();
    expect(dial.state.phase, PomodoroPhase.longBreak);
    expect(dial.state.cycleCount, 4);
    expect(dial.state.remainingSeconds, 15 * 60);
  });

  test('every real change is saved, not every second', () async {
    await dial.restoreSession();
    dial.start();
    await dial.sessionWrites;
    var saved = store.saved!;
    expect(saved.running, isTrue);
    expect(saved.endsAt!.difference(DateTime.now()).inSeconds, closeTo(1500, 2));
    expect(saved.nativeSessionId, native.starts.last.sessionId);
    expect(saved.startedAt, isNotNull);

    // Five seconds of a running clock: the time left falls, the end time stays, nothing is written.
    var now = DateTime.now();
    final writes = store.writes;
    await withClock(Clock(() => now), () async {
      for (var i = 0; i < 5; i++) {
        now = now.add(const Duration(seconds: 1));
        dial.tick(1);
      }
      await dial.sessionWrites;
    });
    expect(store.writes, writes, reason: 'the end time does not move while it runs');

    dial.pause();
    await dial.sessionWrites;
    saved = store.saved!;
    expect(saved.running, isFalse);
    expect(saved.remainingSeconds, closeTo(1495, 1));

    dial.reset();
    await dial.sessionWrites;
    expect(store.saved!.remainingSeconds, 1500);
    expect(store.saved!.startedAt, isNull);
  });

  test('nothing is written before the saved session was read back', () async {
    final saved = running(endsIn: const Duration(minutes: 10));
    store.saved = saved;
    dial.setTargetMinutes(30); // e.g. the profile restore at launch
    await dial.sessionWrites;
    expect(store.writes, 0);
    expect(store.saved, same(saved));
  });

  test('a START that came first (a widget at launch) wins over the saved session', () async {
    store.saved = const LiveSession(
      phase: PomodoroPhase.focus,
      cycleCount: 2,
      targetMinutes: 25,
      running: false,
      remainingSeconds: 900,
    );
    expect(dial.isSessionRestored, isFalse);
    dial.start();
    await dial.restoreSession();
    expect(dial.isSessionRestored, isTrue);
    expect(dial.state.isRunning, isTrue);
    expect(dial.state.remainingSeconds, closeTo(1500, 2));
    await dial.sessionWrites;
    expect(store.saved!.running, isTrue);
  });

  group('the session file', () {
    late Directory dir;
    setUp(() async => dir = await Directory.systemTemp.createTemp('zykl_live_session'));
    tearDown(() => dir.delete(recursive: true));

    test('round-trips a session', () async {
      final file = FileLiveSessionStore(() async => dir);
      expect(await file.read(), isNull);
      final end = DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch + 600000);
      await file.write(LiveSession(
        phase: PomodoroPhase.shortBreak,
        cycleCount: 3,
        targetMinutes: 5,
        running: true,
        remainingSeconds: 120,
        endsAt: end,
        taskId: 4,
        nativeSessionId: 99,
      ));
      final back = (await file.read())!;
      expect(back.phase, PomodoroPhase.shortBreak);
      expect(back.cycleCount, 3);
      expect(back.targetMinutes, 5);
      expect(back.running, isTrue);
      expect(back.endsAt, end);
      expect(back.taskId, 4);
      expect(back.nativeSessionId, 99);
    });

    test('a damaged file is ignored, the app still opens', () async {
      await File('${dir.path}/live_session.json').writeAsString('{"phase": "focus", "cycle": ');
      expect(await FileLiveSessionStore(() async => dir).read(), isNull);
      await File('${dir.path}/live_session.json').writeAsString('{"phase": "nap", "cycle": 1}');
      expect(await FileLiveSessionStore(() async => dir).read(), isNull);
    });
  });
}
