import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'pomodoro_phase.dart';

/// Where the dial stood, saved so it survives the app being closed: swiped away from recents, or killed in the
/// background by the system (some phones do this within minutes). Before, a running or paused session only lived in
/// memory and the dial came back at 25:00 (tester report 2026-12-11).
@immutable
class LiveSession {
  const LiveSession({
    required this.phase,
    required this.cycleCount,
    required this.targetMinutes,
    required this.running,
    required this.remainingSeconds,
    this.endsAt,
    this.startedAt,
    this.taskId,
    this.nativeSessionId,
  });

  final PomodoroPhase phase;
  final int cycleCount;
  final int targetMinutes;
  final bool running;

  /// Time left when saved: exact for a paused or standing dial; for a running one [endsAt] counts.
  final double remainingSeconds;

  /// Wall-clock end of a running countdown.
  final DateTime? endsAt;

  /// When the session began (the first start, before any pause), for the session record.
  final DateTime? startedAt;

  /// The slip a focus session counts for.
  final int? taskId;

  /// Id of the native countdown, to recognise it if the timer service outlived the app.
  final int? nativeSessionId;

  Map<String, Object?> toJson() => {
        'v': 1,
        'phase': phase.name,
        'cycle': cycleCount,
        'target': targetMinutes,
        'running': running,
        'remaining': remainingSeconds,
        if (endsAt != null) 'endsAt': endsAt!.millisecondsSinceEpoch,
        if (startedAt != null) 'startedAt': startedAt!.millisecondsSinceEpoch,
        if (taskId != null) 'taskId': taskId,
        if (nativeSessionId != null) 'nativeId': nativeSessionId,
      };

  /// Null for anything unreadable: a damaged file must never stop the app from opening.
  static LiveSession? fromJson(Object? json) {
    if (json is! Map) return null;
    final phase = PomodoroPhase.values.asNameMap()[json['phase']];
    final cycle = json['cycle'];
    final target = json['target'];
    final running = json['running'];
    final remaining = json['remaining'];
    if (phase == null || cycle is! int || target is! int || running is! bool || remaining is! num) return null;
    if (target < 1 || target > 90 || cycle < 1) return null;
    DateTime? time(Object? v) => v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
    final endsAt = time(json['endsAt']);
    if (running && endsAt == null) return null;
    final taskId = json['taskId'];
    final nativeId = json['nativeId'];
    return LiveSession(
      phase: phase,
      cycleCount: cycle,
      targetMinutes: target,
      running: running,
      remainingSeconds: remaining.toDouble().clamp(0.0, target * 60.0),
      endsAt: endsAt,
      startedAt: time(json['startedAt']),
      taskId: taskId is int ? taskId : null,
      nativeSessionId: nativeId is int ? nativeId : null,
    );
  }
}

abstract class LiveSessionStore {
  Future<LiveSession?> read();
  Future<void> write(LiveSession session);
}

/// One small JSON file in the app's private support folder, replaced atomically (write a temp file, then rename).
class FileLiveSessionStore implements LiveSessionStore {
  FileLiveSessionStore([this._directory]);

  final Future<Directory> Function()? _directory;

  Future<File> _file() async =>
      File('${(await (_directory ?? getApplicationSupportDirectory)()).path}/live_session.json');

  @override
  Future<LiveSession?> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      return LiveSession.fromJson(jsonDecode(await file.readAsString()));
    } catch (e) {
      debugPrint('ZYKL: live session not read: $e');
      return null;
    }
  }

  @override
  Future<void> write(LiveSession session) async {
    try {
      final file = await _file();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(session.toJson()), flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      debugPrint('ZYKL: live session not saved: $e');
    }
  }
}

/// For tests.
class MemoryLiveSessionStore implements LiveSessionStore {
  MemoryLiveSessionStore([this.saved]);

  LiveSession? saved;
  int writes = 0;

  @override
  Future<LiveSession?> read() async => saved;

  @override
  Future<void> write(LiveSession session) async {
    saved = session;
    writes++;
  }
}

final liveSessionStoreProvider = Provider<LiveSessionStore>((ref) => FileLiveSessionStore());
