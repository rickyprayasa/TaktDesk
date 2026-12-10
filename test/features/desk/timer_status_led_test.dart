import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/takt_colors.dart';
import 'package:takt_desk/app/theme/widgets/hardware_key.dart';
import 'package:takt_desk/core/focus/focus_lock_controller.dart';
import 'package:takt_desk/core/focus/focus_lock_service.dart';
import 'package:takt_desk/features/desk/presentation/widgets/timer_status_led.dart';
import 'package:takt_desk/features/timer/domain/pomodoro_phase.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_controller.dart';

class _Dial extends ChronoDialController {
  void set({required bool running, PomodoroPhase phase = PomodoroPhase.focus}) =>
      state = state.copyWith(isRunning: running, phase: phase);
}

class _Lock extends FocusLockService {
  @override
  Future<bool> enableFocusLock() async => true;
  @override
  Future<bool> disableFocusLock() async => true;
}

void main() {
  late _Dial dial;

  Future<ProviderContainer> pumpLed(WidgetTester tester, {bool reduceMotion = false}) async {
    dial = _Dial();
    final container = ProviderContainer(overrides: [
      chronoDialControllerProvider.overrideWith((ref) => dial),
      focusLockServiceProvider.overrideWithValue(_Lock()),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: const Scaffold(body: Center(child: TimerStatusLed())),
        ),
      ),
    ));
    return container;
  }

  Color ledColor(WidgetTester tester) =>
      tester.widget<HardwarePilotLamp>(find.byKey(const ValueKey('desk_status_led'))).color;

  /// The lit lamp shows (it fades in over the unlit one).
  bool glows(WidgetTester tester) =>
      tester.widget<AnimatedOpacity>(find.byKey(const ValueKey('desk_status_led_lit'))).opacity == 1.0;

  double breath(WidgetTester tester) =>
      tester.widget<FadeTransition>(find.byKey(const ValueKey('desk_status_led_breath'))).opacity.value;

  testWidgets('the lamp is dark on standby, amber while focusing, green on a break', (tester) async {
    await pumpLed(tester);

    expect(glows(tester), isFalse);
    expect(find.bySemanticsLabel('Timer on standby'), findsOneWidget);

    dial.set(running: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(ledColor(tester), TaktColors.filamentAmber);
    expect(glows(tester), isTrue);
    expect(find.bySemanticsLabel('Focus running'), findsOneWidget);

    dial.set(running: true, phase: PomodoroPhase.shortBreak);
    await tester.pump(const Duration(milliseconds: 400));
    expect(ledColor(tester), TaktColors.patinaOlive);
    expect(find.bySemanticsLabel('Break running'), findsOneWidget);

    dial.set(running: false);
    await tester.pumpAndSettle();
    expect(glows(tester), isFalse);
  });

  testWidgets('it breathes while the timer runs and rests at full when it stops', (tester) async {
    await pumpLed(tester);
    expect(breath(tester), 1.0);

    dial.set(running: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(breath(tester), closeTo(0.3, 0.01)); // the low point of a breath
    await tester.pump(const Duration(milliseconds: 1500));
    expect(breath(tester), closeTo(1.0, 0.01)); // and back: one breath every 3 s

    await tester.pump(const Duration(milliseconds: 700));
    dial.set(running: false); // paused mid-breath
    await tester.pumpAndSettle();
    expect(breath(tester), 1.0);
  });

  testWidgets('with animations removed it glows steady', (tester) async {
    await pumpLed(tester, reduceMotion: true);
    dial.set(running: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(ledColor(tester), TaktColors.filamentAmber);
    expect(breath(tester), 1.0);
  });

  testWidgets('Monastic Lockdown alone does not light it: the LED shows the timer only', (tester) async {
    final container = await pumpLed(tester);
    await container.read(focusLockProvider.notifier).engageLock();
    await tester.pumpAndSettle();
    expect(container.read(focusLockProvider).isLocked, isTrue);
    expect(glows(tester), isFalse);
    expect(find.bySemanticsLabel('Timer on standby'), findsOneWidget);
  });

  testWidgets('it is the DARK switch lamp at the same size, not a 6 px dot', (tester) async {
    await pumpLed(tester);
    final lamp = tester.widget<HardwarePilotLamp>(find.byKey(const ValueKey('desk_status_led')));
    expect(lamp.size, 13);
    expect(tester.getSize(find.byType(TimerStatusLed)).height, 13);
  });
}
