import 'dart:math' as math;
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/app/theme/theme_controller.dart';
import 'package:takt_desk/app/theme/widgets/material_chassis_box.dart';
import 'package:takt_desk/core/audio/audio_service.dart';
import 'package:takt_desk/core/audio/sound_effect.dart';
import 'package:takt_desk/features/settings/presentation/settings_controller.dart';
import 'package:takt_desk/features/vinyl/domain/vinyl_track.dart';
import 'package:takt_desk/features/vinyl/presentation/vinyl_controller.dart';
import 'package:takt_desk/features/vinyl/presentation/vinyl_deck_painter.dart';
import 'package:takt_desk/features/vinyl/presentation/vinyl_player_widget.dart';
import 'package:takt_desk/features/vinyl/presentation/widgets/vinyl_disc_drawer_widget.dart';

class MockAudioService extends AudioService {
  final List<SoundEffect> playedEffects = [];
  final List<int> ambientStarted = [];
  int ambientStoppedCount = 0;

  @override
  void playFoley(SoundEffect effect) {
    playedEffects.add(effect);
  }

  @override
  void startAmbient({
    required int trackIndex,
    String? assetPath,
    double? primaryVolume,
    double? crackleVolume,
    double? binauralVolume,
  }) {
    ambientStarted.add(trackIndex);
  }

  @override
  void stopAmbient() {
    ambientStoppedCount++;
  }

  final List<double> recordLevels = [];

  @override
  void setRecordLevel(double level) {
    super.setRecordLevel(level);
    recordLevels.add(level);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('on a narrow desk the deck gives way and the level wheel stays in view', (tester) async {
    final mockAudio = MockAudioService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [audioServiceProvider.overrideWithValue(mockAudio)],
        child: const MaterialApp(
          home: Scaffold(body: Center(child: SizedBox(width: 310, child: VinylPlayerWidget()))),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), equals(null), reason: 'no overflow');
    final wheel = tester.getRect(find.byKey(const ValueKey('vinyl_record_level_wheel')));
    final deck = tester.getRect(find.byKey(const ValueKey('vinyl_player_deck_chassis')));
    expect(wheel.width, greaterThan(15));
    expect(wheel.right, lessThanOrEqualTo(deck.right));
  });

  testWidgets('the wheel beside the tonearm sets the record level only, and never drops the needle', (tester) async {
    final mockAudio = MockAudioService();
    final prefs = DeskPreferencesController(null, mockAudio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(mockAudio),
          deskPreferencesControllerProvider.overrideWith((ref) => prefs),
        ],
        child: const MaterialApp(home: Scaffold(body: Center(child: VinylPlayerWidget()))),
      ),
    );
    await tester.pump();

    final wheel = find.byKey(const ValueKey('vinyl_record_level_wheel'));
    expect(wheel, findsOneWidget);
    expect(tester.getSize(wheel).height, greaterThan(120), reason: 'in its plate, nearly as tall as the platter');
    Text readout() => tester.widget<Text>(find.byKey(const ValueKey('vinyl_volume_readout')));
    expect(readout().data, 'VOL 100%', reason: 'always on show');
    expect(
      tester.getRect(find.byKey(const ValueKey('vinyl_volume_readout'))).bottom,
      lessThan(tester.getRect(wheel).top),
      reason: 'above the wheel, where the thumb turning it never covers it',
    );

    await tester.drag(wheel, const Offset(0, 70));
    await tester.pumpAndSettle();
    expect(prefs.state.recordLevel, closeTo(0.75, 1e-9), reason: 'down 5 detents from 100%');
    expect(mockAudio.recordLevels.last, closeTo(0.75, 1e-9));
    final clicks = mockAudio.playedEffects.where((e) => e == SoundEffect.wheelDetent).length;
    expect(clicks, inInclusiveRange(1, 5), reason: 'camera-dial clicks as it turns (one per move into a new detent)');
    expect(prefs.state.soundVolume, 0.8, reason: 'the master volume is untouched');
    expect(mockAudio.ambientStarted, isEmpty, reason: 'a turn of the wheel is not a tap on the platter');
    expect(readout().data, 'VOL  75%', reason: 'padded to three digits, so the lamp beside it stays put');
    expect(readout().style?.fontWeight, FontWeight.w800, reason: 'lit while the wheel turns');
    expect(find.text('33 RPM // STANDBY'), findsOneWidget, reason: 'the status line keeps the RPM');
    await tester.pump(const Duration(milliseconds: 1300));
    expect(readout().data, 'VOL  75%', reason: 'it stays');
    expect(readout().style?.fontWeight, FontWeight.w600);

    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('VinylPlayerWidget renders initial state with VinylDeckPainter and track info', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: VinylPlayerWidget(),
            ),
          ),
        ),
      ),
    );

    // Verify track name is displayed in uppercase
    expect(find.text('LO-FI RAIN'), findsOneWidget);

    // Verify DropdownButton is no longer present
    expect(find.byType(DropdownButton<int>), findsNothing);

    // Verify VinylDiscDrawerWidget is present with single unified drawer handle
    expect(find.byType(VinylDiscDrawerWidget), findsOneWidget);
    expect(find.byKey(const ValueKey('vinyl_drawer_1_handle')), findsOneWidget);
    expect(find.text('RECORD DRAWER // 20 DISCS ▾'), findsOneWidget);

    // Verify soundscape mixer is absent
    expect(find.byKey(const ValueKey('fader_rec_track')), findsNothing);
    expect(find.text('SOUNDSCAPE MIXER // 3-CH'), findsNothing);

    // Verify CustomPaint with VinylDeckPainter
    final painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );
    expect(painterFinder, findsOneWidget);

    final customPaint = tester.widget<CustomPaint>(painterFinder);
    final painter = customPaint.painter as VinylDeckPainter;
    expect(painter.needleOnRecord, isFalse);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('VinylPlayerWidget drops and lifts needle on tap', (tester) async {
    final mockAudio = MockAudioService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(mockAudio),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: VinylPlayerWidget(),
            ),
          ),
        ),
      ),
    );

    // Initial state: needle lifted
    var painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );
    var customPaint = tester.widget<CustomPaint>(painterFinder);
    expect((customPaint.painter as VinylDeckPainter).needleOnRecord, isFalse);

    // Tap deck to drop needle
    await tester.tap(painterFinder);
    await tester.pump();

    // Needle is now dropped
    painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );
    customPaint = tester.widget<CustomPaint>(painterFinder);
    expect((customPaint.painter as VinylDeckPainter).needleOnRecord, isTrue);
    // The arm is on its way: the stylus is heard, and the record starts, when it lands.
    expect(mockAudio.playedEffects, isNot(contains(SoundEffect.stylusDrop)));
    expect(mockAudio.ambientStarted, isEmpty);
    await tester.pump(VinylController.armTravel);
    expect(mockAudio.playedEffects, contains(SoundEffect.stylusDrop));
    expect(mockAudio.ambientStarted, contains(0));

    // Tap deck to lift needle
    await tester.tap(painterFinder);
    await tester.pump();

    // Needle is now lifted
    painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );
    customPaint = tester.widget<CustomPaint>(painterFinder);
    expect((customPaint.painter as VinylDeckPainter).needleOnRecord, isFalse);
    expect(mockAudio.playedEffects, contains(SoundEffect.stylusStop));
    expect(mockAudio.ambientStoppedCount, equals(1));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('VinylPlayerWidget drawer handle expands VinylDiscDrawerWidget and loads track', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: VinylPlayerWidget(),
            ),
          ),
        ),
      ),
    );

    expect(find.text('LO-FI RAIN'), findsOneWidget);

    // Tap drawer 1 handle to expand
    final handleFinder = find.byKey(const ValueKey('vinyl_drawer_1_handle'));
    expect(handleFinder, findsOneWidget);
    await tester.tap(handleFinder);
    await tester.pumpAndSettle();

    // Verify drawer is expanded and carousel is displayed
    expect(find.text('RECORD DRAWER // 20 DISCS ▲'), findsOneWidget);
    expect(find.text('01 · NATURE'), findsOneWidget);
    expect(find.text('02 · HARMONICS'), findsOneWidget);
    expect(find.byType(PageView), findsOneWidget);

    // Navigate to Track 1 ("DEEP BROWN NOISE")
    await tester.tap(find.byKey(const ValueKey('drawer_1_next_disc')));
    await tester.pumpAndSettle();

    final loadButton = find.byKey(const ValueKey('load_track_button_1'));
    expect(loadButton, findsOneWidget);
    await tester.tap(loadButton);
    await tester.pumpAndSettle();

    // Verify track is loaded on the turntable deck (both deck title and drawer card display it)
    expect(find.text('DEEP BROWN NOISE'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('VinylPlayerWidget rotates when needle is on record and stops when lifted', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: VinylPlayerWidget(),
            ),
          ),
        ),
      ),
    );

    final painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );

    // Initial angle when needle is up
    final initialAngle = _spinAngle(tester);

    // Pump frames - idle should NOT rotate
    await tester.pump(const Duration(milliseconds: 100));
    expect(_spinAngle(tester), equals(initialAngle));

    // Tap to drop needle
    await tester.tap(painterFinder);
    await tester.pump();

    // Pump some frames while needle is on record
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final playingAngle = _spinAngle(tester);
    expect(playingAngle, isNot(equals(initialAngle)));

    // Tap to lift needle
    await tester.tap(painterFinder);
    await tester.pump();

    // Pump more frames while lifted - angle should stay constant (stopped)
    await tester.pump(const Duration(milliseconds: 100));
    final stoppedAngle = _spinAngle(tester);
    expect(stoppedAngle, equals(playingAngle));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('platter stays still when the system removes animations', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(body: Center(child: VinylPlayerWidget())),
          ),
        ),
      ),
    );
    final painterFinder = find.byWidgetPredicate(
      (widget) => _isArmLayer(widget),
    );
    double angle() => _spinAngle(tester);

    final before = angle();
    await tester.tap(painterFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect((tester.widget<CustomPaint>(painterFinder).painter as VinylDeckPainter).needleOnRecord, isTrue);
    expect(angle(), equals(before));

    await tester.pumpWidget(const SizedBox());
  });

  group('VinylDeckPainter theming & repainting', () {
    test('shouldRepaint returns true when tonearmGradient, armPivotBorderColor, or labelColor changes', () {
      final base = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        labelColor: Colors.amber,
        tonearmGradient: const [Colors.white, Colors.black],
        armPivotBorderColor: Colors.grey,
      );

      final same = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        labelColor: Colors.amber,
        tonearmGradient: const [Colors.white, Colors.black],
        armPivotBorderColor: Colors.grey,
      );

      final diffGradient = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        labelColor: Colors.amber,
        tonearmGradient: const [Colors.red, Colors.blue],
        armPivotBorderColor: Colors.grey,
      );

      final diffBorder = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        labelColor: Colors.amber,
        tonearmGradient: const [Colors.white, Colors.black],
        armPivotBorderColor: Colors.cyan,
      );

      final diffLabel = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        labelColor: Colors.green,
        tonearmGradient: const [Colors.white, Colors.black],
        armPivotBorderColor: Colors.grey,
      );

      expect(base.shouldRepaint(same), isFalse);
      expect(base.shouldRepaint(diffGradient), isTrue);
      expect(base.shouldRepaint(diffBorder), isTrue);
      expect(base.shouldRepaint(diffLabel), isTrue);
    });

    test('shouldRepaint returns true when rotationAngle, needleOnRecord, or armProgress changes', () {
      final base = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        armProgress: 0.0,
      );
      final diffAngle = VinylDeckPainter(
        rotationAngle: 1.5,
        needleOnRecord: false,
        armProgress: 0.0,
      );
      final diffNeedle = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: true,
        armProgress: 0.0,
      );
      final diffProgress = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
        armProgress: 0.5,
      );

      expect(base.shouldRepaint(diffAngle), isTrue);
      expect(base.shouldRepaint(diffNeedle), isTrue);
      expect(base.shouldRepaint(diffProgress), isTrue);
    });

    test('VinylDeckPainter draws recessed well with inner shadow and lip before platter', () {
      final painter = VinylDeckPainter(
        rotationAngle: 0.0,
        needleOnRecord: false,
      );

      final recordingCanvas = _RecordingCanvas();
      const testSize = Size(300, 300);
      painter.paint(recordingCanvas, testSize);

      final radius = math.min(testSize.width, testSize.height) * 0.41;
      final platterRadius = radius + 5;
      final expectedWellRadius = platterRadius + 3.0;

      // Find the recessed well shadow circle (radial gradient)
      final wellShadowCircles = recordingCanvas.circles
          .where((c) => (c.radius - expectedWellRadius).abs() < 0.001 && c.paint.shader != null)
          .toList();
      expect(wellShadowCircles, isNotEmpty,
          reason: 'Must draw recessed well inner shadow circle with shader at wellRadius');

      // Find the subtle well lip circle (stroke)
      final wellLipCircles = recordingCanvas.circles
          .where((c) => (c.radius - expectedWellRadius).abs() < 0.001 && c.paint.style == PaintingStyle.stroke)
          .toList();
      expect(wellLipCircles, isNotEmpty, reason: 'Must draw subtle well lip stroke circle at wellRadius');

      // Check order: well shadow must be drawn before the platter main body
      final wellShadowIndex = recordingCanvas.circles.indexOf(wellShadowCircles.first);
      final platterBodyIndex =
          recordingCanvas.circles.indexWhere((c) => (c.radius - platterRadius).abs() < 0.001 && c.paint.shader != null);
      expect(wellShadowIndex, lessThan(platterBodyIndex),
          reason: 'Recessed well cavity must be painted before platter body');
    });
  });

  group('VinylPlayerWidget Dynamic Metallurgy Theming', () {
    testWidgets('updates chassis color and border dynamically on edition switch', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(chassisThemeProvider.notifier).setDarkMode(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: VinylPlayerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Initially braunClassic
      expect(find.byType(MaterialChassisBox), findsOneWidget);
      final casingFinder = find
          .descendant(
            of: find.byType(MaterialChassisBox),
            matching: find.byType(Container),
          )
          .first;
      final casingBefore = tester.widget<Container>(casingFinder);
      final decorationBefore = casingBefore.decoration as BoxDecoration;
      expect(decorationBefore.color, equals(HardwareEdition.braunClassic.darkModuleBg));
      final borderBefore = decorationBefore.border as Border;
      expect(borderBefore.top.color, equals(HardwareEdition.braunClassic.darkBorder));

      // Switch edition to titaniumStealth
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.titaniumStealth);
      await tester.pumpAndSettle();

      final casingAfter = tester.widget<Container>(casingFinder);
      final decorationAfter = casingAfter.decoration as BoxDecoration;
      expect(decorationAfter.color, equals(HardwareEdition.titaniumStealth.darkModuleBg));
      final borderAfter = decorationAfter.border as Border;
      expect(borderAfter.top.color, equals(HardwareEdition.titaniumStealth.darkBorder));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('renders MaterialChassisBox and applies high-contrast typography in light and dark modes',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Start in light mode
      container.read(chassisThemeProvider.notifier).setDarkMode(false);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: VinylPlayerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // MaterialChassisBox is present
      expect(find.byType(MaterialChassisBox), findsOneWidget);

      final themeLight = container.read(chassisThemeProvider);

      // Verify title "ZYKL TP-01" text color in Light Mode
      final titleTextLight = tester.widget<Text>(find.text('ZYKL TP-01'));
      expect(titleTextLight.style?.color, equals(themeLight.chassisTextColor));

      // Verify the VOL readout colour when needle is up
      final rpmTextLight = tester.widget<Text>(find.byKey(const ValueKey('vinyl_volume_readout')));
      expect(rpmTextLight.style?.color, equals(themeLight.chassisMutedTextColor));

      // Verify track name text color when needle is up
      final trackTextLight = tester.widget<Text>(find.text('LO-FI RAIN'));
      expect(trackTextLight.style?.color, equals(themeLight.chassisTextColor));

      // Switch to dark mode
      container.read(chassisThemeProvider.notifier).setDarkMode(true);
      await tester.pumpAndSettle();

      final themeDark = container.read(chassisThemeProvider);

      // Verify title "ZYKL TP-01" text color in Dark Mode
      final titleTextDark = tester.widget<Text>(find.text('ZYKL TP-01'));
      expect(titleTextDark.style?.color, equals(themeDark.chassisTextColor));

      // Verify the VOL readout colour when needle is up in Dark Mode
      final rpmTextDark = tester.widget<Text>(find.byKey(const ValueKey('vinyl_volume_readout')));
      expect(rpmTextDark.style?.color, equals(themeDark.chassisMutedTextColor));

      // Verify track name in Dark Mode
      final trackTextDark = tester.widget<Text>(find.text('LO-FI RAIN'));
      expect(trackTextDark.style?.color, equals(themeDark.chassisTextColor));

      // Drop needle and verify colors change to filamentColor
      final painterFinder = find.byWidgetPredicate(
        (widget) => _isArmLayer(widget),
      );
      await tester.tap(painterFinder);
      await tester.pump();
      await tester.pump(VinylController.armTravel);

      final rpmPlaying = tester.widget<Text>(find.byKey(const ValueKey('vinyl_volume_readout')));
      expect(rpmPlaying.style?.color, equals(themeDark.filamentColor));

      final trackPlaying = tester.widget<Text>(find.text('LO-FI RAIN'));
      expect(trackPlaying.style?.color, equals(themeDark.filamentColor));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('renders 4 corner rivets matching active edition rivetColor', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(chassisThemeProvider.notifier).setDarkMode(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: VinylPlayerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Check initial 4 rivets
      for (int i = 0; i < 4; i++) {
        final rivetFinder = find.byKey(ValueKey('vinyl_rivet_$i'));
        expect(rivetFinder, findsOneWidget);
        final rivet = tester.widget<Container>(rivetFinder);
        final decoration = rivet.decoration as BoxDecoration;
        expect(decoration.color, equals(HardwareEdition.braunClassic.rivetDark));
      }

      // Switch to rawBrassPatina
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.rawBrassPatina);
      await tester.pumpAndSettle();

      for (int i = 0; i < 4; i++) {
        final rivetFinder = find.byKey(ValueKey('vinyl_rivet_$i'));
        expect(rivetFinder, findsOneWidget);
        final rivet = tester.widget<Container>(rivetFinder);
        final decoration = rivet.decoration as BoxDecoration;
        expect(decoration.color, equals(HardwareEdition.rawBrassPatina.rivetDark));
      }

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the record wears its own label colour; the tonearm and pivot follow the edition',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(chassisThemeProvider.notifier).setDarkMode(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: VinylPlayerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final painterFinder = find.byWidgetPredicate(
        (widget) => _isArmLayer(widget),
      );
      expect(painterFinder, findsOneWidget);

      var customPaint = tester.widget<CustomPaint>(painterFinder);
      var painter = customPaint.painter as VinylDeckPainter;

      // The label colour lives on the spinning disc layer: the loaded record's own.
      Color loadedLabel() => container.read(vinylProvider).currentTrack.labelColor;
      expect(_discPainter(tester).labelColor, equals(loadedLabel()));
      expect(painter.tonearmGradient, equals(HardwareEdition.braunClassic.plateGradientDark));
      expect(painter.armPivotBorderColor, equals(HardwareEdition.braunClassic.darkBorder));

      // Switch to bauhausHeritage
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.bauhausHeritage);
      await tester.pumpAndSettle();

      customPaint = tester.widget<CustomPaint>(painterFinder);
      painter = customPaint.painter as VinylDeckPainter;

      expect(_discPainter(tester).labelColor, equals(loadedLabel()), reason: 'the edition does not repaint the record');
      expect(painter.tonearmGradient, equals(HardwareEdition.bauhausHeritage.plateGradientDark));
      expect(painter.armPivotBorderColor, equals(HardwareEdition.bauhausHeritage.darkBorder));

      // Another record from the drawer: its label goes round on the platter.
      final other = VinylTrack.presets.firstWhere(
          (t) => !t.isPremium && t.labelColor != loadedLabel());
      container.read(vinylProvider.notifier).selectTrack(other.index);
      await tester.pump();
      expect(_discPainter(tester).labelColor, equals(other.labelColor));

      await tester.pumpWidget(const SizedBox());
    });
  });
}

class _RecordingCanvas implements Canvas {
  final List<({Offset center, double radius, Paint paint})> circles = [];

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    circles.add((center: c, radius: radius, paint: paint));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// The deck is three layers (base, spinning disc, tonearm); the tonearm layer carries the needle state.
bool _isArmLayer(Widget widget) =>
    widget is CustomPaint &&
    widget.painter is VinylDeckPainter &&
    (widget.painter as VinylDeckPainter).layer == VinylDeckLayer.arm;

/// The record spins as a cached layer under a rotation transform; read its angle.
double _spinAngle(WidgetTester tester) {
  final m = tester.widget<Transform>(find.byKey(const ValueKey('vinyl_disc_spin'))).transform;
  return math.atan2(m.entry(1, 0), m.entry(0, 0));
}

VinylDeckPainter _discPainter(WidgetTester tester) => tester
    .widget<CustomPaint>(find.byWidgetPredicate((w) =>
        w is CustomPaint &&
        w.painter is VinylDeckPainter &&
        (w.painter as VinylDeckPainter).layer == VinylDeckLayer.disc))
    .painter as VinylDeckPainter;
