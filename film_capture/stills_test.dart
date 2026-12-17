// High-resolution stills of the real ZYKL hardware for social images.
// One testWidgets per still; run ONE at a time (see run_stills.sh):
//
//   flutter test film_capture/stills_test.dart --plain-name 'still dial classic dark' \
//     --dart-define=FILM_DIR=$HOME/.cache/zykl-film/stills --dart-define=FILM_PR=4
//
// Output: $FILM_DIR/<name>.png (whole 384x800 phone at FILM_PR) plus
// <name>.json with the logical rect of each component on screen, so the
// image script can cut the dial, dispenser, vinyl or lockdown out exactly.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/core/database/app_database.dart';
import 'package:takt_desk/features/analytics/presentation/widgets/focus_analytics_dialog.dart';
import 'package:takt_desk/features/desk/presentation/desk_canvas_screen.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/features/desk/presentation/widgets/emergency_unlatch_widget.dart';
import 'package:takt_desk/features/opening/presentation/takt_opening_screen.dart';
import 'package:takt_desk/features/settings/presentation/settings_controller.dart';
import 'package:takt_desk/features/desk/presentation/widgets/monastic_switch_widget.dart';
import 'package:takt_desk/features/tasks/presentation/receipt_runner_controller.dart';
import 'package:takt_desk/features/tasks/presentation/receipt_runner_widget.dart';
import 'package:takt_desk/features/timer/domain/timer_state.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_controller.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_widget.dart';
import 'package:takt_desk/features/timer/presentation/widgets/crown_push_button.dart';
import 'package:takt_desk/features/vinyl/domain/vinyl_track.dart';
import 'package:takt_desk/features/vinyl/presentation/vinyl_controller.dart';
import 'package:takt_desk/features/vinyl/presentation/vinyl_player_widget.dart';
import 'package:takt_desk/features/vumeter/presentation/analog_vu_meter_widget.dart';

import 'film_scene.dart';
import 'film_seed.dart';

const _dir = String.fromEnvironment('FILM_DIR', defaultValue: '/tmp/zykl_stills');

const _editions = {
  'classic': HardwareEditionType.braunClassic,
  'cream': HardwareEditionType.braunAtelierCream,
  'bauhaus': HardwareEditionType.bauhausHeritage,
  'steel': HardwareEditionType.industrialMonoSteel,
  'titanium': HardwareEditionType.titaniumStealth,
  'brass': HardwareEditionType.rawBrassPatina,
  'walnut': HardwareEditionType.midCenturyWalnut,
  'carbon': HardwareEditionType.forgedCarbon,
  'obsidian': HardwareEditionType.obsidianCeramic,
  'copper': HardwareEditionType.copperHearthAsh,
  'racing': HardwareEditionType.britishRacingGreen,
  'indigo': HardwareEditionType.indigoAstronomical,
};

/// Saves the still and the on-screen rect of every component found.
Future<void> _shoot(FilmScene s, String name) async {
  await s.still('$_dir/$name.png');
  final parts = <String, Finder>{
    'dial': find.byType(ChronoDialWidget),
    'crown': find.byType(CrownPushButton),
    'dispenser': find.byType(ReceiptRunnerWidget),
    'vinyl': find.byType(VinylPlayerWidget),
    'vu': find.byType(AnalogVuMeterWidget),
    'lock_switch': find.byType(MonasticSwitchWidget),
    'unlatch': find.byType(EmergencyUnlatchWidget),
  };
  final rects = <String, List<double>>{};
  parts.forEach((k, f) {
    if (f.evaluate().isNotEmpty) {
      final r = s.tester.getRect(f.first);
      rects[k] = [r.left, r.top, r.width, r.height];
    }
  });
  File('$_dir/$name.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(rects));
  // ignore: avoid_print
  print('STILL: $_dir/$name.png ${rects.keys.join(',')}');
}

Future<void> _tapTab(FilmScene s, String label) async {
  var f = find.text(label);
  // Tablets (FILM_VIEW) show the dial beside the module, with only DISPENSER / VINYL tabs.
  if (f.evaluate().isEmpty && label == 'TASKS') f = find.text('DISPENSER');
  await s.tester.tap(f.first);
  await s.settle(1.2);
}

void _still(String name, HardwareEditionType edition, bool dark, Future<void> Function(FilmScene s) pose) {
  testWidgets('still $name', (t) => FilmScene.run(t, out: '$_dir/_frames/$name', dark: dark, edition: edition,
      script: (s) async {
    await pose(s);
    await _shoot(s, name);
  }));
}

/// Dial running, about 7 minutes in.
Future<void> _dial(FilmScene s) async {
  await s.act(() => s.read(chronoDialProvider.notifier).start());
  await s.settle(7 * 60 + 10, step: const Duration(seconds: 1));
  await s.settle(2.0);
  expect(s.read(chronoDialProvider).isRunning, isTrue);
}

/// Three tasks printed, the first stamped DONE.
Future<void> _tasks(FilmScene s) async {
  await _tapTab(s, 'TASKS');
  final runner = s.read(receiptRunnerProvider.notifier);
  for (final title in ['Finish the UI design', 'Reply to the studio', 'Read 20 pages']) {
    await s.act(() => s.tester.runAsync(() => runner.addTask(title)));
    await s.settle(1.2);
  }
  expect(s.read(receiptRunnerProvider).tasks, hasLength(3));
  await s.act(() => runner.stampDone(s.read(receiptRunnerProvider).tasks.first.id));
  await s.settle(1.6);
}

/// Record loaded (first piano record), needle down, platter spinning.
Future<void> _vinyl(FilmScene s, {int? track}) async {
  await _tapTab(s, 'VINYL');
  final vinyl = s.read(vinylProvider.notifier);
  final t = track ?? VinylTrack.drawer2Presets.first.index;
  await s.act(() => vinyl.selectTrack(t, isPro: true));
  await s.settle(0.8);
  await s.act(vinyl.dropNeedle);
  await s.settle(2.4);
  expect(s.read(vinylProvider).needleOnRecord, isTrue);
}

/// The deck at rest: tonearm parked on its post, the record drawer pulled out.
Future<void> _vinylRest(FilmScene s) async {
  await _tapTab(s, 'VINYL');
  expect(s.read(vinylProvider).needleOnRecord, isFalse);
  await s.tester.tap(find.byKey(const ValueKey('vinyl_drawer_1_handle')));
  await s.settle(1.2);
  // The next record in the drawer, still in its sleeve.
  await s.tester.tap(find.byKey(const ValueKey('drawer_1_next_disc')));
  await s.settle(1.0);
}

/// The tonearm half way over: lifted on its cue, swinging in from the rest post.
Future<void> _vinylSwing(FilmScene s) async {
  await _tapTab(s, 'VINYL');
  await s.act(s.read(vinylProvider.notifier).dropNeedle);
  await s.settle(0.62);
}

/// The print sheet up, a task typed on the slip.
Future<void> _taskSheet(FilmScene s) async {
  await _tapTab(s, 'TASKS');
  await s.tester.tap(find.byTooltip('Add task'));
  await s.settle(1.0);
  await s.tester.enterText(find.byType(TextField), 'Outline the launch post');
  await s.settle(0.6);
}

/// Store screenshot: a record playing, the drawer out on the next record in its sleeve.
Future<void> _vinylStore(FilmScene s) async {
  await _vinyl(s);
  await s.tester.tap(find.byKey(const ValueKey('vinyl_drawer_1_handle')));
  await s.settle(1.2);
  await s.tester.tap(find.byKey(const ValueKey('drawer_1_next_disc')));
  await s.settle(1.0);
}

/// A week of history (same as content_clips 'feat_analytics'), dated from the real today: the analytics
/// queries use DateTime.now().
Future<void> _seedWeek(AppDatabase db, DateTime _) async {
  final now = DateTime.now();
  final cyclesPerDay = [3, 4, 2, 5, 4, 3, 4]; // oldest -> today
  for (var d = 0; d < cyclesPerDay.length; d++) {
    final day = DateTime(now.year, now.month, now.day - (cyclesPerDay.length - 1 - d));
    for (var c = 0; c < cyclesPerDay[d]; c++) {
      await db.recordTimerSession(
        targetMinutes: 25,
        elapsedSeconds: 25 * 60,
        isFinished: true,
        startedAt: day.add(Duration(hours: 8 + c, minutes: 10)),
      );
    }
  }
}

/// Two slips torn off into the archive drawer, the drawer pulled out, one slip left on the roll.
Future<void> _archive(FilmScene s) async {
  await _tasks(s);
  final runner = s.read(receiptRunnerProvider.notifier);
  await s.act(() => runner.stampDone(s.read(receiptRunnerProvider).tasks[1].id));
  await s.settle(1.2);
  for (var i = 0; i < 2; i++) {
    await s.act(() => runner.tearTask(s.read(receiptRunnerProvider).tasks.first.id));
    await s.settle(1.2);
  }
  if (!s.read(receiptRunnerProvider).isArchiveOpen) await s.act(runner.toggleArchiveDrawer);
  await s.settle(1.4);
  expect(s.read(receiptRunnerProvider).tasks, hasLength(1));
}

/// Focusing with Lockdown engaged.
Future<void> _lock(FilmScene s) async {
  await s.act(() => s.read(chronoDialProvider.notifier).start());
  await s.settle(1.0);
  await s.tester.tap(find.byType(MonasticSwitchWidget).first);
  await s.settle(1.6);
  expect(s.read(focusLockProvider).isLocked, isTrue);
}

void main() {
  // Every edition: dial running (dark and light classic, the rest in their own light).
  _editions.forEach((key, e) {
    final darkFirst = !(key == 'cream' || key == 'bauhaus');
    _still('dial $key ${darkFirst ? 'dark' : 'light'}', e, darkFirst, _dial);
  });
  _still('dial classic light', HardwareEditionType.braunClassic, false, _dial);
  // The 35 s film's editions row alternates dark and light; its fourth phone is Raw Brass in light.
  _still('dial brass light', HardwareEditionType.rawBrassPatina, false, _dial);

  for (final dark in [true, false]) {
    final th = dark ? 'dark' : 'light';
    _still('tasks classic $th', HardwareEditionType.braunClassic, dark, _tasks);
    _still('vinyl classic $th', HardwareEditionType.braunClassic, dark, _vinyl);
    _still('lock classic $th', HardwareEditionType.braunClassic, dark, _lock);
    _still('vinyl rest classic $th', HardwareEditionType.braunClassic, dark, _vinylRest);
    _still('vinyl swing classic $th', HardwareEditionType.braunClassic, dark, _vinylSwing);
    _still('task sheet classic $th', HardwareEditionType.braunClassic, dark, _taskSheet);
  }
  _still('store vinyl classic dark', HardwareEditionType.braunClassic, true, _vinylStore);
  testWidgets('still store analytics classic dark', (t) => FilmScene.run(t, out: '$_dir/_frames/store analytics',
      dark: true, edition: HardwareEditionType.braunClassic, seed: _seedWeek, script: (s) async {
    await s.settle(0.8);
    unawaited(FocusAnalyticsDialog.show(s.tester.element(find.byType(DeskCanvasScreen))));
    await s.settle(1.8);
    await _shoot(s, 'store analytics classic dark');
  }));

  // Settings and Analytics in each edition's own colours (2026-12-17).
  for (final key in ['classic', 'walnut', 'carbon', 'indigo']) {
    for (final dark in [true, false]) {
      final th = dark ? 'dark' : 'light';
      _still('sheetcolors analytics $key $th', _editions[key]!, dark, (s) async {
        await s.settle(0.8);
        unawaited(FocusAnalyticsDialog.show(s.tester.element(find.byType(DeskCanvasScreen))));
        await s.settle(1.8);
      });
      _still('sheetcolors settings $key $th', _editions[key]!, dark, (s) async {
        await s.settle(0.8);
        await s.tester.tap(find.byIcon(Icons.tune).first);
        await s.settle(1.8);
      });
    }
  }

  // The opening, fully drawn (needle seated, lockup in), just before it hands over to the desk.
  for (final dark in [true, false]) {
    final name = 'opening classic ${dark ? 'dark' : 'light'}';
    testWidgets('still $name', (t) => FilmScene.run(t, out: '$_dir/_frames/$name', dark: dark,
        edition: HardwareEditionType.braunClassic, home: () => const TaktOpeningScreen(autoNavigate: false),
        script: (s) async {
      await s.settle(4.0);
      await _shoot(s, name);
    }));
  }
  // ...and half way through the boot: ticks drawing in, the light going round the bezel, the hand winding.
  testWidgets('still opening mid classic dark', (t) => FilmScene.run(t, out: '$_dir/_frames/opening mid', dark: true,
      edition: HardwareEditionType.braunClassic, home: () => const TaktOpeningScreen(autoNavigate: false),
      script: (s) async {
    await s.settle(1.25);
    await _shoot(s, 'opening mid classic dark');
  }));
  // Contact sheet: every edition, each instrument, in the edition's own finish (cream and bauhaus light).
  _editions.forEach((key, e) {
    final dark = !(key == 'cream' || key == 'bauhaus');
    _still('grid $key dial', e, dark, _dial);
    _still('grid $key tasks', e, dark, _tasks);
    _still('grid $key vinyl', e, dark, _vinyl);
  });
  // The ZYKL badge in the header (thin steel since 2026-12-16), on a standing dial: every edition, light and dark.
  _editions.forEach((key, e) {
    for (final dark in [true, false]) {
      _still('badge $key ${dark ? 'dark' : 'light'}', e, dark, (s) => s.settle(1.5));
    }
  });
  _still('tasks walnut dark', HardwareEditionType.midCenturyWalnut, true, _tasks);
  _still('vinyl walnut dark', HardwareEditionType.midCenturyWalnut, true, _vinyl);
  _still('vinyl bauhaus light', HardwareEditionType.bauhausHeritage, false, _vinyl);
  // ---- Up-close social images (2026-12-05): moments in the middle of an interaction ----
  // The crown pulled out, the dial wound to 40 (setting the focus length).
  _still('crown classic dark', HardwareEditionType.braunClassic, true, (s) async {
    final chrono = s.read(chronoDialProvider.notifier);
    await s.act(chrono.enterCustomCalibration);
    await s.settle(0.8);
    await s.act(() => chrono.setTargetMinutes(40));
    await s.settle(1.2);
    expect(s.read(chronoDialProvider).setupStage, ChronoSetupStage.focus);
  });
  _still('archive classic dark', HardwareEditionType.braunClassic, true, _archive);
  _still('archive classic light', HardwareEditionType.braunClassic, false, _archive);
  // Locked in, the unlatch held for 3.3 of its 5 seconds.
  _still('unlatch classic dark', HardwareEditionType.braunClassic, true, (s) async {
    await _lock(s);
    await s.tester.startGesture(s.tester.getCenter(find.byType(EmergencyUnlatchWidget)));
    await s.settle(3.3);
    expect(s.read(focusLockProvider).isLocked, isTrue);
  });
  // Analytics on YEAR: the heatmap of the year so far.
  testWidgets('still year analytics classic dark', (t) => FilmScene.run(t, out: '$_dir/_frames/year analytics',
      dark: true, edition: HardwareEditionType.braunClassic, seed: seedYear, script: (s) async {
    await s.act(() => s.tester.runAsync(() => s.read(deskPreferencesControllerProvider.notifier).setProSimulated(true)));
    await s.settle(0.8);
    unawaited(FocusAnalyticsDialog.show(s.tester.element(find.byType(DeskCanvasScreen))));
    await s.settle(1.8);
    await s.tester.tap(find.byKey(const ValueKey('focus_period_year')));
    await s.settle(2.0);
    await _shoot(s, 'year analytics classic dark');
  }));
  // Tablet store images (FILM_VIEW=800x1280 or 600x960): the whole desk at once, slips printed and the dial running.
  for (final dark in [true, false]) {
    _still('desk classic ${dark ? 'dark' : 'light'}', HardwareEditionType.braunClassic, dark, (s) async {
      await _tasks(s);
      await _dial(s);
    });
  }
  _still('lock tasks classic dark', HardwareEditionType.braunClassic, true, (s) async {
    await _tasks(s);
    await _lock(s);
  });
  // Founder post (Konten 6): the five tester fixes that shipped in 1.1, printed and stamped DONE.
  _still('tester list classic dark', HardwareEditionType.braunClassic, true, (s) async {
    await _tapTab(s, 'TASKS');
    final runner = s.read(receiptRunnerProvider.notifier);
    for (final title in ['Rhythm survives restart', 'Auto-start: breaks only', 'Seamless sound loops',
        'Bells ring out fully', 'Purged slips in stats']) {
      await s.act(() => s.tester.runAsync(() => runner.addTask(title)));
      await s.settle(1.0);
    }
    for (final t in s.read(receiptRunnerProvider).tasks) {
      await s.act(() => runner.stampDone(t.id));
      await s.settle(0.6);
    }
    await s.settle(1.2);
    expect(s.read(receiptRunnerProvider).tasks.where((t) => t.isDone), hasLength(5));
  });
}
