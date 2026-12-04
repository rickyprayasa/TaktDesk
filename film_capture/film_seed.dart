// Shared history seeds for the film captures (content clips and stills).
import 'package:drift/drift.dart' show Value;
import 'package:takt_desk/core/database/app_database.dart';

/// Most of a year of focus (early March to the real today) for the YEAR heatmap: weekdays busier than weekends,
/// a few days off, today's goal met. Dated from the real today (the analytics queries use DateTime.now()), and the
/// goal met on the film clock's day too: the spec plate and the telemetry slip read "today" from package:clock.
Future<void> seedYear(AppDatabase db, DateTime filmNow) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final filmDay = DateTime(filmNow.year, filmNow.month, filmNow.day);
  var i = 0;
  for (var d = DateTime(now.year, 3, 2); !d.isAfter(today); d = DateTime(d.year, d.month, d.day + 1), i++) {
    var n = const [0, 4, 5, 3, 5, 4, 1, 0][d.weekday];
    if (i % 13 == 5 || i % 29 == 11) n = 0; // days off
    if (i % 7 == 2 || i % 11 == 3) n += 2; // long days
    if (d == today || d == filmDay) n = 4;
    for (var c = 0; c < n; c++) {
      final start = d.add(Duration(hours: (d == filmDay ? 5 : 8) + c, minutes: 10));
      final id = await db.recordTimerSession(
        targetMinutes: 25,
        elapsedSeconds: 25 * 60,
        isFinished: true,
        startedAt: start,
      );
      // recordTimerSession stamps the real wall clock as the end; the telemetry slip prints it.
      await (db.update(db.timerSessions)..where((t) => t.id.equals(id)))
          .write(TimerSessionsCompanion(finishedAt: Value(start.add(const Duration(minutes: 25)))));
    }
  }
}
