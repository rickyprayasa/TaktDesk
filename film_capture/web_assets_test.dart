// Pieces of the real 1.1 hardware for the zykl.app website's interactive demos (the site draws the moving parts
// itself, so these are the static layers): the chrono dial's face with its crown, without the hand and the counter
// digits, on a transparent ground (its own case shadow included).
//
//   FILM_PR=3 FILM_DIR=~/.cache/zykl-film/web flutter test film_capture/web_assets_test.dart --plain-name "web dial dark"
//
// The 264 x 288 dp dial box (crown on top, as in ChronoDialWidget) is drawn at (60, 60) dp of the 384 x 800 view;
// tools on the site side crop (40, 40)-(344, 368) dp, i.e. the box with 20 dp of margin for the shadow.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/app/theme/hardware_edition.dart';
import 'package:takt_desk/app/theme/theme_controller.dart';
import 'package:takt_desk/features/timer/presentation/chrono_dial_painter.dart';
import 'package:takt_desk/features/timer/presentation/widgets/crown_push_button.dart';

import 'film_scene.dart';

const _dir = String.fromEnvironment('FILM_DIR', defaultValue: '/tmp/zykl_web');

class _DialFace extends ConsumerWidget {
  const _DialFace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final th = ref.watch(chassisThemeProvider);
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 60, top: 60),
        child: SizedBox(
          width: 264,
          height: 288,
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 24,
                child: CustomPaint(
                  size: const Size(264, 264),
                  painter: ChronoDialPainter(
                    remainingSeconds: 0,
                    targetMinutes: 25,
                    isRunning: false,
                    needleColor: th.needleColor,
                    filamentColor: th.filamentColor,
                    outerBezelGradient: th.hardwareMetal,
                    innerBezelColor: th.borderColor,
                    textureType: th.textureType,
                    isDark: th.isDarkMode,
                    dialFaceColor: ChronoDialPainter.lightFaceFor(th.edition.type),
                    darkDialFaceColor: th.edition.darkDialFace,
                    drawHand: false,
                  ),
                ),
              ),
              Positioned(
                top: 6,
                child: CrownPushButton(
                  isPressed: false,
                  isPulledOut: false,
                  onTap: () {},
                  gradientColors: th.hardwareMetal,
                  borderColor: th.borderColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  for (final dark in [true, false]) {
    final name = 'web dial ${dark ? 'dark' : 'light'}';
    testWidgets(name, (t) => FilmScene.run(t, out: '$_dir/_frames/$name', dark: dark,
        edition: HardwareEditionType.braunClassic, home: () => const _DialFace(), script: (s) async {
      await s.settle(1.0);
      await s.still('$_dir/$name.png');
      // ignore: avoid_print
      print('STILL: $_dir/$name.png');
    }));
  }
}
