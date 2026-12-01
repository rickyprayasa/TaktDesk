import 'package:flutter_test/flutter_test.dart';
import 'package:takt_desk/core/audio/audio_service.dart';
import 'package:takt_desk/core/audio/sound_effect.dart';

void main() {
  test('AudioService registers channel com.takt.desk/audio', () {
    expect(AudioService.channel.name, equals('com.takt.desk/audio'));
  });

  group('switching FOLEY CLICKS off', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late List<String> played;

    setUp(() {
      played = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(AudioService.channel,
          (call) async {
        if (call.method == 'playFoley') played.add((call.arguments as Map)['effect'] as String);
        return null;
      });
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AudioService.channel, null));

    test("the switch's own click still sounds once as foley goes off, then foley is silent", () async {
      final audio = AudioService();
      await audio.init();
      audio.setFoleyEnabled(false);
      audio.playFoley(SoundEffect.toggleThrow); // the FOLEY CLICKS knob landing
      audio.playFoley(SoundEffect.toggleThrow); // any later switch
      audio.playFoley(SoundEffect.keyPress);
      await pumpEventQueue();
      expect(played, ['toggleThrow']);

      audio.setFoleyEnabled(true);
      audio.playFoley(SoundEffect.toggleThrow);
      await pumpEventQueue();
      expect(played, ['toggleThrow', 'toggleThrow'], reason: 'and on again, as usual');
    });

    test('a click long after foley went off stays silent', () async {
      final audio = AudioService();
      await audio.init();
      audio.setFoleyEnabled(false);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      audio.playFoley(SoundEffect.toggleThrow);
      await pumpEventQueue();
      expect(played, isEmpty);
    });
  });
}
