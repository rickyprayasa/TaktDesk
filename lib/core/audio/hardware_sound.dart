import 'sound_effect.dart';

/// Lets the hardware widgets (keys, round buttons, toggles) play their own foley, like [HapticService] gives them
/// their haptics, without every caller wiring the audio service. [audioServiceProvider] registers the app's player;
/// tests and previews that override the provider leave it null, and the widgets stay silent.
class HardwareSound {
  const HardwareSound._();

  static void Function(SoundEffect effect)? player;

  static void play(SoundEffect effect) => player?.call(effect);
}
