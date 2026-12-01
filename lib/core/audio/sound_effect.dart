enum SoundEffect {
  dialClick,
  /// Ratchet detent while the hand is wound by hand, one per minute step (natively one of three takes).
  crownWind,
  /// One detent of a thumbwheel (master volume, record level): a camera shutter-speed dial click, natively one of
  /// three takes.
  wheelDetent,
  /// A hardware key pressed (tab, cassette, selector and action keys): played by HardwareKey itself.
  keyPress,
  /// A round push button pressed (steppers, the settings button): played by HardwareRoundButton itself.
  buttonPress,
  /// A toggle switch's knob landing in its detent: played by HardwareToggle itself.
  toggleThrow,
  /// The crown pulled out to set a custom rhythm.
  crownPull,
  springButton,
  stepperPrint,
  paperTear,
  inkStamp,
  stylusDrop,
  stylusStop,
  drawerSlide,
  drawerLatch,
  switchClick,
  bellChime,
  discLoad,
}
