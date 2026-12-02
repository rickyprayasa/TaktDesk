import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/app/theme/takt_colors.dart';
import 'package:takt_desk/app/theme/theme_controller.dart';
import 'package:takt_desk/app/theme/widgets/hardware_key.dart';
import 'package:takt_desk/app/theme/widgets/hardware_parts.dart';
import 'package:takt_desk/app/theme/widgets/material_chassis_box.dart';
import 'package:takt_desk/features/tasks/presentation/receipt_runner_controller.dart';
import 'package:takt_desk/features/tasks/presentation/receipt_runner_painter.dart';
import 'package:takt_desk/features/tasks/presentation/receipt_runner_widget.dart';
import 'package:takt_desk/features/tasks/presentation/task_input_sheet.dart';

void main() {
  Widget buildTestWidget({ReceiptRunnerController? controller}) {
    return ProviderScope(
      overrides: [
        if (controller != null)
          receiptRunnerProvider.overrideWith((ref) => controller),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ReceiptRunnerWidget(),
          ),
        ),
      ),
    );
  }

  group('ReceiptRunnerPainter', () {
    test('shouldRepaint returns true when tearProgress changes', () {
      final painter1 = ReceiptRunnerPainter(tearProgress: 0.0);
      final painter2 = ReceiptRunnerPainter(tearProgress: 0.5);
      final painter3 = ReceiptRunnerPainter(tearProgress: 0.0);

      expect(painter1.shouldRepaint(painter2), isTrue);
      expect(painter1.shouldRepaint(painter3), isFalse);
    });

    test('paints correctly with dynamic tear shear displacement and stress line', () {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final painter = ReceiptRunnerPainter(tearProgress: 0.5);

      expect(() => painter.paint(canvas, const Size(200, 60)), returnsNormally);
      final picture = recorder.endRecording();
      expect(picture, isNotNull);
    });
  });

  group('ReceiptRunnerWidget', () {
    testWidgets('renders empty state queue and dispenser label', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('DISPENSER: 5 MAX'), findsOneWidget);
      expect(find.text('NO TASKS IN QUEUE'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('opens TaskInputSheet and adds a task upon feeding paper', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Tap the add icon
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // Check TaskInputSheet is opened
      expect(find.byType(TaskInputSheet), findsOneWidget);
      expect(find.text('PRINT TASK RECEIPT'), findsOneWidget);

      // Enter task title
      await tester.enterText(find.byType(TextField), 'Calibrate Instruments');
      await tester.tap(find.text('FEED PAPER (PRINT)'));
      await tester.pumpAndSettle();

      // Bottom sheet closed and task item rendered
      expect(find.byType(TaskInputSheet), findsNothing);
      expect(find.text('NO TASKS IN QUEUE'), findsNothing);
      expect(find.text('Calibrate Instruments'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('double tap stamps task as done and toggles stamp', (tester) async {
      final controller = ReceiptRunnerController();
      controller.addTask('Log Telemetry');

      await tester.pumpWidget(buildTestWidget(controller: controller));

      expect(find.text('Log Telemetry'), findsOneWidget);
      expect(find.text('[DONE]'), findsNothing);

      // Double tap task to stamp done
      await tester.tap(find.text('Log Telemetry'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Log Telemetry'));
      await tester.pumpAndSettle();

      expect(find.text('[DONE]'), findsOneWidget);
      final textWidget = tester.widget<Text>(find.text('Log Telemetry'));
      expect(textWidget.style?.decoration, TextDecoration.lineThrough);
      expect(textWidget.style?.decorationColor, TaktColors.thermalCarbon);

      // Double tap again to unstamp
      await tester.tap(find.text('Log Telemetry'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Log Telemetry'));
      await tester.pumpAndSettle();

      expect(find.text('[DONE]'), findsNothing);
      final textWidget2 = tester.widget<Text>(find.text('Log Telemetry'));
      expect(textWidget2.style?.decoration, isNull);
    });

    testWidgets('swiping dismisses/tears task from queue', (tester) async {
      final controller = ReceiptRunnerController();
      controller.addTask('Paper Tear Test');

      await tester.pumpWidget(buildTestWidget(controller: controller));
      expect(find.text('Paper Tear Test'), findsOneWidget);

      // Swipe horizontally to dismiss
      await tester.drag(find.text('Paper Tear Test'), const Offset(400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Paper Tear Test'), findsNothing);
      expect(find.text('NO TASKS IN QUEUE'), findsOneWidget);
    });

    testWidgets('disables add button when 5 tasks are queued', (tester) async {
      final controller = ReceiptRunnerController();
      for (int i = 1; i <= 5; i++) {
        controller.addTask('Batch $i');
      }

      await tester.pumpWidget(buildTestWidget(controller: controller));

      final add = tester.widget<HardwareRoundButton>(find.byKey(const ValueKey('dispenser_add_button')));
      expect(add.onPressed, isNull);
    });

    testWidgets('updates chassis color, border, and feeder slit border dynamically on edition switch', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(chassisThemeProvider.notifier).setDarkMode(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: ReceiptRunnerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Initially braunClassic (dark mode)
      expect(find.byType(MaterialChassisBox), findsOneWidget);
      final casingFinder = find.descendant(
        of: find.byType(MaterialChassisBox),
        matching: find.byType(Container),
      ).first;
      final casingBefore = tester.widget<Container>(casingFinder);
      final decorationBefore = casingBefore.decoration as BoxDecoration;
      expect(decorationBefore.color, equals(HardwareEdition.braunClassic.darkModuleBg));
      final borderBefore = decorationBefore.border as Border;
      expect(borderBefore.top.color, equals(HardwareEdition.braunClassic.darkBorder));

      // Verify feeder aperture slit border
      final slitFinder = find.byKey(const ValueKey('dispenser_aperture_slit'));
      final slitBefore = tester.widget<Container>(find.descendant(of: slitFinder, matching: find.byType(Container)).first);
      final slitDecorationBefore = slitBefore.decoration as BoxDecoration;
      final slitBorderBefore = slitDecorationBefore.border as Border;
      expect(slitBorderBefore.top.color, equals(HardwareEdition.braunClassic.darkBorder));

      // Switch edition to titaniumStealth
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.titaniumStealth);
      await tester.pumpAndSettle();

      final casingAfter = tester.widget<Container>(casingFinder);
      final decorationAfter = casingAfter.decoration as BoxDecoration;
      expect(decorationAfter.color, equals(HardwareEdition.titaniumStealth.darkModuleBg));
      final borderAfter = decorationAfter.border as Border;
      expect(borderAfter.top.color, equals(HardwareEdition.titaniumStealth.darkBorder));

      // Verify feeder aperture slit border updated
      final slitAfter = tester.widget<Container>(find.descendant(of: slitFinder, matching: find.byType(Container)).first);
      final slitDecorationAfter = slitAfter.decoration as BoxDecoration;
      final slitBorderAfter = slitDecorationAfter.border as Border;
      expect(slitBorderAfter.top.color, equals(HardwareEdition.titaniumStealth.darkBorder));
    });

    testWidgets('renders MaterialChassisBox and applies high-contrast typography in light and dark modes', (tester) async {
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
                child: ReceiptRunnerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // MaterialChassisBox is present
      expect(find.byType(MaterialChassisBox), findsOneWidget);

      final themeLight = container.read(chassisThemeProvider);

      // DISPENSER: 5 MAX has chassisTextColor in Light Mode
      final headerTextLight = tester.widget<Text>(find.text('DISPENSER: 5 MAX'));
      expect(headerTextLight.style?.color, equals(themeLight.chassisTextColor));

      // + button has chassisTextColor
      final addIconLight = tester.widget<Icon>(find.byIcon(Icons.add));
      expect(addIconLight.color, equals(themeLight.chassisTextColor));

      // NO TASKS IN QUEUE has chassisMutedTextColor
      final emptyTextLight = tester.widget<Text>(find.text('NO TASKS IN QUEUE'));
      expect(emptyTextLight.style?.color, equals(themeLight.chassisMutedTextColor));

      // One capacity lamp per slip, all dark while the dispenser is empty.
      List<HardwareLed> pips() => tester.widgetList<HardwareLed>(find.byType(HardwareLed)).toList();
      expect(pips(), hasLength(greaterThanOrEqualTo(5)));
      expect(pips().take(5).every((p) => !p.lit && !p.isDark), isTrue);

      // Switch to dark mode
      container.read(chassisThemeProvider.notifier).setDarkMode(true);
      await tester.pumpAndSettle();

      final themeDark = container.read(chassisThemeProvider);

      final headerTextDark = tester.widget<Text>(find.text('DISPENSER: 5 MAX'));
      expect(headerTextDark.style?.color, equals(themeDark.chassisTextColor));

      final addIconDark = tester.widget<Icon>(find.byIcon(Icons.add));
      expect(addIconDark.color, equals(themeDark.chassisTextColor));

      final emptyTextDark = tester.widget<Text>(find.text('NO TASKS IN QUEUE'));
      expect(emptyTextDark.style?.color, equals(themeDark.chassisMutedTextColor));

      expect(pips().take(5).every((p) => !p.lit && p.isDark), isTrue);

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
                child: ReceiptRunnerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      for (int i = 0; i < 4; i++) {
        final rivetFinder = find.byKey(ValueKey('dispenser_rivet_$i'));
        expect(rivetFinder, findsOneWidget);
        final rivet = tester.widget<Container>(rivetFinder);
        final decoration = rivet.decoration as BoxDecoration;
        expect(decoration.color, equals(HardwareEdition.braunClassic.rivetDark));
      }

      // Switch to rawBrassPatina
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.rawBrassPatina);
      await tester.pumpAndSettle();

      for (int i = 0; i < 4; i++) {
        final rivetFinder = find.byKey(ValueKey('dispenser_rivet_$i'));
        expect(rivetFinder, findsOneWidget);
        final rivet = tester.widget<Container>(rivetFinder);
        final decoration = rivet.decoration as BoxDecoration;
        expect(decoration.color, equals(HardwareEdition.rawBrassPatina.rivetDark));
      }
    });

    testWidgets('updates ArchiveDrawerWidget plate gradient, rivets, and border dynamically', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(chassisThemeProvider.notifier).setDarkMode(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: ReceiptRunnerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Drawer closed border
      final drawerContainerFinder = find.byKey(const ValueKey('archive_drawer_container'));
      expect(drawerContainerFinder, findsOneWidget);
      final drawerContainer = tester.widget<Container>(drawerContainerFinder);
      final drawerDecoration = drawerContainer.decoration as BoxDecoration;
      final drawerBorder = drawerDecoration.border as Border;
      expect(drawerBorder.top.color, equals(HardwareEdition.braunClassic.darkBorder));

      // The drawer front is made of the edition's plate, screwed on with its rivet screws.
      final handleBarFinder = find.byKey(const ValueKey('archive_drawer_handle_bar'));
      expect(handleBarFinder, findsOneWidget);
      HardwareDrawerFront front() => tester.widget<HardwareDrawerFront>(find.byKey(const ValueKey('archive_drawer_handle_0')));
      expect(front().cap.top, HardwareCapStyle.fromChassis(container.read(chassisThemeProvider)).top);
      expect(front().open, isFalse);
      final leftRivet = tester.widget<HardwareScrew>(find.byKey(const ValueKey('archive_drawer_rivet_left')));
      expect(leftRivet.color, equals(HardwareEdition.braunClassic.rivetDark));
      final rightRivet = tester.widget<HardwareScrew>(find.byKey(const ValueKey('archive_drawer_rivet_right')));
      expect(rightRivet.color, equals(HardwareEdition.braunClassic.rivetDark));

      // Switch to titaniumStealth
      container.read(chassisThemeProvider.notifier).setHardwareEdition(HardwareEditionType.titaniumStealth);
      await tester.pumpAndSettle();

      final drawerAfter = tester.widget<Container>(drawerContainerFinder);
      final drawerBorderAfter = (drawerAfter.decoration as BoxDecoration).border as Border;
      expect(drawerBorderAfter.top.color, equals(HardwareEdition.titaniumStealth.darkBorder));

      expect(front().cap.top, HardwareCapStyle.fromChassis(container.read(chassisThemeProvider)).top);
      final leftRivetAfter = tester.widget<HardwareScrew>(find.byKey(const ValueKey('archive_drawer_rivet_left')));
      expect(leftRivetAfter.color, equals(HardwareEdition.titaniumStealth.rivetDark));

      // Opened: only the drawer front's lamp lights; the drawer's border stays the edition's.
      await tester.tap(find.byKey(const ValueKey('archive_drawer_handle_bar')));
      await tester.pumpAndSettle();

      expect(front().open, isTrue);
      final drawerOpen = tester.widget<Container>(drawerContainerFinder);
      final drawerOpenBorder = (drawerOpen.decoration as BoxDecoration).border as Border;
      expect(drawerOpenBorder.top.color, equals(HardwareEdition.titaniumStealth.darkBorder));
    });

    testWidgets('harmonizes archive drawer chassis and high-contrast typography in light and dark modes', (tester) async {
      final controller = ReceiptRunnerController();
      await controller.addTask('Archived Task Alpha');
      controller.tearTask(controller.state.tasks.first.id);
      controller.toggleArchiveDrawer();

      final container = ProviderContainer(
        overrides: [
          receiptRunnerProvider.overrideWith((ref) => controller),
        ],
      );
      addTearDown(container.dispose);

      // 1. Light Mode Check
      container.read(chassisThemeProvider.notifier).setDarkMode(false);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: ReceiptRunnerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final themeLight = container.read(chassisThemeProvider);

      // Archive drawer container background matches moduleChassisColor in light mode
      final drawerContainerFinder = find.byKey(const ValueKey('archive_drawer_container'));
      final drawerContainer = tester.widget<Container>(drawerContainerFinder);
      final drawerDecoration = drawerContainer.decoration as BoxDecoration;
      expect(drawerDecoration.color, equals(themeLight.moduleChassisColor));

      // The finger pull carries the label; the drawer is out, so the front's lamp is lit.
      final handlePlateFinder = find.byKey(const ValueKey('archive_drawer_handle_plate'));
      expect(handlePlateFinder, findsOneWidget);
      expect(
        tester.widget<HardwareLed>(find.descendant(of: handlePlateFinder, matching: find.byType(HardwareLed))).lit,
        isTrue,
      );

      // Handle text
      final handleText = tester.widget<Text>(find.textContaining('ARCHIVE // DRAWER 01 · 01 TASKS'));
      expect(handleText.style?.color, equals(themeLight.chassisTextColor));
      expect(handleText.data, contains('▲'));

      // Archived task card
      final taskCardFinder = find.ancestor(
        of: find.text('Archived Task Alpha'),
        matching: find.byType(Container),
      ).first;
      final taskCard = tester.widget<Container>(taskCardFinder);
      final taskCardDecoration = taskCard.decoration as BoxDecoration;
      expect(taskCardDecoration.color, equals(themeLight.canvasColor));
      final taskCardBorder = taskCardDecoration.border as Border;
      expect(taskCardBorder.top.color, equals(themeLight.borderColor));

      // Archived task title
      final taskTitle = tester.widget<Text>(find.text('Archived Task Alpha'));
      expect(taskTitle.style?.color, equals(themeLight.chassisTextColor.withValues(alpha: 0.75)));

      // Reprint button background and text
      final reprintFinder = find.ancestor(
        of: find.text('REPRINT'),
        matching: find.byType(Container),
      ).first;
      final reprintContainer = tester.widget<Container>(reprintFinder);
      final reprintDecoration = reprintContainer.decoration as BoxDecoration;
      expect(reprintDecoration.color, equals(themeLight.moduleChassisColor));

      final reprintText = tester.widget<Text>(find.text('REPRINT'));
      expect(reprintText.style?.color, equals(const Color(0xFF8B4513)));

      // Delete icon
      final deleteIcon = tester.widget<Icon>(find.byIcon(Icons.close));
      expect(deleteIcon.color, equals(themeLight.chassisMutedTextColor));

      // Purge batch button text
      final purgeText = tester.widget<Text>(find.text('PURGE THIS BATCH'));
      expect(purgeText.style?.color, equals(const Color(0xFFB33A18)));

      // 2. Empty drawer test in Light Mode
      await controller.clearArchive();
      await tester.pumpAndSettle();

      final emptyDrawerText = tester.widget<Text>(find.text('DRAWER EMPTY'));
      expect(emptyDrawerText.style?.color, equals(themeLight.chassisMutedTextColor));

      // 3. Dark Mode Check
      container.read(chassisThemeProvider.notifier).setDarkMode(true);
      // Re-add and tear task to test dark mode cards
      await controller.addTask('Archived Task Beta');
      controller.tearTask(controller.state.tasks.first.id);
      await tester.pumpAndSettle();

      final themeDark = container.read(chassisThemeProvider);

      // Archive drawer container background in dark mode
      final drawerDarkContainer = tester.widget<Container>(drawerContainerFinder);
      final drawerDarkDecoration = drawerDarkContainer.decoration as BoxDecoration;
      expect(drawerDarkDecoration.color, equals(const Color(0xFF1B1E22)));

      // Dark mode: the lamp is lit in the edition's filament colour, the label stays engraved (not lit).
      final lampDark = tester.widget<HardwareLed>(find.descendant(of: handlePlateFinder, matching: find.byType(HardwareLed)));
      expect(lampDark.lit, isTrue);
      expect(lampDark.color, equals(themeDark.filamentColor));

      final handleDarkText = tester.widget<Text>(find.textContaining('ARCHIVE // DRAWER 01 · 01 TASKS'));
      expect(handleDarkText.style?.color, equals(themeDark.chassisTextColor));
      expect(handleDarkText.data, contains('▲'));

      // Archived task card in dark mode
      final taskCardDarkFinder = find.ancestor(
        of: find.text('Archived Task Beta'),
        matching: find.byType(Container),
      ).first;
      final taskCardDark = tester.widget<Container>(taskCardDarkFinder);
      final taskCardDarkDecoration = taskCardDark.decoration as BoxDecoration;
      expect(taskCardDarkDecoration.color, equals(const Color(0xFF25282E)));

      // Reprint button in dark mode
      final reprintDarkFinder = find.ancestor(
        of: find.text('REPRINT'),
        matching: find.byType(Container),
      ).first;
      final reprintDarkContainer = tester.widget<Container>(reprintDarkFinder);
      final reprintDarkDecoration = reprintDarkContainer.decoration as BoxDecoration;
      expect(reprintDarkDecoration.color, equals(const Color(0xFF333842)));

      final reprintDarkText = tester.widget<Text>(find.text('REPRINT'));
      expect(reprintDarkText.style?.color, equals(const Color(0xFFD99B59)));

      // Purge batch text in dark mode
      final purgeDarkText = tester.widget<Text>(find.text('PURGE THIS BATCH'));
      expect(purgeDarkText.style?.color, equals(TaktColors.mutedOchre.withValues(alpha: 0.8)));

      await tester.pumpWidget(const SizedBox());
    });
  });
}
