import 'package:drift/drift.dart';

class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 140)();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Focus time spent on this slip: each focus session counts for the top open slip when it started (schema v11).
  IntColumn get focusSeconds => integer().withDefault(const Constant(0))();

  /// Purged from the archive drawer but kept, hidden, because focus sessions counted for it: Focus Analytics (TOP
  /// SLIPS) still shows its name (schema v19). A slip that never took any focus is deleted outright instead.
  BoolColumn get isPurged => boolean().withDefault(const Constant(false))();
}
