import 'package:drift/drift.dart';

class DeskPreferences extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get soundVolume => real().withDefault(const Constant(0.8))();
  BoolColumn get parallaxEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get activeAmbientTrackIndex => integer().withDefault(const Constant(0))();
  BoolColumn get foleyEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get hapticsEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get selectedEdition => text().withDefault(const Constant('braunClassic'))();
  BoolColumn get isProSimulated => boolean().withDefault(const Constant(true))();
  TextColumn get alarmChimeId => text().withDefault(const Constant('braunBell'))();
  BoolColumn get autoUnlockMonastic => boolean().withDefault(const Constant(false))();
  BoolColumn get isDarkMode => boolean().withDefault(const Constant(true))();

  /// Completed focus cycles per day the user aims for (schema v8).
  IntColumn get dailyGoalCycles => integer().withDefault(const Constant(4))();

  /// Keep the screen on (dimmed when idle) while a timer runs (schema v9).
  BoolColumn get deskClockMode => boolean().withDefault(const Constant(false))();

  /// Start the next phase (break after focus, focus after break) as soon as one ends (schema v10).
  BoolColumn get autoStartNextPhase => boolean().withDefault(const Constant(false))();

  /// Hour (0..6) at which a new day starts for stats, streaks and analytics, for people who focus past midnight
  /// (schema v12).
  IntColumn get dayStartHour => integer().withDefault(const Constant(0))();

  /// Analytics weeks run Sunday..Saturday instead of Monday..Sunday (schema v12).
  BoolColumn get weekStartsOnSunday => boolean().withDefault(const Constant(false))();

  /// When the Play in-app review was requested (once per install, see ReviewPrompter; schema v13).
  DateTimeColumn get reviewAskedAt => dateTime().nullable()();

  /// The first-run walkthrough (rhythm + permissions) was finished or skipped (schema v14). Installs that already had
  /// data when v14 arrived are marked done by the migration, so only new users see it.
  BoolColumn get onboardingDone => boolean().withDefault(const Constant(false))();

  /// When this install first finished a focus session with Studio PRO (schema v15): the PRO survey counts from here.
  DateTimeColumn get proSeenAt => dateTime().nullable()();

  /// When the one-time "why Studio PRO" / "why the free desk" surveys were shown (SurveyPrompter; schema v15).
  DateTimeColumn get proSurveyAskedAt => dateTime().nullable()();
  DateTimeColumn get freeSurveyAskedAt => dateTime().nullable()();

  /// The running timer's click every N minutes: 1, 5 or 15; 0 = off (schema v16).
  IntColumn get minuteTickInterval => integer().withDefault(const Constant(1))();

  /// The record's level from the wheel on the vinyl deck, 0..1 of the master volume (schema v17).
  RealColumn get recordLevel => real().withDefault(const Constant(1.0))();

  /// The Pomodoro profile the dial was last set to: classic / monastic / sprint / custom; null = never chosen
  /// (schema v18). Restored when the app starts, so a CUSTOM rhythm survives a restart.
  TextColumn get activeProfile => text().nullable()();

  /// The CUSTOM rhythm's own minutes and long-break interval, kept even while a preset is active (schema v18).
  IntColumn get customFocusMinutes => integer().withDefault(const Constant(25))();
  IntColumn get customShortBreakMinutes => integer().withDefault(const Constant(5))();
  IntColumn get customLongBreakMinutes => integer().withDefault(const Constant(15))();
  IntColumn get customLongBreakInterval => integer().withDefault(const Constant(4))();

  /// What starts by itself when a phase ends: 0 nothing, 1 breaks only, 2 breaks and focus (schema v18). Replaces
  /// autoStartNextPhase (true became 2), which is kept in sync for older code paths.
  IntColumn get autoStartMode => integer().withDefault(const Constant(0))();
}
