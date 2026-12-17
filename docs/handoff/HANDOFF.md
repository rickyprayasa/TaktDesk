# ZYKL Flutter app — Agent Handoff Log

> Read this first when taking over. Newest entry on top. Any AI agent (Claude, Codex, Gemini, ...) should
> append an entry here after finishing work, keeping the same structure. Product context: `docs/zykl-summary/`.

## Project facts (stable)
- App: **ZYKL: Pomodoro Focus Timer**, Flutter, package `com.zykl.app`, folder name `Takt Desk` is legacy
  (Dart package `takt_desk`, MethodChannels `com.takt.desk/*` — do not rename casually).
- Website repo (separate): `/home/tuneeca/RSQUARE/Android/zykl.app` (Next.js on Cloudflare Worker).
- Native Android code: `android/app/src/main/kotlin/com/zykl/app/` (MainActivity = audio/focus/widget channels,
  TimerForegroundService = background countdown + completion, MediaNotificationService = vinyl notification).
- Verify with: `flutter analyze` → 0 issues; `flutter test -j 1` → all pass (613 at last full run);
  Kotlin: `cd android && ./gradlew :app:compileDebugKotlin --offline -q`.
- Run heavy jobs (build/render/test) one at a time with `nice`. Do NOT build APK/AAB unless the user asks —
  the user reviews on the Linux emulator first. Release outputs go to `build_outputs/` (git-ignored).
- **Always build with `scripts/build_test_apks.sh [developer-pro] [user-testing] [aab]`.** It runs each build in a
  systemd cgroup (MemoryMax 4.5 GB, 2 cores, nice 19) and stops the Gradle daemons between builds. Plain
  `flutter build` back-to-back froze the PC twice on 2026-10-01 (Gradle + Dart AOT + the owner's Chrome > 7.6 GB RAM).
  `android/gradle.properties` also sets `kotlin.compiler.execution.strategy=in-process` (no separate Kotlin daemon).
- Build recipe (one build at a time): `nice -n 19 flutter build apk --release [--dart-define=ENABLE_PRO_SIMULATION=true]`
  → copy `build/app/outputs/flutter-apk/app-release.apk` to `build_outputs/zykl-{developer-pro|user-testing}-universal.apk`.
  **Do NOT use `--split-per-abi` for test APKs**: (1) the owner's test phone rejects arm64-only APKs ("package
  appears to be invalid", most likely a 32-bit/armeabi-v7a Android), and (2) split builds get versionCode 2001/4001,
  which then blocks installing the Play build (versionCode 1) as a "downgrade". The universal APK (~45 MB) runs on
  phones (32/64-bit) and the x86_64 Linux emulator. AAB: `flutter build appbundle --release` →
  `zykl-playstore-release.aab` (no dart-define, so PRO simulation is off). Older outputs live in `build_outputs/previous/<date>/`.
- **Do not build APK/AAB unless the owner asks in that message** (owner reviews code changes on Linux first).
- Never print/commit the upload keystore (`../keystores/zykl-upload.jks`, `android/key.properties`).
- Brand: keep "Quiet Time. Physical Intent."; avoid the word "Braun" in user-facing text.

## 2026-12-17 (as) — v1.1.2 AAB built (widgets, edition-coloured sheets, steel wordmark)  (status: built 09:45; waiting for the owner's upload)
- 1.1.1+14 is live/uploaded, so this is **1.1.2+15** (commit 075b4b8, tag v1.1.2). AAB
  `build_outputs/zykl-playstore-release.aab` 63,793,721 bytes, 2026-12-17 09:45: jar verified, upload key
  SHA256 27:5B:8E:D7…, manifest 1.1.2 / com.zykl.app. The 1.1.1 AAB moved to `build_outputs/previous/2026-12-14-v1.1.1/`.
- Contains (ao) steel wordmark, (ap) widget redesign, (aq) widget textures, (ar) edition-coloured Settings/Analytics.
  Owner checked them on his phone with the 09:26 dev APK ("sudah mantap"). No full test run (the PC hangs); targeted
  suites green.
- Play release notes (en-US, 468 chars):

```
<en-US>
ZYKL 1.1.2: the home-screen widgets are rebuilt to match the app. Each one now wears your edition's finish, walnut grain, brushed steel or carbon, with the same status lamp (amber for focus, green for a break), real START and PAUSE keys, and text that no longer gets cut off. The Console widget counts down while a session runs.
Settings and Focus Analytics now take on your edition's colours, light or dark. And the ZYKL letters on the chassis are now thin cut steel.
</en-US>
```

## 2026-12-17 (ar) — Settings and Analytics in each edition's own colours  (status: committed; not in a build yet)
- Owner asked whether editions should restyle the rest of the UI. Agreed scope: surfaces follow the edition and the
  light/dark mode; NO texture behind text (legibility); the edition preview cards keep their own colours.
  (Note: the owner's screenshot looked like "dark mode with a cream dialog", but it was light mode under the dialog
  barrier; dark mode was already handled. The real gap was one warm cream for every edition.)
- `ChassisThemeState.sheetColor` (= canvas) and `sheetPanelColor` (canvas→module 0.6). Analytics: dialog = sheet,
  panels = sheetPanel, border = edition border. Settings: sheet = sheetPanel, panels = sheet. `HardwareWell` is now a
  ConsumerWidget with `floorOf(theme)` (sheetPanel sunk 8% light / 45% dark; border = edition border); analytics bar
  tracks follow it. Accents (amber ink) unchanged on purpose. Dev-pro APK built 2026-12-17 09:26 from 361cc49.
- Stills `sheetcolors analytics|settings <edition> <mode>` in stills_test; sheets
  `build_outputs/sheetcolors_analytics.png`, `sheetcolors_settings.png`. Analytics/settings/desk tests: 91 green.

## 2026-12-17 (aq) — Widgets get the edition texture (wood, steel, carbon...)  (status: committed; Kotlin compiles; NOT yet on a device)
- Owner saw the 07:59 dev APK: widgets good, but no theme texture. Launchers cannot run Flutter painters, so
  `widget_theme_sync.dart` now also renders the module colour + `MaterialTexturePainter` (vignette off) into a
  480 dp square PNG at 2.5 px/dp (`renderWidgetTexture`), cached per edition+mode in app support dir
  (`widget_texture_v1_<edition>_<mode>.png`, bump `_textureVersion` when the painter changes), and sends
  `updateWidgetTexture {path, pxPerDp}`. `WidgetTexture.kt` crops each widget's own size (dp × 2.5) from the middle,
  so grain is the same size on every widget; Android 12+ clips via `clipToOutline`, older rounds the bitmap (20dp).
  New `widget_texture` ImageView under the sheen in all four layouts; widgets re-crop on resize.
- Also: divider = faint ink colour (was the edition border, brown on Walnut); Task Dispenser paper whiter with a drop.
- Widgets only switch texture after the app has run once with the new theme (the app draws it).
- Dev-pro APK built 2026-12-17 08:45 from 3b9c589 (`build_outputs/zykl-developer-pro-universal.apk`).

## 2026-12-17 (ap) — Home-screen widgets redesigned in the app's hardware look (tester: "just raw")  (status: committed; Kotlin compiles; NOT yet seen on a device)
- Problems in the tester's screenshot: footer "STATUS: [ ▶ START ]" wrapped to two lines on the 2x2 Chronometer and
  was nearly invisible (it used the edition's pale filament colour on a light chassis), flat tinted boxes, the Task
  Dispenser on a different beige, half-empty Console and Task Dispenser.
- All four widgets: chassis + `widget_chassis_sheen` overlay (light from above; a tint would flatten gradients), the
  glass status lamp in the header (`widget_lamp_{off,focus,break}_{dark,light}`, same colours as the app: off/amber/
  green), cycle LEDs as the same lamp, "ZYKL" spaced sans like the wordmark, and a real key (`widget_key_dark/light`)
  with plain START / PAUSE in the readable text colour. Helpers in `WidgetTheme`: `lamp()`, `cycleLed()`,
  `dressKeys()`, `actionLabel()`.
- Console 2x2: big readout = today's cycles ("0/4", CYCLES TODAY) or the running countdown (Chronometer, LEFT);
  header right READY/FOCUS/BREAK; key + "N MIN" footer. Chronometer 2x2: key only in the footer (no wrap), header
  READY/FOCUS/BREAK, dial now has a crown, lit bezel, shadow and a faint elapsed sweep. Focus Strip: lamp, READY or
  FOCUS + countdown, LEDs, key. Task Dispenser: chassis like the others with the paper slip inset, five ruled lines
  (empty ones stay as lines), "+ ADD TASK" key opens the tasks.
- Verify on a device/emulator in light and dark editions before release. Dev-pro APK built 2026-12-17 07:59 from
  47e47ba (`build_outputs/zykl-developer-pro-universal.apk`; not copied to Dropbox: the `ZYKL Dev` folder there was removed).

## 2026-12-16 (ao) — ZYKL wordmark as thin cut steel (tester mockup, owner pick)  (status: committed; NOT in any build yet)
- Tester Braj sent an AI mockup: thin, wide-spaced letters "cut out of matte steel". Unlike our bold shiny metal
  (rejected 12-14) it stays quiet, so we tried it: comparison sheet `build_outputs/wordmark_steel_compare.png`
  (matte vs steel on indigo/classic dark, walnut/mono steel light). Owner picked the steel.
- `chassis_wordmark.dart`: one finish now. w500, fontSize 13.2 portrait / 14.3 landscape (was 12/13 w900),
  letterSpacing = 0.31 × fontSize. `BadgeMetal.of(dark:)` satin steel, soft band at 0.48–0.55 (no chrome horizon);
  light chassis uses darker steel (face lum < 0.12) for contrast. Lit edge 0.12 dark / 0.35 light at −0.25s.
  Same in every edition. Only the mockup's logo was taken, not its blue LEDs/glow.
- Tests: `chassis_wordmark_test.dart` rewritten (satin spread < 0.25, contrast); desk/landscape/opening/smoke
  suites 52 green. Final look: `build_outputs/wordmark_steel_final.png`.
- The v1.1.1 AAB of 12-14 08:44 (MATTE wordmark, vc14) is ALREADY UPLOADED to Play (owner, 2026-12-16). A rebuild
  at vc14 was started by mistake and stopped; the uploaded AAB is back in `build_outputs/`. The steel wordmark ships
  in the next release, which needs a version bump (1.1.2+15 or higher).

## 2026-12-14 (an) — v1.1.1 AAB rebuilt with the matte wordmark  (status: built 08:44; UPLOADED to Play by the owner)
- `build_outputs/zykl-playstore-release.aab` (63.8 MB) from 823df46: `com.zykl.app` 1.1.1 / vc 14, jarsigner verified,
  upload key `27:5B:8E:D7…`. This is the one to upload. The metal-badge build of 08:34 is archived in
  `build_outputs/previous/2026-12-14-v1.1.1-metal-badge/` (never uploaded). Tag `v1.1.1` moved to the release commit.
- Play release notes (en-US, 474 chars), drafted 2026-12-14:
  > ZYKL 1.1.1: your session stays put. Swipe the app away or let your phone close it, and the dial picks up where you left it: still running, paused, or moved on to the break, with the finished focus counted once.
  > Also new: the status lamp beside ZYKL breathes while the timer runs, amber for focus and green for a break. Monastic Lockdown now starts your focus timer, and releasing it pauses. The ZYKL letters stand raised on the chassis, and the keys lose their bright glare.

## 2026-12-14 (am) — ZYKL wordmark matte, not metal (owner)  (status: committed; NOT in the 1.1.1 AAB of 08:34)
- Owner saw (ai) on the phone: the metal shine looked wrong, "buat dop saja warnanya". `BadgeMetal.of` now gives one
  flat matte ink (dark #30343B on light chassis, bone #DAD6CD on dark), same in every edition; letters keep a short side
  wall + soft shadow (thinner than before), no lit edge on dark. Sheet `build_outputs/badge_matte.png`.
- The v1.1.1 AAB (al) still has the metal badge: rebuild it before uploading. Tag `v1.1.1` points at 2554405.

## 2026-12-14 (al) — v1.1.1 (versionCode 14) AAB built  (status: built; waiting for the owner's upload; tag `v1.1.1`)
- `pubspec.yaml` 1.1.0+13 → 1.1.1+14. Built 08:34: `build_outputs/zykl-playstore-release.aab` (63.8 MB), `com.zykl.app`,
  1.1.1 / vc 14, jarsigner verified, upload key `27:5B:8E:D7…`, obfuscated; Dart symbols
  `build_outputs/symbols/1.1.1+14-aab/`. 1.1.0 AAB archived in `build_outputs/previous/2026-12-02-v1.1.0/`.
- Contents since 1.1.0: session survives the app being closed (ag), breathing status lamp + Monastic Lockdown ↔ timer
  (af), metal ZYKL badge (ai), keys without the glare (aj).
- Tests: the full suite was not rerun before the build (two attempts made the PC hang; one stopped by the owner). Last
  full run 637 green at 6174f9e; since then desk/opening/app/settings 308 green. Website changelog v1.1.1 not written.

## 2026-12-11 (ak) — dev-pro APK rebuilt  (status: built 20:18)
- `build_outputs/zykl-developer-pro-universal.apk` (64.8 MB, 1.1.0+13) from a0fb25b: session fix, breathing lamp,
  lockdown ↔ timer, metal ZYKL badge (ai), keys without the glare (aj). Replaces the 16:24 build.

## 2026-12-11 (aj) — Keys lose the white glare in their middle (owner, light Walnut / Mono Steel)  (status: committed; not built)
- Cause: key caps carry the edition figure (`HardwareCapStyle.figured`), drawn twice for walnut and spangle, and the
  texture's panel vignette darkened the cap's rim, so the middle read as a white glare. `MaterialTexturePainter` gains
  `vignette` (default true); caps pass false. Panels unchanged. Dark mode keys also look more even.
- Comparison `build_outputs/keys_compare.png` (top before, bottom after). Tests: test/app + desk + settings 220 green.
- Tester follow-up 'don't put the letters on a slab': the badge already sits straight on the chassis, no plate.

## 2026-12-11 (ai) — ZYKL wordmark as cut metal letters on the chassis (tester suggestion)  (status: committed; not built)
- New `lib/features/desk/presentation/widgets/chassis_wordmark.dart` (`ChassisWordmark`, `BadgeMetal`): the face is
  one `Text` under a `ShaderMask` metal gradient; a painter draws the side wall, lit top edge and cast shadow from the
  same text layout (so `find.text('ZYKL')` still finds one). Chrome on every edition (dark horizon on light chassis
  for legibility), polished brass / copper on those two editions. Same size as before, both portrait and landscape.
- Stills: `film_capture/stills_test.dart` gains `badge <edition> <dark|light>`; comparison sheet
  `build_outputs/badge_compare.png` (before/after steel, plus brass, copper, walnut, cream).
- Tests: `test/features/desk/chassis_wordmark_test.dart` (2); desk + opening suites 86 green; analyze clean.
- Tester reply drafted (English, casual). Not in the dev-pro APK of 16:24.

## 2026-12-11 (ah) — dev-pro APK built with the session fix  (status: built 16:24; not committed to git)
- `build_outputs/zykl-developer-pro-universal.apk` (64.8 MB, `com.zykl.app.devpro`, 1.1.0+13) from 6174f9e: session
  restore, breathing status lamp, Monastic Lockdown ↔ timer. Built with `scripts/build_test_apks.sh developer-pro`.
- Owner briefly asked for the AAB, then corrected to the dev APK. No version bump made; the next Play AAB needs
  versionCode 14 (1.1.0+13 is live).
- Earlier today the PC lagged: RAM full from Chrome (~6 GB, 26 tab processes), swap 2.8/3.8 GB. Nothing of ours was
  running; nothing stopped.

## 2026-12-11 (ag) — The session survives the app being closed (tester bug report)  (status: committed; not built, not released)
- Tester report: "many times I have lost the current session progress either when the app minimised or
  accidentally cleared the app from recent". Cause: the dial (phase, cycle, time left, running/paused) lived only in
  the Dart `ChronoDialController`. A swipe from recents destroys the Flutter engine; some phones (Oppo/Realme/
  Xiaomi...) also kill the process in the background. On the next launch the dial stood at 25:00 focus 1/4; nothing
  asked the native service (which on stock Android kept counting and rang at the end) or stored the session.
- Fix: `lib/features/timer/domain/live_session.dart` (`LiveSession`, `FileLiveSessionStore` = `live_session.json`
  in the app support folder, written atomically; `MemoryLiveSessionStore` for tests; `liveSessionStoreProvider`).
  `ChronoDialController` (7th constructor arg = the store) saves the dial on every real change through a state
  listener keyed on phase/cycle/target/running/end time (running: wall-clock end, moved only when it shifts > 3 s,
  so nothing is written per second); `start()` saves again after it sets the session start and native id. Nothing
  is written until `restoreSession()` has read the saved one (the profile restore at launch would overwrite it).
  `restoreSession()` runs after `restoreProfile()` (provider) and only on an untouched dial:
  - running, end ahead: keeps running; the native countdown's own time if the service outlived the app (same
    session id), else wall clock and `_startNative()` restarts the service (notification, widgets, end chime);
  - running, ended while closed (or the service reports its end): a focus is recorded once, after importing the
    native pending sessions and checking `AppDatabase.hasFinishedFocusStartedNear(end - target)` (the service
    records its own as startedAt = end - target); the dial stands on the next phase (long break after the last
    cycle), not running, no chime;
  - paused / standing: back as it was, the session's first start and slip kept (a later reset records the right
    minutes).
  Widget and notification actions that arrive while the app is opening wait for `sessionRestored`
  (`app_widget_service.dart`), so RESUME does not start a fresh countdown over the restored one.
- Not covered (needs the phone's own settings): a phone that force-stops the app on a swipe also cancels the end
  alarm, so no chime at the end while closed; the dial is still right when the app is opened again. A one-time hint
  to allow background activity on such phones could come later.
- Tests: new `test/features/timer/session_restore_test.dart` (13). `flutter analyze` 0 issues, full suite 637 passed
  (1 skipped).
  Docs: `docs/zykl-summary/01_APP_ARCHITECTURE.md` §3 and §8.

## 2026-12-10 (af) — Monastic Lockdown runs the timer; the status lamp breathes, DARK-switch size  (status: committed `b82d58a`; dev-pro APK built 22:09 for the owner's phone test; not released)
- Tester feedback (WhatsApp, via the owner; do not name the tester in public text without their consent):
  (1) the dot beside ZYKL should breathe while the timer runs, grey when paused/off, whatever the theme or Lockdown;
  bigger, the size of the DARK switch's lamp; (2) starting Monastic Lockdown should start the timer, leaving it
  should stop it. The tester also asked for green = focus, yellow = break: NOT done, the owner was advised to keep
  amber = focus / green = break because the dial needle and filament, the split-flap LED and the profile LEDs all use
  `TaktColors.patinaOlive` for a break. Owner decides; a swap would have to change all of them.
- `TimerStatusLed` (`lib/features/desk/presentation/widgets/timer_status_led.dart`): now the `HardwarePilotLamp` of the
  DARK switch at 13 px (both layouts; was a 6/7 px dot). An unlit lamp with the lit one fading in over it; the lit
  one breathes (`_Breathing`, opacity 1.0 → 0.3 → 1.0, 1.5 s each way, ease in/out) while the timer runs, stops at
  full glow; steady with "remove animations". Lockdown alone no longer lights it (the MONASTIC key has its lamp).
  Widget tests: a running timer now never settles (`pumpAndSettle` times out): pump fixed durations.
- Lockdown ↔ timer: `FocusLockController.onEngaged` / `onReleasedByHand` hooks, set by `chronoDialProvider` like
  `isTimerRunning`. Engage → `ChronoDialController.startForLockdown()` (quiet start; a stopped break switches to focus,
  like the launcher's "Start focus"; running timer untouched; nothing during the custom setup). Release by hand
  (unlatch bar) → `pauseForLockdownRelease()` pauses a running FOCUS (quiet; minutes kept, not reset); a break keeps
  running. `completeUnlock(byTimer: true)` = the countdown's own AUTO-RELEASE at 00:00, which pauses nothing (it must
  not pause the auto-started break). Lockdown-only sessions (`isLockdownOnly`) now only happen if the timer cannot
  start (custom setup active) or is paused during the lock.
- Found on the way: the unlatch bar's "HOLD 5s TO UNLATCH" overflowed by 22 px in the landscape console pane when the
  timer runs (old bug, now common because the lockdown starts the timer): the label row is in a `FittedBox`.
- Tests: new `test/features/timer/lockdown_timer_link_test.dart` (7), `timer_status_led_test.dart` rewritten (5),
  desk_screen lock tests pump fixed times and pause the timer at the end. `flutter analyze` 0 issues, full suite
  624 passed (1 skipped). Stills checked (dial dark/light, lock dark): the lamp matches the DARK lamp.
- Dev-pro APK built 22:09 from `b82d58a` with `scripts/build_test_apks.sh developer-pro`:
  `build_outputs/zykl-developer-pro-universal.apk` (64.8 MB, `com.zykl.app.devpro` "ZYKL Dev" 1.1.0 vc 13, installs
  beside the Play app), sent to the owner's phone. No AAB, no version bump. For the tester send a user-testing APK,
  never dev-pro (it unlocks PRO).
- Same tester, two more questions (answered by the owner, nothing changed): (a) why the VOL thumbwheels move in 5 %
  steps, not 1-100: on purpose, a click + haptic per detent so it is set by feel (20 detents, like a stepped hi-fi
  attenuator); 2 % (50 detents) would be the compromise if the owner wants finer. (b) sync MASTER VOLUME with the
  phone's media volume without the system volume UI: possible (`AudioManager.setStreamVolume(STREAM_MUSIC, i, 0)` +
  a volume ContentObserver), advised against: it would move every app's volume and Android has ~15 media steps.
  The owner also told the tester they would try green = focus / yellow = break: open, ask before building it.

## 2026-12-07 (ae) — Install link zykl.app/get, community or topic per post; glyph boxes fixed in every video  (status: done; website film `a910be3` pushed 2026-12-08 with the owner's OK, live and checked)
- Owner: the @zykl.app replies must invite people to INSTALL, not to try things in the browser: use
  https://zykl.app/get (the Worker forwards it to Google Play). Pack 4 `posts.py` (CAPTION_LINK C1/C5/C7/C14 =
  the /get link, REPLY for the rest, C19 none) and pack 5 `posts.py` (U1-U6) rewritten; no #instruments / #film /
  /privacy / /changelog links any more. Longest caption 386.
- Owner: add "Community or topic" so posts reach the target audience. Every post of the three packs now has `tag`
  (one community or topic) + `tag_backup` (a plain topic if the community does not come up in the composer); the
  docs print "Community or topic: Design Threads (community) · if it does not come up: Design" and a how-to
  paragraph. Official communities used (seen in Meta's launch lists, 200+ exist): Design Threads (dial, editions,
  dark/light), Tech Threads (launch, price, what's new, privacy; founder dev posts), Music Threads (records, the
  bowl), Book Threads (C17, a reading sound); plain topics Productivity, Pomodoro Technique, Mindfulness (C19).
- Videos: the capture fonts also lack 📊 and ➔ (the telemetry slip's "[ 📊 VIEW FOCUS ANALYTICS & CHARTS ➔ ]") and
  the ✕ of its "[ CLOSE ✕ ]". `patch_tear_x.py` now searches the whole width and draws by ink: grey box = ✕, amber
  boxes = 📊 (leftmost, Noto Color Emoji as on Android) / ➔ (DejaVu Sans Bold). 🔒 and ✓ never show (captures
  run with PRO unlocked). New `film_capture/patch_tear_x_dirs.py` patches whole frame folders in place and keeps
  only small crops of the old pixels (`~/.cache/zykl-film/backup_tear_fix_2026-12-07/tofu_video_backup/`).
- Detector, final form (`tofu_boxes`): (1) fixed thresholds on bright paper (stills), with a ring of paper all
  round (a light key's face between the strokes of an engraved L had passed: feat_hardware 1133, restored);
  (2) `relative_boxes`: ink = darker than the 15 px local mean by 9, so the light theme's slip paper (~218) and paper
  under a sheet's scrim (~106) work; hollow, hairline (1-2 px, a 0/O has 3 px strokes), the four exact corner pixels
  inked (an O's are not), sides checked over 2 px (a fading box spills one faint column). Glyph choice: two boxes on a
  line = 📊 left / ➔ right whatever the colour (fading slips wash the amber out); a lone box after a word = ✕ (grey)
  or ➔ (amber), after only '[' = 📊. The telemetry slip's fade frames (analytics 37-40, 98-102; desk 31-34, 97-102,
  357-364, 378-382) were checked at the slip's fixed box positions and drawn with the fade's opacity.
- Patched 3,955 boxes in 9 folders: content feat_dispenser/editions/analytics/hardware, prev_dispenser/desk/teaser
  (prev_dispenser and prev_desk RE-CAPTURED with `run_content.sh`: 642 / 788 frames, the same as before), film
  screens3 disp_dark/light. Every replaced box clusters at the label's own x (967 TEAR, 321/820 VIEW, 895 CLOSE;
  a few shifted slips mid-animation, each checked by eye). Clean, nothing to do: feat_dial/lockdown/vinyl, film
  lock/crown/vinyl. Old versions of every re-made video kept in `~/.cache/zykl-film/backup_tear_fix_2026-12-07/old_videos/` (moved out of /tmp before a shutdown).
- Re-made (scratchpad `redo_videos.sh`; compose to scratch, then `cp` onto the delivered file so every hard link in
  Konten 4/5/Founder follows): Konten 4 feature Dispenser, Editions, Analytics; Konten 5 preview Dispenser, Desk,
  teaser; zykl.app promo `Video Demo Flat ZYKL/ZYKL_Demo_Hardware_4x5.mp4`; the 1.1 film 16x9/9x16 dark/light
  (`build.py <theme> <aspect>` + `render -w 1 --crf 14`, index.html left on dark 16x9), its copies Konten 4 media
  01/09 and the website's four cuts (1280x720 / 720x1280, CRF 25, AAC 96k; posters unchanged). Checks: same length
  for every video; frames without slips identical (mean diff 0); the film differs only at 25.5-27 s (the tasks shot).
- Not re-made: the old 1.0-era demos (`Video Demo Flat ZYKL/*` from 11-08, Konten baru / Konten 3 clips): their
  capture frames are gone and they show the 1.0 UI, superseded by the 1.1 clips.

## 2026-12-07 (ad) — zykl.app links on every @zykl.app post (packs 4 and 5)  (status: made; owner reviews)
- Owner: the ZYKL account is for direct marketing, add a link to zykl.app, in a reply or the caption.
- Pack 4 `source/posts.py`: C1, C5, C7, C14 (the posts that ask for the install) end with the link in the caption
  (C7 -> zykl.app/changelog); every other post gets `reply`, a ready first reply from @zykl.app with the page that
  fits: #instruments (the dial, slips, unlatch play in the browser), #soundscapes (the 8 free records play there;
  C3 Warm Tape, C10 Clair de Lune, C17 Kyoto are among them), #film (follows the site's DARK // LIGHT rocker),
  /privacy (C12), plain zykl.app. C19 (holiday) has none on purpose. Longest caption now 407. Pack 5
  `source/posts.py` the same for U1-U6 (replies only). Both make_docx.js print a FIRST REPLY box under the caption;
  pack 4's brand doc adds a "Links to zykl.app" note, a Link column in the calendar and the link in the two-voices
  table. Founder posts unchanged (no links in the caption, by design).
- No UTM tags: the site has no analytics, and /get forwards to Play without passing a query on.

## 2026-12-07 (ac) — Founder video posts FV1-FV5; vinyl preview's "33⅓" headline fixed  (status: made; owner reviews)
- Owner: "Tambahkan juga konten video di akun threads founder namun hanya diganti gaya bahasa captionnya saja."
- `source/founder_posts.py` (sorted by date now) adds five video posts in the founder voice, the same clips as the
  brand, hard-linked into `Founder/media/`: FV1 Thu 10 Dec preview dial ("winding a watch, not filling in a form",
  flagged as the owner's intent), FV2 Sat 12 editions feature (12 finishes x dark/light = 24 looks), FV3 Mon 14
  preview dispenser (five per slip, on purpose), FV4 Mon 21 preview vinyl (the WhatsApp ask: a wheel, not a slider;
  now one for the app, one per record), FV5 Thu 24 preview desk (Lockdown's 5 s, callback to Konten 3 F9). Each tip
  says when @zykl.app posts the same clip (pack 5 U3-U6 on Dec 28-31, C14 on Dec 20). The founder doc now has 14
  posts, "most evenings", a Videos row in the two-voices table.
- **Found and fixed:** `ZYKL_Preview_Vinyl_1.1_4x5.mp4` (Konten 5 preview_videos = media/05_Dec30 = Founder FV4)
  showed Inter's "NO GLYPH" box in its last headline "And back down. 33⅓ RPM." (Inter-700.woff2 is a subset).
  `compose_flat.Headline` now draws glyphs Inter lacks from DejaVu Sans Bold on Inter's baseline (checked: no other
  headline in CLIPS needs it). The capture frames were gone, so new `promo/Konten/demo/fix_headline.py` repainted only
  the headline rows of the 119 frames of that chapter (start found by matching the write-in, frame 555), same
  write-in and end-card crossfade math as compose_flat, re-encoded CRF 18 slow, audio copied; written in place
  (hard links follow; original kept in the session scratchpad only).

## 2026-12-07 (ab) — Threads pack 4 split into ZYKL / Founder, images without 3D phones; the TEAR ✕ fixed in stills  (status: made; owner reviews; videos still show the box)
- Owner: "Perbaiki media gambarnya juga agar tidak semuanya menggunakan 3D mockup device. Pisahkan konten untuk di
  posting pada akun resmi ZYKL di threads dan konten untuk di posting oleh founder ... akun founder, bahasanya lebih
  natural seperti mengobrol jadi tidak terlihat marketing jualan."
- `promo/Konten/Konten 4 (ZYKL 1.1)/` (untracked) is now `ZYKL/` (docx + `media/`, the 21 @zykl.app posts),
  `Founder/` (docx + `media/`, F36-F44), `feature_videos/`, `source/`. Konten 6 moved in (F36 image ->
  `Founder/media/F36_Dec07_thanks_tester.png`, its old script/notes -> `source/founder/`); the Konten 6 folder is gone.
- **@zykl.app images** (the 7 image posts were all tilted Desain 6 phones, one with a fake DND card; their copies
  live on in Desain 6, the media hard links were removed): new 1080x1350 in the Desain 7 look, from
  `source/zykl_images/` (HyperFrames; `source/build_threads.py` imports Desain 7's `build_store.py`, assets are hard
  links of Desain 7's + `assets/cut/dial_crown.png` by `make_crown_cut.py`, the crown pulled out). 03 the TP-01 deck
  (Warm Tape & Felt Piano, as the caption), 05 twelve dials, 07 "Rebuilt as hardware" (dial + dispenser + deck),
  15 the crown dial "PULL // WIND // PRESS", 18 dispenser + slips: no phone; 16 lockdown and 21 week analytics: a
  straight whole phone. Captions unchanged.
- **Founder pack** (`source/founder_posts.py` -> founder_posts.json; voice: "I", chatty, no prices / "download" /
  links in the caption, ~19:30 WIB every other day): F36 thanks tester (Mon 7), F37 one switch (Wed 9), F38 the
  diff (Fri 11), F39 do you take the break (Sun 13, text), F40 the bowl rings out (Tue 15), F41 poll: next = Quick
  Settings tile / second hand / ticking sound (Thu 17, tester list #1 #6 #7/8), F42 MINUTE TICK story (Sat 19, text),
  F43 end-of-year question (Tue 22, text), F44 year one (Sun 27). Images by `source/founder/make_cards.py` (system
  python3 + playwright, founder-card style, no phones): F37 flat screenshots 1.0 (Konten 3 screen recording, Oct) vs
  1.1, F38 `git diff --shortstat v1.0.11 v1.1.0 -- lib` (52 files, +5,385, −2,940; 25 commits in lib/; 613 tests),
  F40 the singing bowl's real waveform from git (v1.0.11 3.6 s cut mid-ring vs v1.1.0 4.1 s), F44 Oct 5 / Oct 27 /
  Nov 30 / Dec 7. Docs: `source/make_docx.js brand|founder` (both docs carry a "two accounts, two voices" table);
  NODE_PATH = docx@9 installed offline from the npm cache into the session scratchpad (`npm install --offline`).
- **TEAR ✕ was an empty box in every capture.** `animated_receipt_strip.dart` 'TEAR ✕' is 'monospace' = Noto Sans
  Mono in `loadFilmFonts`, which has no U+2715, and `flutter test` has no per-glyph font fallback (a DejaVu Sans
  fallback family was tried and reverted: no effect; fontTools not installed). New `film_capture/patch_tear_x.py`
  finds the boxes (hollow upright rectangles on the slip paper, two passes for the fainter 10" stills) and draws ✕
  in the label ink, in place (hard links follow). Patched: stills_v11 tasks / archive dark+light / tester list,
  stills_tab7 desk dark+light, stills_tab10 desk dark+light / lock tasks (25 boxes; originals copied to the session
  scratchpad only). Re-made from them: Desain 7 cutouts (make_cutouts.py) and images 02 + 07, tablet 7" 02 + 07,
  tablet 10" 02 + 04 + 07; Konten 5 Up Close 03 (images/ + media/ are one file); F36; the new pack 4 images.
  **Run patch_tear_x.py after any new still with slips.**
- **Not fixed: videos.** Every captured clip with slips (1.1 film, feature + preview dispenser/desk clips, teaser,
  website film) shows the small box; fixing = run patch_tear_x.py over the captured frames
  (`~/.cache/zykl-film/content/<clip>/`) and re-compose. Waiting for the owner.

## 2026-12-07 (aa) — Threads post: thanks to the tester, founder account  (status: version A + image made; owner fills in the name, posts after 1.1 is live)
- Owner decision (y): tester credit only on Threads, not on the site. Owner: not stiff, chatty, from the founder's
  account (@rickyprayasa, voice of `Konten 3/Founder/zykl-threads-pack-3-FOUNDER.docx`: "I", contractions, short
  lines, ends with a question, ~19:30 WIB, one topic tag). Name/handle unknown: ask the tester first (consent; never
  phone or email); "they" for the tester. Facts = the five list items shipped in 1.1.0 (#15, #11, #4, #14, #13);
  the hook plays on founder post F11 (Oct) that claimed "zero clicks" in the loops, the tester still heard the jump
  (#4, fixed in 1.1 with CrossfadeLooper).
- A (486 chars with placeholders, keep the handle short or trim a line):
  > Remember when I said ZYKL's loops had zero clicks?
  > [Nama] found one. Then 14 other things.
  > The whole list came in on WhatsApp. Five are fixed in 1.1:
  > · your rhythm survives a restart (Custom minutes too)
  > · auto-start can do breaks only
  > · the loops are actually seamless now
  > · the bowl, gong and chime ring all the way out
  > · purged slips still show up in analytics
  > Thanks, [@handle]. Testers like you make solo dev way less lonely.
  > What's the most annoying bug you've ever reported?
- B (403 chars):
  > Real talk: some of the best bits of ZYKL 1.1 started as a WhatsApp message.
  > [Nama] tested the app and sent me 15 things that bugged them. Not "nice app bro". Actual, specific, slightly
  > painful stuff.
  > Five are fixed in 1.1, including the loop click I swore was gone.
  > [@handle], thank you. You made this update better than I could have alone.
  > Do you ever send devs feedback, or just quietly uninstall?
- Timing: the evening after the 1.1 launch post (pack 4 C1), or quote-post C1.
- Owner picked A and asked for an image: `promo/Konten/Konten 6 (Founder thanks tester)/` =
  `F36_thanks_tester_1080x1350.png` (founder-card style of Konten 3 `_source/img/gen.py`: brass frame, "[ THANK
  YOU ]", "15 things to fix. / 5 shipped in 1.1.", the real 1.1 dispenser with the five fixes stamped DONE, no
  personal name, @zykl.app) + `F36_thanks_tester.txt` (caption, tag, timing, checks) + `source/make_card.py`
  (system python3 playwright; uses the installed chromium_headless_shell-1234, the pip playwright wants 1248, not
  downloaded). Screen: new still `tester list classic dark` in `film_capture/stills_test.dart` (5 tasks, all
  stamped), FILM_PR=4 FILM_TOP_INSET=28 -> stills_v11; dispenser cut 88..1448 x 653..3200 px, r 26.

## 2026-12-07 (z) — Website live with 1.1; interactive demos rebuilt in the 1.1 look; OGG audio  (status: pushed `3086996` with the owner's go)
- Owner: "Sudah rilis, push websitenya sekarang" -> zykl.app pushed `2ffa22a` (7dc98f2 + changelog date 2026-12-07,
  the live date as for v1.0.9); Cloudflare deployed, https://zykl.app/changelog shows v1.1.0. NOTE: the owner's
  Play screenshots right after showed 1.1.0 still "not yet submitted" (store-listing review in progress); advised
  "Restart review" so the release and the new screenshots are reviewed together.
- Owner: make the site's interactive demos 3D like 1.1. zykl.app commit `37a0e0a` (local only):
  - `public/images/hw/dial-face-{dark,light}.webp`: the app's own dial face + crown, no hand/digits, transparent with
    its case shadow. Rendered by `film_capture/web_assets_test.dart` (new; `FilmScene.run` with a `home:` that paints
    `ChronoDialPainter(drawHand: false)` + `CrownPushButton` from the theme's edition values; FILM_PR=3,
    FILM_DIR=~/.cache/zykl-film/web; crop (40,40)-(344,368) dp, resized to 687x741, WebP q88 ~35 KB).
  - `src/components/hardware/dial.tsx`: DialFace / DialHalo / DialReadout / DialHand / DialGlass on the site's
    340 viewBox (bezel r 140 = app 124 dp x 140/124); hand, cap, counterweight, crystal glare copied from
    ChronoDialHandPainter. Used by HeroDial (wedge/arc/mode text removed; halo when running; lock pip moved to 6
    o'clock because the crown sits at 12), DialKnob (rhythm keys 25/5 DAILY, 50/10 DEEP, 15/3 QUICK + START) and
    ChronometerDial25D (overlay; status strip + keys).
  - `src/components/hardware/record.tsx`: record colours TK-01..TK-20 (= VinylTrack.labelColorHex), sleeve art as
    _SleevePainter (3 patterns), Vinyl + RecordSheen. Used by VinylPlayer (ZYKL TP-01: strobe-dot platter, record in
    its colour spinning at 1.8 s/turn, tonearm swinging 25.9 deg onto the grooves, record level wheel = volume,
    sleeves to load), SoundLibrary (sleeves + label colours) and the overlay's TP-01 card.
  - ReceiptPrinter: DISPENSER: 5 MAX module, LEDs per slip, slot, one zigzag paper slip per task, [DONE] VERIFIED
    stamp, TEAR per slip -> ARCHIVE // DRAWER 01 pill + drawer. LockdownDemo: status strip, MONASTIC LOCKDOWN key, the
    emergency unlatch bar (knurled grips, light pipe, 5 s hold). Overlay flanks restyled the same way (localStorage
    tasks and audio controls kept); its two decorative cards removed (one said the soundscapes were a "DSP
    simulation", they are recordings).
  - CSS in `src/app/globals.css` (hw-on-dark/light, hw-key, hw-panel, hw-module, hw-screw, hw-slot, hw-slip, hw-stamp,
    hw-pill, hw-label, hw-led, hw-unlatch); dark finish under [data-theme="dark"], light otherwise.
  - Owner asked whether records should play on the site: the free 8 play (they are free in the app), the 12 PRO
    records have no audio on the site at all (tapping one shows the Studio PRO toast); kept that way, no teasers.
  - Audio (`3086996`): the 8 free records' 1.76 MB WAVs replaced by the app's own OGGs (copied from
    `assets/audio/*.ogg`, 150-280 KB, 40 s) + 64 kbps MP3 twins for Safari; `playableAudioUrl()` in
    `src/data/soundscapes.ts` picks one at play time, the overlay's <audio> lists both <source>s. Unused
    `public/audio/vinyl_surface_crackle.wav` left in place.
  - Owner said "ganti audionya ke OGG lalu push": 37a0e0a + 3086996 pushed to production.
  - Checked in `next dev` at 1280, 1000 and 375 px, dark and light (dial drag, keys, print/stamp/tear/archive, needle
    drop + spin, lockdown hold 5 s, overlay); `npm run build` OK, home JS 44.1 -> 41.6 kB.

## 2026-12-07 (y) — Desain 7 tablet images; website updated for 1.1 (committed, NOT pushed); tester credit  (status: owner reviews; website push waits for the owner)
- **Tablet images** (`promo/PlayStore Promo/Desain 7 (Mixed v1.1)/tablet_7in/` 8 x 1080x1920 and `tablet_10in/` 8 x
  1440x2560, RGB PNG): the same eight compositions; 01/02/06/08 have no device, 03/04/05/07 carry a copper tablet
  (`assets/lib/tablet.js`: phone2.js's materials on a tablet body, 1.6 screen, camera in the top bezel, keys on the
  top/right edge; `store_tab.js` poses it; `build_store.py tab7|tab10`, 10" = the 1080x1920 layout at zoom 4/3 with
  the canvas drawn at full size). Screens are the app's real tablet layouts:
  `film_capture/capture_kit.dart` now reads `--dart-define=FILM_VIEW=800x1280` (10", stacked console: dial + module)
  or `600x960` (7", the phone column at 1.25x); `run_stills.sh` passes FILM_VIEW; `stills_test.dart` `_tapTab('TASKS')`
  falls back to DISPENSER on tablets, new stills `desk classic dark|light` (3 slips + dial 7 min in) and
  `lock tasks classic dark`. Captured: `FILM_VIEW=800x1280 FILM_PR=2` -> `~/.cache/zykl-film/stills_tab10`,
  `FILM_VIEW=600x960 FILM_PR=2.6666667` -> `stills_tab7` (1600x2560), hard-linked into `assets/stills_tab{7,10}`.
  (`lock tasks` fails at 7": the lock switch is on the DIAL tab there; 7" uses `lock classic dark`.)
- Owner on 03/04: no floating UI on the vinyl image (the sleeve + disc covered the turntable) and no tilt on the
  lockdown image (the bottom, HOLD 5s TO UNLATCH, was cut off). Now both are straight phones/tablets showing the whole
  screen (phone h 1320 at (540,1210); tablet h 1250 at (540,1216)), on phone, 7" and 10". 05 still lifts the heatmap
  card out (not flagged; offered to remove it too).
- 1.1.0 AAB (vc 13) uploaded by the owner to a Production release on 2026-12-07 (release name "13 (1.1.0)").
  Release notes (en-US, 454 chars):
  > ZYKL 1.1: the hardware goes 3D. A watchmaker's dial with a real crown, a rebuilt turntable whose tonearm lifts and
  > lowers on its cue, records in printed sleeves, and recorded clicks for every key and wheel.
  > Also new: auto-start for breaks only or every phase, your rhythm and Custom minutes survive a restart, seamless
  > soundscape loops, chimes that ring out fully, purged slips stay in Focus Analytics, and updates from Google Play
  > right inside the app.
- **Tester credit**: owner decided NOT on the website; only in a Threads post later (none written yet).
- **Website** (`zykl.app`, local commit `7dc98f2`, NOT pushed: push = production deploy; ask the owner, best on the
  day 1.1 is live on Play, since the changelog badge says "LATEST // ON GOOGLE PLAY"):
  changelog v1.1.0 (the 12-02 draft); the 4 film cuts in `public/video/` replaced by the 1.1 film v7 re-encoded to
  1280x720 / 720x1280 (CRF 25, ~2.2-2.5 MB, posters = end card at 34.3 s), `FILM_VERSION ?v=2026-12-07`, film blurb;
  `public/images/og_preview.png` = new 1200x630 card (dial object, no version/price; old one said v1.0.0, 100% FREE,
  Android 14+); InstrumentsStory copy (rhythm keys + crown, archive drawer, records in sleeves); privacy: new section 4
  "Updates from Google Play", UPDATED 7 December 2026; sitemap lastmod. Verified in `next dev` (film plays both twins,
  privacy renders) and `npm run build` (static export OK). The first dev load showed "Uncaught SyntaxError" and dead
  buttons; it was a first-compile glitch (gone after a recompile, same code).
- Not done (bigger job, offered to the owner): the site's interactive instruments (HeroDial, DialKnob, ReceiptPrinter,
  VinylPlayer, LockdownDemo, ZenFocusOverlay, SoundLibrary sleeves) are still drawn in the 1.0 flat style.

## 2026-12-07 (x) — Play Store Desain 7: mixed looks, not every image a 3D phone  (status: made; owner reviews)
- Owner: redo the Play Store images, not all on the 3D device mockup; mix in the OPAL / WLLT-e reference looks
  (`/home/tuneeca/RSQUARE/Android/OPAL/*.webp`, `WLLT/branding/play/en/`). Mid-way: "Style nya jangan sampai keluar
  dari style aplikasi ZYKL ... jangan terlalu berlebihan buat floating UI" -> glass chips, fake notifications and
  glass feature cards were removed; only real app parts are lifted out.
- `promo/PlayStore Promo/Desain 7 (Mixed v1.1)/` (HyperFrames project like Desain 6; `phone2.js` + `three/` hard
  links to Desain 6, `store.js` copied and now allows scenes with no phone): 8 x 1080x1920 + feature graphic
  1024x500, 24-bit RGB PNG.
  01 the dial as an object + the presets panel (no phone, headline left) · 02 dispenser slot + three paper slips
  (no phone) · 03 straight phone + the TK-02 sleeve and its disc sliding out · 04 tilted 3D phone, lockdown ·
  05 straight phone + the year heatmap card lifted out ("YEAR VIEW // STUDIO PRO" mono line) · 06 all 12 editions
  as dial objects with their app names ("4 FREE // 8 WITH STUDIO PRO") · 07 two tilted 3D phones, archive dark/light
  · 08 "And plenty more" on the app's own hardware panels (screws, LED, mono) + a Studio PRO spec plate.
  Feature graphic: wordmark + "Quiet Time. Physical Intent." + the dial object bleeding off the right.
- `source/make_cutouts.py` (run with `/home/tuneeca/Clippers/.venv/bin/python -I`, needs numpy) cuts RGBA pieces
  from `~/.cache/zykl-film/stills_v11` into `assets/cut/`: 12 dials (circle r 497 px at (768,1498) + crown),
  presets, dispenser head, heatmap card, sleeve, deck, 3 slips (zigzag alpha). New stills captured for it:
  `dial {cream,bauhaus} light`, `dial {steel,titanium,carbon,obsidian,copper} dark`.
- `source/build_store.py` writes index.html (8 scenes, one per second; `fg` = feature graphic), then
  `HYPERFRAMES_CACHE_DIR=~/.hyperframes-cache npx --yes hyperframes@0.10.8 snapshot --at 0.5,...,7.5`; the PNGs are
  converted to RGB. Facts checked: 12 editions (4 free), 5 chimes, auto-start modes, backup/CSV, no account/servers
  (website FAQ), PRO = 20 records + 12 finishes + year heatmap, one payment.
- Not uploaded anywhere (Play Console is the owner's).
- Owner on 07: "Mockup device ini terlihat jelek". Cause: both phones the same size (same depth) at yaw +-24, so they
  cut through each other in 3D and left a straight seam with no rim, and both were cropped. Now two whole phones at
  different depths (dark h 960 behind, light h 1060 in front, yaw +-14), only a small overlap. Lesson for any
  multi-phone scene: give overlapping phones different h (depth), or they intersect.

## 2026-12-05 (w) — Old film caches deleted; AAB 1.1.0 checked (not rebuilt); tester credit advice  (status: done; credit = owner's call)
- Owner OK'd deleting the old recordings. Deleted from `~/.cache/zykl-film` (all dated 2026-10, 1.0 UI): `frames/`
  (old film captures; the film 1.1 camera is already measured in `zykl.app/promo/Video Film ZYKL 1.1/source/
  measure_*`), `content/{overview,reading,writing,studying,coding,creative,languages,admin}`, the October
  `content_smoke/*`, `smoke/`, `stills_smoke/`, `render/`, `render_remaster/` (chunks; the final Remaster MP4s are in
  `zykl.app/promo/Video Motion Remaster/`), `preview_dial/`, `preview_full540/`, `content_videos_v2/` (old v2 renders;
  v3 is in `promo/Konten/Konten 1/video/`). Cache 15 GB -> 4.1 GB; disk free 2.2 GB -> 13 GB. Kept: `stills_v11`,
  `content/feat_*` (1.1 captures, incl. `feat_hardware` of 11-30), `content/prev_teaser`, the 11-30/12-01 smoke runs,
  small logs.
- Owner asked for the newest AAB: `build_outputs/zykl-playstore-release.aab` (1.1.0 / vc 13, 2026-12-02 16:09) is
  still current. Since tag `v1.1.0` only `film_capture/`, `promo/` and this log changed (no `lib/`, `android/`,
  `assets/`, `pubspec`); Flutter is still 3.47.8; `jarsigner -verify` OK, upload key `27:5B:8E:D7…`. Not rebuilt
  (same code = same app). A rebuild is only needed if 1.1.0 gets an app change first, e.g. an in-app credit line
  (vc 13 if not yet uploaded to Play, vc 14 if it was).
- Tester credit (the WhatsApp tester behind #4, #11, #13, #14, #15, all in 1.1.0; entry 2026-12-02 says they asked
  for changelog + in-app "with thanks to"). Advice given: yes on the website changelog (one thanks line on v1.1.0,
  name/handle as they choose, with their OK, never phone/email); in-app a small "WITH THANKS TO" line by the version
  / licenses rows in Settings (`takt_settings_sheet.dart`), needs a build; not inside the promo videos/images; one
  Threads thank-you post or reply is fine. The changelog draft in the website repo has no credit field yet
  (`ChangelogRelease` in `src/data/changelog.ts`); not pushed (push = production deploy).

## 2026-12-05 (v) — 1.1 UI previews, teaser, "Up close" images, Threads pack 5  (status: made; owner reviews)
- Owner: "Buatkan juga preview fitur dengan interaksi yang lebih banyak untuk memperlihatkan animasi-animasi UI nya
  agar bisa membuat publik penasaran. Buatkan juga konten gambar nya".
- Everything in `promo/Konten/Konten 5 (Preview UI 1.1)/` (untracked, like Konten 4): `preview_videos/`, `images/`,
  `media/` (hard links in posting order), `zykl-threads-pack-5-ZYKL-1.1-up-close.docx` (`source/posts.py` ->
  posts.json -> `source/make_docx.js`, NODE_PATH = a folder with docx@9), `image_source/` (HyperFrames).
- **Preview videos** (4:5, flat demo style, app sounds only): `ZYKL_Preview_{Dial 32.6 s, Dispenser 26.4, Vinyl 25.9,
  Desk 31.3}_1.1_4x5.mp4`, 5-6 interactions each, UI motion never shown before: the 4.2 s boot handing over to the desk,
  the crown setting all three stages, a session ringing into its break (the phase is jumped to its last 2 s off
  camera, `_skipTo`), two stamps + two tears + the archive drawer sliding out, paging the record crate, the record
  level wheel, lifting the tonearm, the spec plate printing today's slip, analytics DAY/MONTH/YEAR heatmap, the 5 s
  unlatch, the DARK/LIGHT switch. Captured with `film_capture/run_content.sh prev_dial prev_dispenser prev_vinyl
  prev_desk` (new `content prev_*` tests), composed with `compose_flat.py prev_<x> --out ...` (new CLIPS entries).
- **Teaser** `ZYKL_Teaser_UI_1.1_4x5.mp4` (32.6 s): nine moments cut from those captures by
  `promo/Konten/demo/make_teaser.py` (frames hard-linked into `~/.cache/zykl-film/content/prev_teaser`, sound events
  kept on their frames, a soundscape playing at a cut restarted/stopped at the segment ends); `compose_flat.py`
  loads its chapters/zooms from `make_teaser.clip_config()`.
- Capture fixes: `FilmAudioService.playAlarmChime` now logs `chime:<id>` (the bell at the end of a phase was silent in
  the mix); `film_capture/film_seed.dart` `seedYear()` = Mar-today history for the YEAR heatmap, the goal also met on
  the film clock's day (2 Oct 2026: the spec plate/telemetry slip read "today" from package:clock, analytics from the
  real clock) and real `finishedAt` (recordTimerSession stamps the wall clock, which the slip prints). The opening
  needs `db.markOnboardingDone()` in the seed or it hands over to onboarding. PRO via `setProSimulated(true)`.
- **"Up close" images** (`images/ZYKL_UpClose_0N_<name>_1080x1350.png`, 8, RGB, a carousel with page numbers):
  the Desain 6 copper 3D phone very close on one moment mid-interaction (boot, crown pulled at 40:00, archive drawer
  out, tonearm landed, unlatch held 1.7 s left, YEAR heatmap, dark vs light, end card with the Play badge).
  `image_source/source/build_upclose.py` writes index.html; `assets/lib/upclose.js` poses a phone by an anchor (app dp
  -> canvas px, screen height h). New stills in `stills_test.dart`: crown / archive dark+light / unlatch / year
  analytics (`FILM_TOP_INSET=28 FILM_PR=4 FILM_DIR=~/.cache/zykl-film/stills_v11 bash film_capture/run_stills.sh
  "<name>"`; run_stills.sh has no exec bit, run it with bash).
- Disk was at 300 MB free after the captures: the full `prev_*` capture frames were deleted after composing (the
  teaser's 827 frames survive as hard links). To recompose a preview, re-run its capture (about 5 min each,
  deterministic). Free space is about 2 GB; old 1.0-era captures in `~/.cache/zykl-film/content` (overview, reading,
  ... ~4 GB) and `~/.cache/zykl-film/frames` (3 GB) could go, but only with the owner's OK.
- Threads pack 5: U1 teaser Sun 6 Dec (before C1, "Lands soon"), U2 carousel Wed 9 Dec evening, U3-U6 previews
  28-31 Dec (or as replies under C15/C18/C17/C16). Facts checked in code: 20 records, 8 free; YEAR view is PRO.

## 2026-12-04 (u) — New content for 1.1: Play Store Desain 6, feature videos, Threads pack 4  (status: made; owner reviews)
- Owner: "Sekarang buatkan konten baru"; picked (AskUserQuestion) the Play Store images redo, 4:5 feature videos and a
  Threads post pack.
- **Play Store Desain 6** (`promo/PlayStore Promo/Desain 6 (3D realistic v1.1)/`): the film's Three.js copper phone
  (`assets/lib/phone2.js`, real extruded body, side rail, buttons, glass, depth of field) carrying 1.1 app stills,
  posed big and tilted so it bleeds off the frame, on a warm dark bokeh ground, amber mono kicker + Inter
  300/700 headline left-aligned (the WLLT-e Play look the owner set as reference); pieces lifted off the screen on
  02 (the DONE slip), 03 (a record sleeve) and 04 (a Do Not Disturb notice); 06 is a five-phone fan of editions.
  Same copy as Desain 5. Six 1080x1920 + the 1024x500 feature graphic (wordmark, "Quiet Time. Physical Intent.",
  phone bleeding off the right), 24-bit RGB PNG. It is a HyperFrames project: `source/build_store.py` writes
  index.html (one scene per second; `fg` writes the feature graphic page), `assets/lib/store.js` poses the phones,
  `npx hyperframes snapshot --at 0.5,...` renders. Stills: `FILM_TOP_INSET=28 FILM_PR=4
  FILM_DIR=~/.cache/zykl-film/stills_v11 film_capture/run_stills.sh <names>`, hard-linked into `assets/stills/`.
- **Feature videos** (`promo/Konten/Konten 4 (ZYKL 1.1)/feature_videos/ZYKL_Feature_<X>_1.1_4x5.mp4`: Dial 20.6 s,
  Dispenser 21.3, Vinyl 18.2, Lockdown 18.1, Analytics 16.5, Editions 32.7; 1080x1350 30 fps, app sounds only, no
  bed): `film_capture/content_clips_test.dart` fixed for 1.1: preset labels '25/5 DAILY' / '50/10 DEEP' / '15/3
  QUICK' (the CLS/MON/SPR finders failed), `_loadRecord` no longer pulls the record drawer shut (1.1 opens it by
  default) and finds the record in front by its sleeve card (the LOAD key now sits at the card's right). Captured
  with `run_content.sh feat_<x>`, composed with `compose_flat.py feat_<x> --out ...` (new CLIPS entries with the
  1.1 headlines and mild zooms; keys low on the screen get none). The old demos in `zykl.app/promo/Video Demo Flat
  ZYKL/` were not overwritten.
- **Threads pack 4** (`promo/Konten/Konten 4 (ZYKL 1.1)/`): 21 posts for @zykl.app, Mon 7 - Sun 27 Dec 2026,
  captions in `source/posts.py` (checked <= 500 chars), `source/make_docx.js` writes
  `zykl-threads-pack-4-ZYKL-1.1.docx` (docx-js); media in `media/` in posting order (films, store images hard-linked,
  feature videos). C1 (the launch post) goes out on the day 1.1 is live.

## 2026-12-04 (t) — Film v7 9:16, dark and light  (status: rendered; owner reviews)
- Owner approved v7 light 16:9 ("Oke lanjut"): 9:16 next.
- The 2026-10-26 portrait cut has the same shots and timing but its own camera (other framing, 2+3 editions, end card
  centred). Measured into `source/measure_9x16/` the same way as 16:9:
  - screens tracked with `swap2.py --track-only` on the portrait frames (`track_all.sh`; S11 ROIs per phone);
    KLT + RANSAC re-tracks (`klt.py`) where ECC failed: S9 (the spinning record), S11 walnut and indigo (the top row,
    half hidden behind the bottom row), S10 (as in 16:9). `plan.py` now prefers `track_<shot>_klt.json` where one
    exists, and gives no weight to frames where the ECC tracker held its last fit (cc < 0.45; S5 392-415 in 9:16; in
    16:9 this only moved S13 by < 0.7 px, so the approved 16:9 renders stand).
  - S1 close-up: as 16:9 (`s1_edges/`), but the punch hole is cut by the frame's right edge until 29, so its visible
    extremes are fitted with the hole's real size (r = 1.427 mm, measured on 16:9); far part by chamfer, forward
    from the close-up to 63 and backward from 119 (a front-facing PnP start) to 74; 64-73 bridged by the fit.
  - Lens: the portrait cut kept the vertical field of view, so every shot's focal px is the 16:9 one x 1920/1080
    (checked: S5 3644 vs 3822, S6/S8 3532 vs 3555); `plan.py` FS = H/1080 scales F and the depth-of-field blur
    (and `film2.js` cocMax).
- `build.py` portrait layout re-measured on the old portrait cut (all lines within 1-5 px): corner lines 71/88 px
  centred, last line's cap top at 1648, sub on one line; two plain lines join into one ("Want out? Hold for 5
  seconds."); centred blocks 89.5 px, creed 102 px, mark 168 px; end card at the top without the descriptor, its
  two lines on one row, badge at 1580 (absolute positions are inside the end card block, top 147).
- Owner on the first 9:16 dark render: the editions' phones were "not symmetric with their screens". Cause: a small
  far screen fits two mirror poses (IPPE), and the portrait cut's camera swings round the editions far enough that
  the true pose crosses from one to the other (every phone shows its right side at 27 s, its left side by 29.3 s);
  the tracker carried the first frame's branch, so by 28-30 s every body was turned the wrong way under its screen.
  `plan.py` `ippe_path()`: both IPPE poses per frame, one Viterbi path (fit + least turning), then the cubic as
  before; checked against the old portrait cut at 27.1/28.2/29.3/29.95 s. Used for 9:16 only: 16:9's carried poses
  were already on the right branch (checked against the old cut at 880; using it there would move indigo 7 px), so
  the approved 16:9 renders stand.
- NOTE: build the variant before rendering it (`build.py <theme> <aspect>` rewrites index.html/titles.html).
- Output: `renders/ZYKL_Film_9x16_v7_dark.mp4`, `renders/ZYKL_Film_9x16_v7_light.mp4` (CRF 14, `-w 1`; both
  re-rendered after the editions fix).

## 2026-12-04 (s) — Film v7 light 16:9  (status: approved)
- Owner approved v7 dark ("sudah mantap") and asked for the light version.
- The 2026-10-26 light cut has the same camera as the dark one (checked side by side), so the v7 plan is reused:
  `plan.py light 16x9` -> `plan_light_16x9.js` (light app clips `assets/screens3/*_light`; the light dial still
  `stills/dial_light.png` = hard link of `crown_light/0004.png`, the same frame the dark `dial.png` is of
  `crown_dark`; every app screen carries `dark=False` so the status bar and home bar draw dark).
- `build.py`: light sweep sampled from the old light cut (`radial-gradient(ellipse 85% 95% at 50% 38%, #F8F3EA,
  #F1EDE6 50%, #E5E1D9)`), the film fades in from / out to its flat cream `#F3EFE9` instead of black.
- Opening feed in the feed app's light theme: `source/feed.html?light` -> `assets/screens/feed2_light.png`; white
  ping cards with a soft shadow, light scrim/nav bar, dark status bar (`film2.js` UI table by `V.dark`).
- `phone2.js` Stage `light: true`: brighter set (environment 1.3, ambient 0.22, a camera-side fill 1.3, softer
  rim) so the copper reads as the old light cut's orange (S3's back was #7F3316 vs #D17D3A before); and a soft
  shadow under the phone (coverage at 1/8 size, Gaussian blur, 14 px down, 20 %, warm grey), as the old light cut
  has. Both are off for dark (dark output unchanged).
- NOTE: `index.html` / `compositions/titles.html` are written per variant: run `python3 -I source/build.py dark
  16x9` before re-rendering the dark film.
- Output: `renders/ZYKL_Film_16x9_v7_light.mp4` (CRF 14, `-w 1`).

## 2026-12-04 (r) — Film v7: opening pose re-measured, no back-and-forth moves, busier pings and doomscroll  (status: dark 16:9 approved)
- Owner on v6: the tasks shot still had a choppy phone move; the opening's first phone position looked odd; make the
  opening's notifications faster and more numerous, and the doomscroll faster, so the distraction reads.
- Opening pose: the v6 close-up (0-45) came from copper-silhouette fits, which cannot tell a rolled phone from a
  steeply tilted one when only one corner is in frame. Re-measured on the old film in
  `source/measure_16x9/s1_edges/` (scripts + json): the top rim line, the left edge line and the punch hole (centre
  and ellipse shape) per frame -> pose by least squares (`edgepose_s1.json`, residual ~1.5 px); from 49, when the
  outline is in frame, chamfer matching of the projected outline to the frame's edges plus the hole
  (`chamfer_s1.json`, ~1.4 px). The old opening holds still to frame 17, then eases into the pull-back with no stop.
  `plan.py` S1 = one weighted Whittaker fit (lambda 30) through both; projected punch hole within 3.4 px of the old
  film over 1-57, max acceleration 1.35 px/frame^2. The old silhouette fits are no longer used for S1. The close-up's
  focus is on the corner (clock, first ping), easing to the screen centre by 70.
- Tasks shot, the real cause: v6's smoothing (Whittaker lambda 1e4) bent each 2-3 s eased move into a small
  back-and-forth (S10 zoomed out 2 px, pushed in, then zoomed back out 3 px and un-rotated 0.7 deg before the cut;
  S9/S6/S5 had the same, smaller); and the S10 screen-wide ECC track had slipped (770 when the old app's layout
  jumped as the stamp landed, 782/784 two 2 deg rotation jumps), so v6 rotated the phone 8.7 deg where the old film
  turns ~2 deg. Fixes in `plan.py`: LAM 1e4 -> 300; robust weights now measure each frame's distance from the smooth
  move in units of the shot's own spread (the old reprojection-based scale was ~23 px in S10 and rejected nothing);
  `destep()` removes one-frame persistent jumps (S6 450, S10 770); S10 re-tracked with KLT + RANSAC homographies
  (`measure_16x9/klt.py` -> `track_s10_klt.json`). Back-and-forth per shot (px of width moving against the move):
  S10 11.1 -> 1.1, S9 5.9 -> 0.7, S6 1.9 -> 0.2, S5 1.6 -> 0.3; max acceleration unchanged (<= 0.55 px/frame^2).
- Motion blur: `mb` is now measured on the points actually in the picture (grid over the screen + body outline
  front/back) and every frame whose smear passes 0.75 px is blurred (one sub-frame per 2.5 px, max 24; v6 switched
  blur off mid-move, e.g. S10 784 -> 785): 532 blurred frames, 2121 sub-frames. (The white line fading on S10's rim at
  782-785 is the glass edge's highlight, not blur.)
- Opening screen (`film2.js`): longer made-up feed (`source/feed.html` + 5 posts, 2 ads -> `assets/screens/feed2.png`,
  1152x13391, captured with headless Chrome); doomscroll = slow drag + 14 flicks that come faster and faster, the feed
  smeared over the half-frame shutter; 18 pings dropping in on top every 0.3 s down to 0.13 s, pushing the stack
  down, folding past four into a "+N more" pill; the status-bar clock races from 23:41 past midnight at the old cut's
  pace (it read 23:47 / 23:56 / 00:08 / 00:20 at 0.4 / 0.8 / 1.2 / 1.6 s, same as the old film); a dark scrim keeps
  the status bar readable.
- Output: `renders/ZYKL_Film_16x9_v7_dark.mp4` (CRF 14; `-w 1` renders in ~10 min, faster than v6's 2 workers
  under RAM pressure). v6 kept for comparison.

## 2026-12-04 (q) — Film v6: steadier phone motion, clean screens  (status: superseded by r)
- Owner on v5: the opening's phone motion was choppy, the tasks shot too, and the screens looked broken/pixelated.
- Causes found: (1) S1 stood still 36-46 and 0-8, then an eased jump that stopped dead at 60 while the measured
  pull-back moved at ~70 px/frame; (2) the per-shot smoothing (Gaussian sigma 3) kept tracker slips (S10 jumped
  15-22 px on single frames around the DONE stamp); (3) the screens were JPEG re-encodes (`assets/screens2`, blocky
  dark gradients); (4) the glass sheen was a 64x128 canvas gradient whose Skia dither, magnified, drew a dashed
  pattern over every dark screen; (5) no motion blur on fast moves.
- `source/plan.py`: every tracked shot is now one minimum-jerk move (Whittaker smoother, 3rd differences,
  lambda 1e4, Cauchy re-weighting so slipped frames stop pulling); S7's lift frames 539-560 and S3's dark frames
  before 212 carry no weight. S1 = drift (fits 5-33, constant speed to 45) + a bridge 45-60 that moves every screen
  point straight in the picture (Hermite, both ends' speeds) and solves the pose from them (matches the old film's
  pull-back around the phone's top-left corner) + the measured pull-back 60-119. Max on-screen acceleration per
  shot: S10 13.8 -> 3.1 px/frame^2, S3 3.5 -> 0.5, S13 0.31 -> 0.10. Each frame also gets `shot` and `mb` (motion
  blur sub-frames: half-frame shutter, one per 3 px of smear, max 24; 237 frames).
- `assets/lib/phone2.js`: screen canvas 1152x2400, anisotropy 16; screen and sheen with polygon offset, camera near
  20 mm; the sheen is a shader gradient (no texture); the frame is rendered into linear targets and `present()`
  filters it down to a 1920x1080 canvas (4-tap tent) with a half-step dither; `accumulate()` sums sub-frames.
  `assets/lib/film2.js` interpolates the sub-frame poses between neighbouring frames of the same shot.
- Screens now come from `assets/screens3/` = hard links (no extra disk) to the lossless PNG captures in
  `screen-swap/clips/` and `screen-swap/ed/new_*/0001.png`. `assets/screens2/` (JPEG) is no longer used.
- Output: `renders/ZYKL_Film_16x9_v6_dark.mp4` (CRF 14, 15.6 MB; capture took 18 min with 2 workers, RAM was tight:
  use `-w 1` if the owner is working at the same time). Frame-diff check: no jerks left except cuts, title text
  and the DONE stamp (771, content).

## 2026-12-04 (p) — 35 s film rebuilt from scratch on the OLD film's own camera  (status: superseded by q)
- Owner on v4 (entry o): a dark glare on the vinyl screen, the tasks screen spilling out of the phone, the editions
  shaky. "Buat dari nol tapi dengan style video yang sama agar tidak ada bug" (new music allowed if needed).
- Approach: no compositing over the old frames any more. The old film's phone was MEASURED frame by frame and the
  film re-rendered in HyperFrames with the 3D phone, so camera, cuts and beats are the old ones and the old score
  (`assets/audio/film_score.wav`, unchanged) fits. Files in `zykl.app/promo/Video Film ZYKL 1.1/` (git-ignored):
  - `source/measure_16x9/`: the measurements and their tools. `track_<shot>.json` = per-frame homographies of the
    screen (old capture px -> film px, `swap2.py --track-only`; S10 now tracks against the old capture's 2-slip
    frames, `--lib 66-93`, its 3-slip frames were what made v4's S10 spill); `fit_s1*.json` = S1 silhouette fits.
  - `source/plan.py` (run with `/home/tuneeca/Clippers/.venv/bin/python -I source/plan.py dark 16x9`): homographies
    -> solvePnP poses (visible part of the screen, one focal length per shot: S3 2600, S5 2150, S6/S8/S10 2000,
    S7 2600, S9/S13 2300, S1/S11 2150 px), smoothed (local quadratic; S11's five small phones = one cubic each, no
    jitter); S3's turn from the copper back = a yaw curve through the silhouette (edge-on 189, 51 deg at 202) into the
    tracked pose at 212; S1's close-up = drift of silhouette fits held outside 8-36, eased pull-back 47-59, measured
    60-119; S7's swipe lift measured (peak 18 dp at 546); screen wake 212-232; focus on the old film's sharpest row.
    Writes `assets/data/plan_dark_16x9.js` (every frame: phone matrices, fov, focus, blur, screen frame).
  - `assets/lib/phone2.js` (phone with a 2.5D glass lip, darker copper, ACES only on the lit materials so the app
    screen keeps its exact colours; a depth of field whose blur spreads past the silhouette: CoC from depth,
    dilated, 64-tap gather on a mip chain) and `assets/lib/film2.js` (reads the plan). `source/build.py` writes the
    page for them (`v1` as 4th arg = the entry n build); titles now use the old film's measured type: lines 65/81 px
    at x 138, sub 30/38 px, centre lines 101 px, creed 114 px, wordmark JetBrains Mono 190 px 0.3em, end card x 302;
    accent #F29610; black fade in 0-0.36 s and out 34.53-35 s as in the old film.
  - Screens: `assets/screens2/<clip>_dark/` (1.1 captures, same frame timing as v4) and `stills/`.
- Output: `renders/ZYKL_Film_16x9_v5_dark.mp4`. Next: 9:16 the same way (measure `ZYKL_Film_9x16_v3.mp4` into
  `source/measure_9x16/`), then light versions if wanted.

## 2026-12-02 (o) — Old 35 s film kept, only its phone screens swapped to the 1.1 UI  (status: superseded by p)
- Owner: the rebuilt film (entry n) had different per-shot animation, so the score no longer fit. Keep the OLD film
  (`zykl.app/promo/Video Film ZYKL/ZYKL_Film_16x9_v3.mp4`, its camera, phone, lines and audio) and replace only the
  recording on the phone's screen. The S5 test ("Wind the crown") was approved ("Sudah oke").
- Method (`zykl.app/promo/Video Film ZYKL 1.1/screen-swap/tools/swap2.py`, OpenCV from `/home/tuneeca/Clippers/.venv`):
  per film frame an ECC homography from the OLD capture (`~/.cache/zykl-film/frames/<clip>_dark`, 2026-10) to the
  film; the film's depth of field measured tile by tile (local NCC vs the sharp old capture) and fitted as a flat
  screen's focus model sigma = sqrt((k * (d.p - t0))^2 + s0^2) (optional ceiling, `--clamp`); glass light as a
  gain/offset field; both smoothed over time; then the NEW capture (status bar + punch hole drawn on) gets the same
  warp, blur and light inside the rounded screen. S7's swipe lifts the content on a still phone (`--body`), S3 wakes
  up from black (`--reverse`), S13 fades out (low-ECC frames borrow light), S11 tracks five small phones from 3x
  enlarged crops (`--roi`) with references of other editions (`--mono-light`: only the sheen carries over).
  S10 (dispenser): the old capture shows other slips than the film, so the local fits fail there; it uses
  `--clamp --far-only` (blur only toward the far top) and `--global-light` (one gain/offset for the whole screen,
  else dark smudges and a blue cast from the film's orange archive bar land on the new slips).
- Timing per shot, read from the film and its audio onsets: crown wind starts 12.0 s (new crown frames 49-132);
  Monastic engages 15.0 s (lock frame 33 at film 450); hold bar from 20.1 s (lock = film - 513); needle lands 24.34 s
  (new vinyl stylusDrop 196 at film 730, the new arm swings ~1 s before); DONE stamp 25.74 s (disp = film - 644);
  S3/S13 a still 25:00 dial (new crown 0020); S11 classic, cream, walnut, brass LIGHT, indigo.
- `film_capture/stills_test.dart`: added the still `dial brass light` (the old film's fourth edition phone is light).
- Old film's source project is not on this PC; its screens came from captures not kept (crown winds 25->50, the
  dispenser shows "Outline chapter 2" / "Reply to Sam"), so references are the closest old frames, not exact.
- Output: `Video Film ZYKL 1.1/renders/ZYKL_Film_16x9_v4_dark.mp4` (audio copied bit for bit). Shot frames, tools
  and the 1.1 clip captures (1152x2400) are kept in `screen-swap/` for the 9:16 cut (`ZYKL_Film_9x16_v3.mp4`);
  see its `README.md`. Rendered 2026-12-03 00:42 (1050 frames, 723 swapped) and sent to the owner for review.
- Next (owner asked to continue tomorrow): the 9:16 dark cut with the same method (shot geometry and S11 ROIs
  must be measured again on the vertical film); light versions on hold.
- Disk is 99 % full (3.7 GB free on /): keep big intermediates out of /home or delete them after use.

## 2026-12-02 (n) — 1.1 product film rebuilt on a real 3D phone  (status: rendered; owner reviews)
- The owner's 35 s film of 2026-10-26 (source project not on this PC) rebuilt for the 3D UI with HyperFrames
  0.10.8 (downloaded with the owner's OK) in `zykl.app/promo/Video Film ZYKL 1.1/` (git-ignored there): same 13 shots,
  copy, beat timing and the old film's own audio track; a Three.js phone (`assets/lib/phone.js`: copper frame 8.4 mm
  deep, buttons, glass, status bar, punch-hole) carrying real app captures; lines in HTML/GSAP. `SPEC.md`,
  `REVIEW.md` there. Renders: `renders/ZYKL_Film_1.1_{16x9,9x16}_{dark,light}.mp4`.
- Captures: `film_capture` clips pomo/crown/lock/disp/vinyl dark+light and five edition dials, with the new
  `FILM_TOP_INSET=28` (the app lays out under a status bar) at FILM_PR=3; `run_clips.sh` now takes FILM_DIR/FILM_PR.
- Owner feedback the same day: the first 1.1.0 store images (thin CSS phone) looked unrealistic; redo them with this
  3D phone in the style of the WLLT-e Play images (`/home/tuneeca/RSQUARE/Android/WLLT/branding/play/en/`). Pending.
- Website: when 1.1.0 is live, swap `public/video/zykl-promo-*.mp4` (+ posters) for 720p web encodes of these renders
  and bump FILM_VERSION; push only with the owner's go.

## 2026-12-02 (m) — Play Store graphics for 1.1.0  (status: made; owner uploads)
- `promo/PlayStore Promo/Desain 5 (3D UI v1.1)/`: six 1080x1920 screenshots (01 dial, 02 tasks, 03 vinyl, 04 lockdown,
  05 analytics, 06 editions) and the 1024x500 feature graphic; 24-bit PNG, no alpha. Same copy as "Desain 4 (Real
  UI)" (headlines/sub-lines kept), new captures of the 3D UI.
- Made by `source/make_store.py`: HTML pages (copper phone frame tilted in CSS 3D, Inter 700 headlines, JetBrains
  Mono sub-lines) rendered one at a time by headless Chrome. Input: `film_capture` stills at FILM_PR=4:
  `dial classic dark|light`, `tasks classic dark`, `store vinyl classic dark` (new pose: playing, drawer out on the
  next sleeve), `lock classic dark`, `store analytics classic dark` (new: a seeded week, dialog open),
  `dial racing|indigo|walnut|brass dark`. Rerun: render those stills, then
  `python3 -I make_store.py <stills dir> <out dir>`.

## 2026-12-02 (l) — v1.1.0 (versionCode 13) AAB built  (status: built; waiting for the owner's upload; tag `v1.1.0`)
- Owner chose 1.1.0 (not 1.0.12) for the 3D redesign + new features. `pubspec.yaml` 1.1.0+13.
- Built 16:09: `build_outputs/zykl-playstore-release.aab` (63.6 MB), `com.zykl.app`, 1.1.0 / vc 13 (merged release
  manifest), jarsigner verified, upload key `27:5B:8E:D7…`, obfuscated; Dart symbols
  `build_outputs/symbols/1.1.0+13-aab/`. 1.0.11 AAB archived in `build_outputs/previous/2026-11-30-v1.0.11/`.
- Contents: everything since 1.0.11 (11-30 3D hardware UI, sounds, in-app updates; 12-01/02 analytics + editions 3D,
  tester fixes #4 #11 #13 #14 #15, print sheet, record sleeves, tonearm cue, realistic dial/crown, opening = desk dial,
  edition polish). Schema v15..v19 migrate on first launch.
- Suggested to the owner: turn on Play Console "Managed publishing" so the release and the new store graphics go live
  together. Website changelog v1.1.0 drafted in the website repo (not pushed; push = production deploy, needs the
  owner's go).
- Next: Play Store screenshots + feature graphic, trailer, website visuals, Threads posts (see (i)).

## 2026-12-02 (k) — Editions polished for the 3D hardware  (status: committed; full suite 613 green, -j 1)
- Contact sheet of all 12 editions × DIAL/TASKS/VINYL (`film_capture/stills_test.dart` "grid <edition> <module>";
  sheets built with a PIL script in the session scratchpad). Three things to polish, all done:
  1. **Brass & Copper hardware metal.** `HardwareEditionMetal.hardwareMetal(dark)` (hardware_edition.dart) gives
     polished brass / copper for those two editions, the plate for the rest; `ChassisThemeState.hardwareMetal`.
     Used for the dial bezel and crown (desk and opening) and the vinyl tonearm.
  2. **Figured surfaces on the 3D parts.** `HardwareEditionMetal.hasFiguredSurface` (walnut, forged carbon,
     galvanized steel). `HardwareCapStyle` carries `texture`/`textureDark` (set by `fromChassis`) and
     `figured(child, radius)` paints the edition's `MaterialTexturePainter` under the content (walnut and spangle
     drawn twice: tuned for the big panel, too faint on a cap). Applied to every `HardwareKey` (so drawer fronts too),
     `HardwareEscutcheon` (`figure:`) and `PaperSlot`.
  3. **Tonearm contrast.** Very dark metals (luminance < 0.06) are drawn as satin steel tinted by them in dark mode.
- Test updated: `chrono_dial_widget_test` brass edition expects the brass hardware metal.
- dev-pro APK built 2026-12-02 15:56 from `098de99` (com.zykl.app.devpro 1.0.11 vc 12, 64.8 MB): all of 12-02
  including the edition polish.

## 2026-12-02 (j) — Dial and crown made realistic; the opening draws the desk's own dial  (status: committed; 206 timer/opening/app/tool tests green)
- Owner: the opening's crown (drum) and the desk crown differed; the desk dial itself was the least realistic
  hardware left, so matching only the crown would not fit. Agreed: raise the dial and the crown together, and make
  the opening use the desk's dial code so the two can never drift apart again.
- `ChronoDialPainter` (all 12 editions): stronger lathe lobes on the bezel; a knurled outer edge of raised ridges (lit
  towards the top left, shaded away); a rounded rim highlight; a polished inner chamfer down to the glass; a rehaut
  (sloping ring, 10 px) carrying the minute marks; applied batons at the five-minute marks (shadow, bar, light
  facet); numerals moved in to `dialRadius - 28`. New params for the opening: `tickReveal`, `bezelSweep`,
  `showAperture`, `accentMinute`; `ChronoDialPainter.lightFaceFor(type)` replaces the switch in the dial widget.
- `ChronoDialHandPainter`: `isDark`; the crystal glare shows on light faces too, plus a refraction line at the glass
  edge.
- Crown: `CrownDrumPainter` (in `crown_push_button.dart`) draws the cap as a knurled metal drum in the edition's plate
  metal; keys, sizes and the press/pull animations are unchanged.
- Opening: `_OpeningDialPainter` is gone. `_OpeningDial` stacks the desk's `ChronoDialPainter` (with the opening's
  reveal/sweep/accent 25), the `MechanicalCounterDisplay` at 25:00, `ChronoDialHandPainter` (turns × 3600 s) and an
  `IgnorePointer`ed `CrownPushButton`, in the edition's colours.
- Stills: `opening classic dark|light`, `opening mid classic dark`.
- dev-pro APK built 2026-12-02 14:25 from `9ebd940` (com.zykl.app.devpro 1.0.11 vc 12, 64.7 MB): everything of 12-02
  including this dial/crown/opening change.

## 2026-12-02 (i) — Next: 1.0.12 visuals, after the owner's phone test  (status: waiting on owner)
- The owner tests the 13:48 dev-pro APK on the phone first. Then, for 1.0.12: re-render the promo trailer, the Play
  Store screenshots + feature graphic, the website's app visuals and the Threads posts from the new 3D UI
  (`film_capture` stills/clips; demo videos in the flat style, app sounds only). Nothing started yet.

## 2026-12-02 (h) — Opening dial built like the desk dial  (status: committed; opening tests green)
- Owner asked whether the opening's dial needed the 3D treatment too. It hands over to the desk dial, and differed at
  that moment: a thin line for a hand, a flat hub, no crystal, no case wall, a flat crown.
- `_OpeningDialPainter` (`takt_opening_screen.dart`) now has the desk dial's parts: the case's side wall, a knurled
  crown drum on a stem (ridges lit left / shaded right) with its shadow, the face's dish shadow, the folded tapered
  hand with counterweight and cast shadow (same geometry as `ChronoDialHandPainter`), the domed pivot cap, and the
  domed-crystal glare. The animation (bezel light sweep, ticks drawing in, wind-up to 25) is unchanged.
- Stills: `film_capture/stills_test.dart` `opening classic dark|light` (4.0 s in, before the hand-off).
- The Play Store opening clip (`film_capture/clips_test.dart` "clip opening") needs a re-render with 1.0.12.
- dev-pro APK built 2026-12-02 13:48 from `68afd15` (com.zykl.app.devpro 1.0.11 vc 12, 64.7 MB): everything of
  12-02 (profile persistence, auto-start modes, chime tails, vinyl crossfade, purge keeps analytics, 3D modules,
  print sheet, record sleeves, tonearm cue, opening dial).

## 2026-12-02 (g) — Record gallery: neighbours peek in with their sleeves only  (status: committed)
- Owner: the LOAD TO PLATTER / ON PLATTER key (and title) of the record beside showed at the drawer's left edge
  ("ER"), as the PageView (viewportFraction 0.86) lets neighbours peek in.
- Each page now listens to its PageController: the title/subtitle/key column fades with the distance from the front
  (`1 - |page - index| * 1.8`, `_CompactRecordSleeveCard.infoOpacity`) and ignores taps below 0.5. Neighbours show
  only their sleeves, like records in a crate. Test in `vinyl_disc_drawer_widget_test` (opacity 0 beside, 1 in front).

## 2026-12-02 (f) — Record gallery: the title no longer jumps when a record is loaded  (status: committed)
- Owner: loading a record moved its title/subtitle/key left. The empty sleeve's box was narrowed (140 → 104 px) while
  its record was on the platter. The box is now always 140 px; the empty space is where the record was.
- `vinyl_disc_drawer_widget_test`: the title's position is the same before and after LOAD TO PLATTER.

## 2026-12-02 (e) — Vinyl: level wheel overflowed on a narrow desk  (status: committed; vinyl tests green)
- Owner (window ~370 px wide): the thumbwheel was gone, replaced by a "RIGHT OVERFLOWED BY 14 PIXELS" stripe. The deck
  row was fixed-width (280 deck + 4 + 29 plate = 313) and the chassis had ~299 px there.
- The deck is now `Flexible` (280 at most; its painter draws to whatever size it gets), so the plate and wheel always
  keep their room. Test: `on a narrow desk the deck gives way and the level wheel stays in view` (310 px).

## 2026-12-02 (d) — Record label in the track's colour; quicker tonearm  (status: committed; vinyl tests green)
- Owner: every record on the platter had the same green label (the edition's accent) whatever was chosen in the
  drawer; and the needle was too slow, the sound should come when it touches the record.
- `VinylPlayerWidget` paints the disc label with `state.currentTrack.labelColor` (same colour as its sleeve).
- `VinylController.armTravel` 1400 → 900 ms (lift 0.18, swing 0.64, lower 0.18). The stylus click and the record
  still start at the end of it, the moment the needle touches down.
- Test `vinyl_player_widget_test`: the label follows the loaded record (not the edition) and changes on selectTrack.

## 2026-12-02 (c) — 3D hardware: vinyl deck, tasks dispenser, dial touch-ups  (status: committed; tests 612 green, run with -j 1)
- Owner: the record level thumbwheel (3D) did not sit well with the flat turntable. Asked to bring the three
  instruments to the same 3D look.
- **Vinyl** (`vinyl_deck_painter.dart`, rewritten; `isDark` param added):
  - well milled into the plinth (shaded top lip, lit bottom lip);
  - thick turned-metal platter (shadow, side wall, four-lobe lathe sheen; anthracite dark / aluminium light);
  - record: groove gloss and the spindle now sit in the arm layer, so the bow-tie light stays put while the record turns;
  - tonearm from parts: chamfered base plate with two screws, gimbal ring and domed cap, polished tube, knurled
    counterweight with amber calibration ring, headshell with amber cartridge and finger lift, rest post with a rubber
    U-clip; every part casts a shadow down-right, softer while the arm rides up.
  - record level wheel sits in a raised `HardwareEscutcheon` (two screws), 29 px wide (the row has 313.6 px).
  - VOL lamp is a `HardwareLed`; RECORD DRAWER is a `HardwareDrawerFront` (lamp lit when out; drawer border no longer
    turns amber); 01 · NATURE / 02 · HARMONICS are radio `HardwareKey`s with lamps.
- **Tasks**: printer mouth = raised bezel with two screws and a dark slot with a lit cutter edge; + is a
  `HardwareRoundButton` (tooltip "Add task", key `dispenser_add_button`); capacity pips are `HardwareLed`s; slips cast a
  shadow that follows the torn teeth and carry the roll's curl; ARCHIVE drawer = `HardwareDrawerFront`.
- **Dial**: odometer window got a chamfer; FOCUS / status / CYCLE readouts are recessed windows; phase lamp is a
  `HardwareLed`.
- New shared parts in `lib/app/theme/widgets/hardware_parts.dart`: `HardwareLed`, `HardwareScrew`,
  `HardwareDrawerFront`, `HardwareEscutcheon`.
- Stills: `film_capture/stills_test.dart` has `vinyl rest classic dark|light` (arm parked, record drawer out, next
  record shown), `vinyl swing classic dark|light` (arm mid-cue) and `task sheet classic dark|light`.
- Owner review (same day): "very good". Follow-ups done in the same change:
  - **Tonearm motion**: it was drawn to a point lerped between rest and record, so it grew from ~55 to ~95 px. Now a
    rigid arm of fixed length turning on its pivot (rest post moved to that radius, a little left of straight down),
    moved like a cue lever: lift 0-0.18, swing 0.18-0.82 (easeInOutCubic), lower 0.82-1; shadows follow the height.
    `VinylController.armTravel` (now 900 ms, see (d)) drives the player's controller (linear; the painter eases each stage).
  - **Needle sound in sync**: `VinylController(audio, media, needleLanding)`; the provider passes `armTravel`, so the
    stylus click and the record start when the arm lands (immediately when the app is not visible, e.g. the media
    notification's play). Lifting before it landed cancels it (no stylus-stop click). Tests construct it without a
    delay.
  - **Print sheet** (`task_input_sheet.dart`, now a ConsumerStatefulWidget): the edition's chassis panel with corner
    screws, a milled grip, LED + engraved title, ESC as a `HardwareRoundButton` (`task_sheet_close`), the shared
    `PaperSlot` (extracted from `DispenserSlotHeader`) with the slip coming out of it, FEED PAPER as a long
    `HardwareKey` (`task_feed_paper`) whose lamp lights once there is text.
  - **Record gallery**: each card is a printed sleeve (record colour, one of three patterns by index, catalogue no.)
    with the record pulled half out; the record on the platter leaves its sleeve empty. LOAD TO PLATTER / ON PLATTER
    (latched, lamp lit) / STUDIO PRO 🔒 are `HardwareKey`s (keys `load_track_button_N`, `locked_track_button_N`).

## 2026-12-02 (b) — Tester #13: purging the slip archive keeps the slips in analytics  (status: committed; tests 612 green)
- Tester: "The Purge slip should only clear list but should show in analytics". PURGE THIS BATCH and the row ✕ in
  the archive drawer deleted the task rows, so TOP SLIPS in Focus Analytics pooled their time as "DELETED SLIPS".
- Schema **v19**: `tasks.is_purged` (bool, default false). `AppDatabase.purgeArchivedTasks([ids])` (also behind
  `clearArchivedTasks()`): an archived slip that any timer session points at is only marked purged (hidden); one
  that never took focus is deleted outright. The drawer (`loadArchivedTasks`, `watchArchivedTasks`) leaves purged
  slips out; analytics reads all task titles, so the names stay. `ReceiptRunnerController.deleteArchivedTask` /
  `purgeTasks` use it.
- PURGE SESSION LOGS (`clearTimerSessions`) now also deletes the purged slips (nothing points at them any more).
- Backup JSON writes `isPurged: true` for those slips; restore keeps it (only for archived slips).
- Migration safety: the v14 step's "has rows" checks are raw `SELECT 1 ... LIMIT 1` now. A typed `select(...)` maps
  every column of today's schema, so on an upgrade from before v14 it would fail on columns added later (v15+).
- Tests: `database_test` (v19 purge), `focus_analytics_controller_test` (name kept), `history_backup_test`
  (round trip). Full suite 612 green, analyze clean.

## 2026-12-02 — Tester list: #15 profile survives restart, #11 auto-start breaks only, #14 chime tails, #4 seamless vinyl loop  (status: committed; tests 609 green; Kotlin compiles; needs a device check for #4/#14)
- Source: the WhatsApp tester's 15-item list (owner picked #15, #4, #14, #11 first; others await details/decisions:
  #1 quick tile, #2/#3 reliability, #5 "lever only lock", #6 second hand, #7/#8 ticking sound, #13 purge vs analytics;
  #9/#10/#12 already done). The tester wants credit (changelog + in-app "with thanks to"); owner to ask his name.
- Schema v18 (desk_preferences): activeProfile (text, null = never chosen), customFocusMinutes / customShortBreakMinutes /
  customLongBreakMinutes / customLongBreakInterval, autoStartMode (0 off, 1 breaks only, 2 all; migration sets 2
  where auto_start_next_phase was on; the old bool is still written as mode == 2 for a downgrade).
- #15: no profile was ever saved (every restart came back on 25/5, CUSTOM lost its minutes). ChronoDialController
  persists (type + custom profile) through a state listener, only after `restoreProfile()` ran (called by
  chronoDialProvider) so a fresh start never overwrites the saved rhythm; restore applies durations only to an
  untouched dial, otherwise just the profile. Tests: `test/features/timer/profile_persistence_test.dart`.
- #11: DeskPreferencesState.autoStartMode (+ top-level autoStartOff/Breaks/All, setAutoStartMode) replaces
  autoStartNextPhase. ChronoDialController._autoStartsAfter(phase): ALL always, BREAKS only after a focus; native gets
  the per-phase flag at each start (native never chains on its own, it hands off to Dart). Settings: three LED keys
  OFF / BREAKS ONLY / ALL (`auto_start_off|breaks|all`) with a caption per mode.
- #14: tibetan bowl, tubular chime and zen gong stopped while still ringing (-25..-29 dB). Last second of ring
  crossfaded onto itself (0.5 s overlap, levelled by the measured decay) + 1.6 s linear fade: +0.5 s each (gong 4.7 s,
  still inside COMPLETION_HOLD_MS 6.5 s); comments updated; CREDITS notes it. Bells untouched (already decay).
- #4: soundscapes used MediaPlayer.isLooping (a hard jump at the loop point). New `CrossfadeLooper.kt`: two
  MediaPlayers take turns on the file, the next prepared 2 s ahead and crossed in over the last 3 s (≤ a third of the
  file) with an equal-power fade; volume follows master × record level. MainActivity uses it for start/stop/volume.

## 2026-12-01 (f) — FOLEY CLICKS switch clicks when turned off too  (status: committed; tests 604 green)
- Owner: the FOLEY CLICKS toggle only clicked when switched on. Its click plays when the knob lands (~150 ms after the
  tap), by which time foley was already off. `AudioService.setFoleyEnabled(false)` now notes the moment; the next
  `toggleThrow` within 500 ms still plays (once), so the switch sounds the same both ways; everything after stays
  silent. Tests in `test/core/audio_service_test.dart` (mock channel).
- dev-pro APK built 2026-12-01 from `78fdbc9` (com.zykl.app.devpro 1.0.11 vc 12).

## 2026-12-01 (e) — One toggle sound; 3D Focus Analytics and Hardware Editions gallery  (status: committed; tests 602 green)
- Owner: "why don't the toggles all sound the same?" They picked one of two flip takes at random. Now a single take:
  `foley_toggle_throw.wav` (the 0.567 s flip; the other clipped in the source), FOLEY_ASSETS (not a variant).
- New `lib/app/theme/widgets/hardware_well.dart`: `HardwareWell` (a recess: darker floor, shadow under the top lip,
  lit bottom lip) and `LedSegment` (lit = amber gradient + glow, unlit = dark glass). `HardwareCapStyle.fromPlate`
  (fromChassis delegates to it).
- Focus Analytics dialog: close and < > are HardwareRoundButtons; DAY/WEEK/MONTH/YEAR are LED-only radio keys in a
  bed (`focus_period_<name>`); the date range sits in a well (tap = today); summary, goal/streak, metric cards and top
  slips are wells; goal segments are LedSegments. Bar chart: the chart is a well, each day a milled slot, the value a
  rounded lit column (horizontal gradient), today's marker a lamp.
- Hardware Editions gallery: ◀ ▶ are round buttons (same keys), the carousel sits in a well, page dots are lamps
  (`edition_dot_i`). Each card is a sample plate of the edition's material (chamfer painter, slab edge, domed screws
  with slots, engraved tier tag, enamel colour buttons); the action is a HardwareKey cut from that plate (EQUIP /
  EQUIPPED latched with a lamp, no amber border any more / LOCKED // PREVIEW with a lock). Card tap = GestureDetector
  (no ripple). Preview `build_outputs/preview_3d_analytics_editions.png`.
- dev-pro APK built 2026-12-01 08:46 from `2289459` (com.zykl.app.devpro 1.0.11 vc 12, 64.5 MB, one toggle sound).

## 2026-12-01 (d) — In-app updates from Google Play (notice plate + Settings row)  (status: committed; tests 602 green; Kotlin compiles)
- Owner: show an in-app UI that detects new versions from Google Play automatically. Uses Play's In-App Updates API
  natively (no Flutter plugin): `android/.../AppUpdateBridge.kt` (dependency `com.google.android.play:app-update:2.1.0`,
  channel `com.zykl.app/update`: check / start(immediate) / complete; pushes onInstallState, onResumeInfo,
  onFlowResult; MainActivity forwards onResume / onActivityResult(3201) / onDestroy). Play on the phone does the
  network part; ZYKL still has no server.
- Dart: `lib/core/update/app_update_service.dart` (degrades to "unsupported" when the channel is missing: tests, the
  sideloaded devpro APK, no Play services) and `app_update_controller.dart` (`appUpdateProvider`, phases unknown /
  upToDate / available / downloading / downloaded / installing / failed / unsupported). Checked once when the desk
  opens (post-frame) and on every resume (native onResumeInfo). Flexible by default; priority >= 4 + immediateAllowed
  opens Play's full-screen update, never while the timer runs or the desk is locked, never from a manual check.
- UI: `UpdateNoticePlate` in the desk dock (portrait above the spec plate, landscape above it, 420 wide): pilot lamp,
  "SOFTWARE UPDATE" + state, light pipe while downloading, keys LATER + UPDATE / RESTART / RETRY; hidden while
  running/locked; LATER hides it until something new (download finished) or the next start. Settings (legal card,
  above OPEN SOURCE LICENSES): "SOFTWARE UPDATE · vX (BUILD n)" + status + CHECK / UPDATE / RESTART key.
  Preview `build_outputs/preview_update_notice.png`.
- Testing for real needs a Play-installed build: internal app sharing or the internal testing track with a higher
  versionCode. Only installs that already contain this code (1.0.12+) can detect the next one. Update priority is set
  per release through the Play Developer API (inAppUpdatePriority), not in the Console UI; default 0 = flexible plate.
- Tests: `test/core/update/` (controller with a scripted fake Play), `test/features/desk/update_notice_plate_test.dart`
  (states, lockdown hides it, LATER, fits 360 px).
- dev-pro APK built 2026-12-01 08:10 from `f1d3711` (com.zykl.app.devpro 1.0.11 vc 12, 64.5 MB; contains the 9 new
  hardware/wheel sound files). The update plate stays silent on it (not installed from Play).

## 2026-12-01 (c) — Real recordings for keys, round buttons and toggles  (status: committed; Kotlin compiles; tests green)
- Owner picked three Pixabay sounds. Cut sample-accurately from the decoded audio (as for the wheel), high-pass 120 Hz,
  fade out, peak-levelled; means all around -26..-28 dB:
  - keys `foley_key_press_[abc].wav` (110 ms, -4 dBFS): press clicks of "dolphin torch locking push button";
  - round buttons `foley_button_press.wav` (90 ms, -6 dBFS): the press of Dragon Studio "Button press";
  - toggles `foley_toggle_throw_[ab].wav` (60 ms, -5 dBFS): both flips of "Simple Switch Flip".
- MainActivity: keyPress and toggleThrow moved to FOLEY_VARIANTS (random take), buttonPress single. Placeholders
  `foley_key_press.wav` / `foley_toggle_throw.wav` deleted. Sources in assets/audio/CREDITS.md. compose.py updated.

## 2026-12-01 (b) — Hardware widgets play their own clicks; toggle gets a sound  (status: committed; tests 593 green; real sounds in (c))
- Owner: add a sound to the toggle and make the other button sounds more realistic. New
  `lib/core/audio/hardware_sound.dart` (`HardwareSound.player`, registered by `audioServiceProvider`, null in tests;
  FilmScene routes it into the film log). New SoundEffects: `keyPress` (HardwareKey tap), `buttonPress`
  (HardwareRoundButton tap), `toggleThrow` (HardwareToggle, when the knob lands). Played with the haptic; a key with
  `haptic: false` stays silent (its caller gives both).
- Duplicates removed: `_selectInstrument` now plays keyPress instead of dialClick (keys + swipes); the analytics key's
  own dialClick dropped; `setProfile(p, feedback: false)` from cassette / settings preset keys;
  `engageLock(feedback: false)` from the Monastic key tap (resume-after-DND and the preflight dialog keep switchClick).
- Native FOLEY_ASSETS map keyPress/buttonPress/toggleThrow to `foley_key_press.wav` / `foley_button_press.wav` /
  `foley_toggle_throw.wav` — currently copies of switch/dial clicks (see CREDITS). Owner is picking Pixabay sounds;
  swap the files (same names) when they arrive. compose.py FOLEY maps them for videos.

## 2026-12-01 — Latched keys keep their angle; 3D emergency unlatch bar  (status: committed; tests 591 green)
- Owner: a pressed key looked like it "faced forward" instead of up. Cause: the cap was translated down inside a
  fixed skirt box, so a dark band opened above it and the front face vanished. `HardwareKey` now moves the whole key
  (AnimatedPadding top = sink) and shortens the front-face band under it (bottom padding = travel - sink); footprint
  constant, top-lit face unchanged (only 3-6% darker), the key's shadow shrinks as it goes down. Latched 2.4 / held 2.6
  of 3 px.
- `EmergencyUnlatchWidget` ("HOLD 5s TO UNLATCH") is now a release bar in a milled bed (height 50): cap from the
  edition plate, knurled grip pads at both ends (`_KnurlPainter`), printed label + ochre power icon, and a light pipe
  that fills with amber from the left while held (the only thing that lights); the bar is pressed down while held.
  Behaviour (Listener, 5 s hold, ticks, completeUnlock) unchanged. Preview `build_outputs/preview_unlatch_and_keys.png`.

## 2026-11-30 (o) — Thumbwheel click: a camera shutter-speed dial (replaces crownWind on the wheels)  (status: committed; tests 591 green; dev-pro APK built from this commit)
- Owner: crownWind didn't suit the wheel; picked Pixabay "Fujifilm X-H2S shutter speed dial single" by grezze.
  Three clean clicks (1.174 / 2.180 / 4.856 s; the 3.895 s one has a long tail) cut sample-accurately from the
  decoded audio (seeking inside the MP3 missed the 4 ms transients), 55 ms, high-pass 150 Hz, fade out, peak -6 dBFS
  -> `assets/audio/foley_wheel_detent_[abc].wav` (16-bit mono 44.1 kHz). Source in `assets/audio/CREDITS.md`.
- New `SoundEffect.wheelDetent`; MainActivity FOLEY_VARIANTS plays one of the three at random. Settings master wheel
  and vinyl record-level wheel use it (crownWind stays on the crown). compose.py FOLEY maps it too.
- A fast move that jumps two detents in one update clicks once (no stacked clicks).
- dev-pro APK `build_outputs/zykl-developer-pro-universal.apk` built 21:59 from `b225de6` (com.zykl.app.devpro 1.0.11 vc 12,
  64.3 MB, contains the 3 wheel takes). Too big for SendUserFile (30 MB): owner copies it from the PC. PC shut down
  after this at the owner's request; continue tomorrow (next: owner tests the APK; toggle/key sounds still to pick).

## 2026-11-30 (n) — Thumbwheel detents play the crown ratchet  (status: committed; tests 591 green)
- Owner: "untuk suara thumbwheelnya gunakan saja crownwind". `ThumbWheel.onDetent` fires with the haptic on every
  detent (drag, tap, never past an end stop); the settings master wheel and the vinyl record-level wheel play
  `SoundEffect.crownWind` on it (native: one of the three CC0 ratchet takes, follows FOLEY CLICKS and master volume).
  Test in `test/app/thumb_wheel_test.dart`.
- compose.py FOLEY gained `crownWind` (foley_crown_wind_a.wav, 0.8), so demo videos carry the clicks too.
- Pixabay candidates for toggle / latching-key sounds were sent to the owner (not downloaded; owner picks and
  downloads; record sources in assets/audio/CREDITS.md).

## 2026-11-30 (m) — Every selector key is LED-only (radio style)  (status: committed; tests 590 green)
- Owner: "UI tombol lainnya juga buat efek lampunya hanya di LED saja agar terlihat realistik". `HardwareKey.litFace`
  removed: a selected key always latches 2.4 px down, cap a touch darker, plain edge, no amber tint/border/glow; only
  its lamp (or the Monastic pilot lamp) lights. Labels are "printed": cassette keys chassisText 0.95/0.70, Settings
  minute-tick selected warm bone / ink, Settings presets primary text, Monastic ENGAGED chassisTextColor.
  Tests updated (monastic, chrono_dial_widget). Preview `build_outputs/preview_led_only_keys.png`.

## 2026-11-30 (l) — Thumbwheel rolls into its detents + printed scale; DIAL/TASKS/VINYL as radio buttons  (status: committed; tests 590 green; no APK)
- Owner: the wheel "doesn't look good when moving". Cause: on release / tap / outside change the drum jumped a whole
  detent (22 px = ~5 ridges) in one frame, which read as a flicker. `ThumbWheel` now draws from an unbounded
  `_rest` controller: it rolls into the detent (240 ms easeOutCubic) after a drag, a tap or a value change; a new drag
  picks the drum up where it is, even mid-roll.
- New `printedScale` (settings master wheel only): ticks every step, numbers every 25 (0..100) printed on the drum,
  projected like the ridges (squeezed with cos, fading towards the ends), knurl contrast x0.55 under it, and a fixed
  amber index wedge on the slot's top lip. Value still also shown as "80%" beside the label. Vinyl wheel unchanged
  (too narrow; its VOL readout sits above it). Preview `build_outputs/preview_wheel_scale_motion.png`
  (rest, drag, release, roll; dark + light).
- `HardwareKey.litFace` (default true). false = radio key: when selected only the lamp lights; the cap stays plain,
  sits deeper (travel - 0.6) and a touch darker; no amber border/glow. `InstrumentSelectorKeys` uses it and keeps
  the label in the chassis text colour (0.95 selected / 0.7 not). Preview `build_outputs/preview_radio_tabs.png`.
  (Superseded by (m): every selector key is LED-only now.)

## 2026-11-30 (k) — Flat demo video of the 3D hardware, re-captured with the vinyl VOL readout  (status: committed)
- `content feat_hardware` re-captured (1389 frames, 46.3 s) with a new chapter 02 "Record level": on the VINYL
  key, the record-level wheel is pushed down to 75% then up to 85% while the always-on VOL readout follows (chapters
  renumbered 01-11).
- `compose_flat.py`: zoom_track now eases every change of target from wherever the camera is (back-to-back shots
  glide into each other); a new kicker replaces the old one in turn (out 0.11 s, then in), never overlapping.
- Output `zykl.app/promo/Video Demo Flat ZYKL/ZYKL_Demo_Hardware_4x5.mp4` (git-ignored there): 1080x1350, 30 fps,
  51.3 s, 4.7 MB, the app's own sounds (the reference flat videos are silent; `--silent` makes that variant).
  The old-style `Konten baru/feature_videos/ZYKL_Feature_Hardware_4x5.mp4` was deleted.
- Re-render: `bash film_capture/run_content.sh feat_hardware` (~3 min) then
  `python3 promo/Konten/demo/compose_flat.py feat_hardware` (~8 min, memory-capped via systemd-run).

## 2026-11-30 (j) — Vinyl deck: record level always shown top right (user request); flat demo compositor (render paused)  (status: committed; tests 590 green)
- WhatsApp user (Studio PRO buyer): the "VOL n%" that replaced the status line while turning the wheel sat under the
  thumb. Now the top-right "33 RPM" label is "● VOL nnn%" (key `vinyl_volume_readout`), always shown, right above
  the wheel; padded to 3 digits so the lamp never shifts; bold + lit while the wheel turns and 1.2 s after. The lamp
  still means "spinning". The status line always reads "33 RPM // ON|STANDBY" (no more swap). Preview
  `build_outputs/preview_vinyl_vol_readout.png`.
- Owner wants demo videos in the newest "Video Demo Flat ZYKL" look (made by another agent, source not on this
  machine; reference `zykl.app/promo/Video Demo Flat ZYKL/ZYKL_Demo_Full_4x5.mp4`: cream paper bg, amber mono kicker
  "ZYKL · SECTION", Inter Bold headline written in word by word with blur, copper-rim phone that pushes in from the
  top, soft touch dot, end card Z Y K L / Quiet Time. Physical Intent. / Play badge / zykl.app; 30 fps, SILENT
  track). New `promo/Konten/demo/compose_flat.py` reproduces it from the same captures (imports compose.py for
  load_meta/mix_audio; `--silent` for a silent track; default output into that zykl.app folder, which is
  git-ignored there). Inter-700.woff2 (OFL) copied to `promo/Konten/demo/fonts/`. Stills verified against the
  reference; the full `feat_hardware` render was STOPPED by the owner to do this UI change first. The capture
  predates the vinyl change (vinyl only shows briefly). The old-style `Konten baru/feature_videos/
  ZYKL_Feature_Hardware_4x5.mp4` is superseded.

## 2026-11-30 (i) — Feature video: the 3D hardware controls  (status: committed scripts; video in untracked `promo/Konten/Konten baru/feature_videos/`)
- New capture `content feat_hardware` in `film_capture/content_clips_test.dart` (3 slips seeded; selector keys,
  cassette keys, settings: haptics toggle dragged off + tapped on, thumbwheel rolled down/up, minute tick 5 → every,
  chimes desk bell → twin-hammer, light Bauhaus via the finish key, dark Walnut, crown start, Monastic key latched).
  Captured with `bash film_capture/run_content.sh feat_hardware` (1284 frames, 42.8 s).
- `FilmAudioService.previewAlarmChime` logs `chime:<id>`; compose.py maps it to `assets/audio/alarm_*.wav` (gain
  0.7), so chime previews are heard on their frame. New regions CONSOLE / ACOUSTICS / CHIMES and the
  `feat_hardware` clip config (kicker "[ NEW // HARDWARE CONTROLS ]", "Press it. / It presses back.").
- Output `promo/Konten/Konten baru/feature_videos/ZYKL_Feature_Hardware_4x5.mp4` (1080x1350, 60 fps, 46.8 s, 5.9 MB,
  app sounds only, no music). Rendered before the slimmer master wheel? No: capture ran after `586968a`, so the
  30 px wheel is in it. The vinyl VOL readout change (pending owner OK) is not.

## 2026-11-30 (h) — dev-pro APK of the 3D UI; master wheel slimmed  (status: committed; APK built 17:51 from `d6f927b` WITHOUT the slimmer wheel)
- `build_outputs/zykl-developer-pro-universal.apk` 17:51, com.zykl.app.devpro 1.0.11 (vc 12), from `d6f927b`
  (3D toggle/keys/desk). Too big (61 MB) for SendUserFile to phone (30 MB limit): desktop app only.
- The WhatsApp user (who bought Studio PRO on 2026-11-30) said the master wheel is too thick: Settings
  `ThumbWheel` now `height: 30` (was the 44 default), as tall as the toggles. Preview
  `build_outputs/preview_master_wheel_slim.png`. Not in the 17:51 APK.

## 2026-11-30 (g) — Desk hardware goes 3D: controls + chassis + dial  (status: committed; tests 590 green; analyze 0; no APK/AAB; 1.0.12+13 — store screenshots need a re-render at release)
- Owner approved "kontrol di desk + bodi hardware". Layout, sizes (bar +4 px on the cassette row, +~6 px on the
  selector) and behaviour unchanged; only materials.
- `HardwareCapStyle` (hardware_key.dart): `neutral(isDark)` for Settings, `fromChassis(ChassisThemeState)` for the
  desk — cap cut from the edition's plate gradient, skirt from the canvas, edge = borderColor — so keys belong to
  all 12 editions. `HardwareKey` gained `style`, `onLongPress` (+ mechanicalPress haptic), `haptic` (false when the
  callback clicks itself); a latched key stays at full opacity even when locked. `HardwareRoundButton` gained
  `style`/`iconColor`; its engraving is one Icon with a Shadow (finders see one icon).
- Desk controls:
  - New `features/desk/presentation/widgets/instrument_selector_keys.dart` (`InstrumentSelectorKeys`): lamp keys in a
    milled bed. Used for DIAL/TASKS/VINYL (portrait, keys `instrument_key_dial|tasks|vinyl`) and DISPENSER/VINYL
    (landscape console).
  - `SettingsRivetButton` → `HardwareRoundButton` (32, edition cap, tune icon, Tooltip kept).
  - `ChassisThemeSwitch` → push key with a `HardwarePilotLamp` (lit in DARK).
  - `MonasticSwitchWidget` → latching key + pilot lamp in the edition filament; outer Semantics (excludeSemantics,
    onTap) keeps the old labels/toggled. `monastic_switch_test` now checks HardwareKey/HardwarePilotLamp, not
    Container decorations.
  - Cassette row under the dial (`ChronoProfileSelectorWidget`): lamp keys, CUSTOM long-press kept, height 35→39,
    dividers removed; locked while running (dim 50% via the key, label alpha 0.70).
- Bodies: `slabEdge(face, dark:, thickness:)` in material_chassis_box.dart = hard side-wall shadow under a panel.
  Added to `MaterialChassisBox` (3 px, appended after the two soft shadows so tests on [0]/[1] still hold), the
  profile console (2.5) and the spec plate (2.5). `ChassisChamferPainter.shadowColor` shades the bottom/right chamfer.
- Dial (`ChronoDialPainter`): soft case shadow + 3 px bezel side wall under the rim; crystal glare 0.05→0.09 plus a
  thin refraction line lower-right (hand painter).
- Left as is: the HOLD 5s TO UNLATCH lever, drawers' bars, receipts, vinyl internals.
- Previews: `build_outputs/preview_3d_desk.png` (stills via `bash film_capture/run_stills.sh`, FILM_PR=2).

## 2026-11-30 (f) — Toggle/keys feel: spring throw, finger tracking, instant press  (status: committed; tests 590 green; analyze 0)
- Owner: the toggle animation felt "very stiff". Causes: 170 ms tween only after release, knob never followed the
  finger, haptic at tap not at landing; keys inside the scrolling sheet only showed the press after 100 ms (tap
  recogniser vs the scroll view's drag), or never on a quick tap.
- `HardwareToggle`: unbounded controller driven by a `SpringSimulation` (mass 1, stiffness 420, damping 26 →
  ~8% overshoot, settles ~0.3 s), carries the release velocity; knob follows the finger 1:1 during a drag
  (`DragStartBehavior.down`, travel 22 px), let go → flick direction (> 150 px/s) or the nearer side; a `Listener`
  pushes the knob into the slot on pointer-down (smaller, lower, tighter shadow); haptic fires when the knob lands
  (≥ 0.97 / ≤ 0.03). Optimistic: animates first, then `onChanged`; if the owner does not take the value (checked
  post-frame), it springs back.
- `HardwareKey` / `HardwareRoundButton`: `_PressSensor` (Listener) sinks the cap on pointer-down, releases on up,
  cancel, or once the finger moves past `kTouchSlop` (scrolling); haptic moved to the actual tap.
- Tests: slow push past/short of the middle, refused change.

## 2026-11-30 (e) — Settings panel goes fully 3D: keys, round stepper buttons, pilot lamps  (status: committed; tests 588 green; analyze 0; no APK/AAB; planned for 1.0.12+13)
- Owner: "if other UI should be 3D realistic too, change it". New `lib/app/theme/widgets/hardware_key.dart`:
  - `HardwareKey`: raised keycap on a dark skirt (3 px travel); sinks 2.6 px while held (haptic selectionClick on
    press-down), `selected` latches it 1.8 px down with an amber-tinted cap + border glow; optional `lamp` (small LED
    above the label, lit when selected). Null `onPressed` = disabled (50%). `HardwareKey.labelStyle(...)` for labels.
  - `HardwareRoundButton`: domed round cap in a collar, engraved icon (−/+), sinks when pressed.
  - `HardwarePilotLamp`: metal bezel + glass lens, glowing amber when on; Semantics checked + mutually exclusive.
- Replaced in Settings: MINUTE TICK keys + profile preset keys (lamp keys; the minute-tick caller's duplicate haptic
  removed), all `_stepperRow` −/+ (also used by the quick sheets), chime radio → pilot lamp, EXPORT/BACKUP/RESTORE,
  CONFIGURE DND, FOCUS ANALYTICS (its explicit haptic removed, key gives it), PURGE (new key
  `purge_session_logs_button`), OPEN SOURCE LICENSES (new key `open_source_licenses_button`). Existing keys kept.
- Text links (rate / feedback / portal) left as links on purpose.
- Tests: `test/app/hardware_key_test.dart`; semantics tests now use `node.owner!.performAction` + `isSemantics`
  (no deprecated APIs). Previews: `build_outputs/preview_3d_settings_dark.png`, `..._light.png`.
- Capture gotcha: after switching theme in a capture test, pump twice — AnimatedContainer starts on the first frame,
  so a single `pump(1s)` shows the old colours.

## 2026-11-30 (d) — 3D hardware toggle + 3D thumbwheel (WhatsApp user's prototype)  (status: committed; tests 584 green; no APK/AAB built; planned for 1.0.12+13)
- Why: the same WhatsApp user sent a prototype — the stock Material switches were the one un-ZYKL part of Settings.
- New `lib/app/theme/widgets/hardware_toggle.dart` (`HardwareToggle`): a knob riding in a slot milled into the panel,
  painted (CustomPainter). Off = bare steel knob with a dimple; on = amber knob, slot glows amber. 170 ms throw with a
  small easeOutBack overshoot; tap flips, a horizontal push/flick (> 6 px or > 50 px/s) sets the direction;
  `HapticService.selectionClick`; Semantics toggled + tap; `onChanged: null` = disabled (45% opacity).
  52x30, `isDark`, `activeColor` (default filamentAmber).
- Replaced all 7 Material `Switch`es (settings sheet x4, pomodoro section x2, simulate-PRO x1). Keys unchanged.
  `takt_settings_sheet_test` now reads `tester.widget<HardwareToggle>`.
- `ThumbWheel` painter made 3D: dark slot with an inner shadow under the top lip and a lit bottom lip; the drum is
  inset 3 px with a blurred drop shadow; ridges are raised (lit edge + shadowed edge, width by facing); a specular
  streak left of centre; bright/dark end-cap rims. Dark neutral drum lightened to #4E525A. Behaviour unchanged.
  Still no numbers (owner decision), still themed per edition on the vinyl deck.
- Tests: `test/app/hardware_toggle_test.dart` (tap, flick, disabled, semantics). Full suite 584 green.
- Preview: `build_outputs/preview_3d_controls.png` (temp capture test deleted).

## 2026-11-30 (c) — Thumbwheels without numbers (knurled drum) + VOL readout on the deck; 1.0.11 AAB rebuilt

Owner asked (before uploading 1.0.11): numbers on the wheel or a popup? Chosen: neither on the wheel. `ThumbWheel`
now paints a knurled metal drum (ridges every 4.5 px at the centre, projected with sin() so they crowd towards the
ends, front lighting + rim shadow), no numbers, no pointer (`pointerColor` removed). The value is read where the
instrument shows it: Settings' "MASTER VOLUME 80%" label; on the vinyl deck the status line swaps "33 RPM // ON"
for "VOL 70%" while the wheel turns and 1.2 s after (`_showLevel`, key `vinyl_status_readout`). No popup (would cover
the deck, not hardware-like). TalkBack still reads the percentage. Tests 580 green. The 1.0.11 AAB was not uploaded
yet, so it was rebuilt at the same version (11:17, 63.3 MB, jarsigner verified, upload key 27:5B:8E:D7…) and
`v1.0.11` moved to `99aa33e`.

## 2026-11-30 (b) — v1.0.11 (versionCode 12) AAB built  (status: uploaded to Play by the owner; tag `v1.0.11`)

Built 10:40 from `8f4bfb3`: `build_outputs/zykl-playstore-release.aab` (63.3 MB), `com.zykl.app`, 1.0.11 / vc 12,
jarsigner verified, upload key `27:5B:8E:D7…`, obfuscated; Dart symbols `build_outputs/symbols/1.0.11+12-aab/`.
1.0.10 AAB archived in `build_outputs/previous/2026-10-28-v1.0.10/`. Contents: MINUTE TICK, thumbwheel master
volume, vinyl record-level wheel (schema v15..v17 migrate on first launch), one-time PRO/free survey by email.
Uploaded by the owner 2026-11-30. Website changelog v1.0.11 pushed (`940acea`; v1.0.10 badge now "UPDATE"). The
owner replaced the GitHub token in `11labs.md` (fine-grained, repos TaktDesk + ZYKL, Contents read/write); both repos
pushed, tag `v1.0.11` on GitHub.

## 2026-11-30 — MINUTE TICK setting + thumbwheel master volume + vinyl record-level wheel (user feedback)  (status: committed; tests 577 green; 1.0.11+12 dev-pro APK rebuilt 09:29 from `cdce47d` (with the vinyl wheel, owner: ships in 1.0.11); AAB not built)

From a user on WhatsApp: the per-minute click could only be silenced by muting all foley; and a request for a
tactile horizontal scroller (turntable speed wheel) instead of the volume slider.
- **MINUTE TICK** (Settings → Hardware acoustics): EVERY MIN / 5 MIN / 15 MIN / OFF, free for everyone. Schema
  **v16** `desk_preferences.minute_tick_interval` (int, default 1, 0 = off); `DeskPreferencesState.minuteTickInterval`
  + `setMinuteTickInterval`. `ChronoDialController._ticksAt` counts on minutes left (every 5 → 20, 15, 10, 5); sound
  and haptic follow it together. Other foley unchanged.
- **ThumbWheel** (`lib/app/theme/widgets/thumb_wheel.dart`): ridged 0..100 scale sliding under a fixed amber
  pointer, 5% detents with a haptic click each, drag left = louder, tap either half = one step, follows from first
  touch (`DragStartBehavior.down`), slider semantics with increase/decrease. Replaces the Material Slider; keeps the
  key `master_volume_slider`. Checked in dark + light at 384 px wide.
- Tests: `test/app/thumb_wheel_test.dart` (4), minute-tick interval in `timer_controller_test.dart`, MINUTE TICK keys
  in `takt_settings_sheet_test.dart`.
- **Record level wheel on the vinyl deck** (owner asked for it right away, same day; first planned for 1.1): an
  upright `ThumbWheel` (`axis: Axis.vertical`, 24 x 155, 14 px per 5% detent) right of the tonearm, key
  `vinyl_record_level_wheel`. Scale reads like an iOS picker: numbers grow downward, push up = louder, tap the upper
  half = +5%. Sets only the record: native `MainActivity.recordLevel`, soundscape plays at `masterVolume x
  recordLevel` (`setRecordLevel` channel call, also sent with `startAmbient`); foley and alarm keep the master volume.
  Owner found it clashed with other editions (fixed cream/black): it now takes the edition's tonearm material
  (`surface: plateGradient`, pointer `filamentColor`, edge `borderColor`; ink picked by luminance), checked on 8
  editions. Schema **v17** `desk_preferences.record_level` (real, default 1.0); `DeskPreferencesState.recordLevel` +
  `setRecordLevel(v, persist:)`. Checked in dark + light. Kotlin: `compileReleaseKotlin --offline` OK (the debug
  variant can't resolve Flutter's debug engine offline, not a code problem).

## 2026-11-05 — Product Hunt launch prep + badge on zykl.app  (status: website `b0cb97a` pushed 2026-11-05)

Product Hunt post `zykl` (post_id 1305000) scheduled for **2026-11-15** (goes live 00:01 PT = 15:01 WIB), Hypership
declined. Website: `ProductHuntBadge` (plain link + PH's featured.svg image, light/dark per site theme, no script)
next to the Google Play badge in the hero and in Get ZYKL; hidden until `PRODUCT_HUNT_BADGE_FROM`
(2026-11-14 00:00 WIB), checked in the browser. Constants in website `src/data/app.ts`. CSP already allows https
images. After launch: swap to the "Product of the Day" badge if earned, else move to the footer or remove.

## 2026-11-04 — One-time "why PRO / why free" survey by email  (status: committed; tests 571 green; NOT built; ships in 1.0.11+12)

Owner wants to know why people buy Studio PRO (work, study, ...) and asked for it by email only (no Apps Script /
server; Play has no API for private feedback, and its review sheet can't be customised). Free users are asked too.
- `lib/core/review/survey_prompter.dart`: `SurveyPrompter` + `surveyPromptSyncProvider` (watched by the desk, like
  the review prompt). After a focus that ran to its end, app visible, not in lockdown, never within 24 h of Play's
  review request: **PRO** survey on the 3rd cycle completed since PRO switched on (`proSeenAt`, marked when
  `isProSimulated` turns true: purchase or launch restore); **free** survey at 15 completed cycles. Each once per
  install (marked when shown, SKIP included). A free user who answered and later buys also gets the PRO survey.
- `focus_survey_dialog.dart`: "TWO QUICK QUESTIONS": what you focus on (work / study / creative / habit / else) +
  PRO "what made it worth it" (editions / soundscapes / pay once / indie maker / else) or free "what keeps you on the
  free desk" (enough / not sure what PRO adds / price / still trying / else). SEND opens the mail app via the existing
  `sendFeedbackEmail` to support@zykl.app, subject `[ZYKL Survey] Studio PRO|Free desk`, body = answers + app version +
  Android version (no device model). The user still presses send in their mail app.
- Schema **v15**: `desk_preferences.pro_seen_at`, `pro_survey_asked_at`, `free_survey_asked_at` (nullable, addColumn).
- Data safety: unchanged (nothing leaves the phone unless the user sends an email themselves).
- Tests: `test/core/survey_prompter_test.dart` (8). Next: bump to 1.0.11+12 when the owner asks for a build.

## 2026-10-28 (d) — v1.0.10 (versionCode 11) AAB built  (status: built + tagged `v1.0.10`; owner uploads to Play)

Built 10:31 from `54dcd1f`: `build_outputs/zykl-playstore-release.aab` (63.4 MB), `com.zykl.app`, 1.0.10 / vc 11,
jarsigner verified, upload key `27:5B:8E:D7…`, obfuscated; Dart symbols `build_outputs/symbols/1.0.10+11-aab/`.
1.0.9 AAB archived in `build_outputs/previous/2026-10-21-v1.0.9/`. Contents: Flutter 3.47.8 / Dart 3.13.7, named
presets, first-run onboarding, and `54dcd1f` "Rate ZYKL on Google Play" always opens com.zykl.app (the dev build used
its own id com.zykl.app.devpro, which has no Play page; the Play build was already right).
Website changelog v1.0.10 pushed (`fd06898`, live; v1.0.9 badge now "FIRST PUBLIC RELEASE"). Each future release: add an entry the same way.

Release notes (en-US):
> Each rhythm now says what it is for: Daily Focus, Deep Work and Quick Start. New installs get a short setup that
> explains why ZYKL asks for notifications and Do Not Disturb. Security update to the latest Flutter.

## 2026-10-28 (c) — Flutter 3.47.8 upgrade; 1.0.10 dev APK  (status: committed `100cdbf`; tests 563 green; dev-pro APK built 09:58; AAB in (d))

- Flutter 3.44.1 → **3.47.8 / Dart 3.13.7** (Dart TLS advisory GHSA-frr6-h895-5pxp). `flutter upgrade` hit the 10-min
  tool limit after the git step; `flutter --version` finished the artifacts. The SDK checkout's "ahead 37" commits
  were official 3.44 release-branch commits, not local edits. `flutter clean` freed 5.8 GB (disk was 99% full).
- Version **1.0.10+11**: named presets, onboarding, Flutter upgrade. Cold build 577 s (close to the 10-min tool
  limit: run builds with the output in a log file and expect a retry after `flutter clean`).
- New 3.47 build warning "ELF library contains unobfuscated DWARF": only the intermediate libapp.so; the APK's
  libapp.so has no .debug sections (stripped by AGP) and no class names. `in_app_review` KGP warning still shown,
  builds fine.

## 2026-10-28 (b) — Named presets + first-run walkthrough (ideas from Opal)  (status: committed `efa4bce`, `322fb38`; tests 563 green, Kotlin compiles; NOT built; next release 1.0.10+11)

Owner shared Opal (`com.withopal.opal`) as a reference (screen recording + APK; the APK was only identified with
aapt, not decompiled). Adopted only what fits ZYKL (offline, no account, one-time PRO): named presets and permission
priming. Rejected: accounts, trial/discount paywall, scores, screen-time tracking overlays. Per-app blocking during
Lockdown is a possible 1.1 feature (needs Usage Access/Accessibility and a Play declaration).
- `efa4bce` presets: DAILY FOCUS 25/5, DEEP WORK 50/10, QUICK START 15/3 (+ CUSTOM); dial keys `25/5 DAILY`,
  `50/10 DEEP`, `15/3 QUICK`; `PomodoroProfileType.keyLabel` / `.purpose`; Settings shows the purpose line.
- `322fb38` onboarding (`lib/features/onboarding/`): welcome → rhythm → notifications (only if Android 13+ and not
  allowed) → Do Not Disturb access → ready; SKIP everywhere. Native channel `com.zykl.app/permissions`
  (`notificationStatus`, `requestNotifications` waits for the answer, `openNotificationSettings`). Schema v14
  `onboardingDone`; migration marks existing installs done. `DeskPreferencesState.needsOnboarding` drives the opening.
- **Device check**: fresh install (or clear app data) → walkthrough; allow / refuse notifications; DND settings round
  trip shows the tick; update from 1.0.9 → no walkthrough.

## 2026-10-28 — ZYKL is live on Google Play  (status: website launch push `ef7999f` live and verified)

1.0.9 (vc 10) published to Production on 2026-10-27 (~17:30 WIB): https://play.google.com/store/apps/details?id=com.zykl.app
Website pushed the three waiting commits (film, launch, price constant) with the changelog date set to 2026-10-27.
Verified live: /get and /coming-soon 302 to Play; /changelog shows v1.0.9 "NOW ON GOOGLE PLAY", BRANCH: STABLE; the
35 s film (?v=2026-10-26) serves; Terms price text unchanged.
Next: ask testers for Play reviews; add 7"/10" tablet screenshots (Pre-launch report); 1.0.10 = Flutter 3.47.8
upgrade (Dart TLS advisory) + recheck the edge-to-edge recommendation. New releases: add a changelog entry each time.

## 2026-10-26 — Production access granted; launch prep; new 35 s film  (status: done — launched 2026-10-27, see 2026-10-28)

- Play: production access granted; Production release 10 (1.0.9), 178 countries, full rollout, managed publishing off
  (goes live by itself after review). "Edge-to-edge may not display" recommendation comes from the Flutter engine's
  legacy window calls (our UI uses SafeArea); revisit with the Flutter upgrade. Open testing: skipped for now.
- Flutter security check (2026-10-26): pub.dev malware case (`universal_file_viewer`) not used; Dart advisory
  GHSA-frr6-h895-5pxp (eMudhra CAs, dart:io TLS) needs Flutter 3.47.8 — ZYKL's Dart code makes no network calls, so
  not reachable; **upgrade Flutter 3.44.1 → 3.47.8 in 1.0.10** (watch the in_app_review KGP warning).
- Website (`zykl.app`, NOT pushed, owner wants one push after the Play listing is live):
  - `23334f8` new 35 s film (owner's re-render; "Pull the lever" subtitle on two lines), 720p H.264 CRF 26 veryslow,
    2.0–2.5 MB per cut, posters ~37 KB, FILM_VERSION 2026-10-26, labels "35 SECONDS". The motion2code skill was not
    used: it is for flat motion design, not 3D renders.
  - `739a08f` launch: changelog v1.0.9 (build 10) "FIRST PUBLIC RELEASE // NOW ON GOOGLE PLAY", branch STABLE,
    corrected audio (Ogg Vorbis) and security lines; worker forwards /coming-soon to Play once live (tested with a
    Node harness); PLAY_STORE_LIVE = true.
  - `52ee5b2` price in one place: `PRO_PRICE_USD` / `PRO_PRICE_IDR` in `src/data/app.ts` feed Terms, FAQ, specs and
    JSON-LD (changelog keeps the per-release price). Owner's plan: keep US$4.99 / Rp 69.000 as the launch price;
    raise for new buyers only with real new content, announced ahead, no fake discounts.
  - **Launch day**: set `date` in `src/data/changelog.ts` to the go-live day (amend `739a08f`), build, push, then check
    zykl.app/get and /coming-soon redirect to Play, /changelog shows v1.0.9.
- After launch: ask testers for Play reviews; add 7"/10" tablet screenshots from the Pre-launch report.

## 2026-10-22 — Website security update (PHP2Shell / Node.js October release)  (status: website `4c6eeb4` pushed and live)

Owner asked after the 21 Oct attacks (PHP2Shell CVE-2026-109618/109619; Node.js security release of 21 Oct). zykl.app
has no PHP and no Node server at runtime (static export on a Cloudflare Worker; the worker only proxies assets and
answers /get), so neither was reachable. Updated anyway: local Node 24.21.0 → 24.22.1 (nvm default), `.node-version`
24.22.1 for Cloudflare Workers Builds, next 15.2.1 → 15.5.28, react/react-dom 19.0.0 → 19.0.9, `npm audit fix`
(sharp, source-map-js). Left: PostCSS inside Next and Tailwind 3's watcher (build-time only; fix needs Next 16 /
Tailwind 4). First Cloudflare build failed at "Initializing build environment" (Cloudflare internal error, before
cloning); owner's Retry build succeeded, live chunks match the local build.

## 2026-10-21 (b) — v1.0.9 (versionCode 10) AAB built  (status: built + tagged `v1.0.9`; owner uploads to Play)

Owner approved the tablet layout on Linux. Built 08:02: `build_outputs/zykl-playstore-release.aab` (62.7 MB),
`com.zykl.app`, 1.0.9 / vc 10, jarsigner verified, upload key `27:5B:8E:D7…`, obfuscated (no purchase-check anchors).
Dart symbols: `build_outputs/symbols/1.0.9+10-aab/`. 1.0.8 AAB archived in `build_outputs/previous/2026-10-19-v1.0.8/`.
After upload: check Test and release → Pre-launch report (Play runs it on real devices, tablets included), then add
7" and 10" tablet screenshots to the listing.

Release notes (en-US):
> Made for tablets: the dial, dispenser and record player now fill large screens, and tall tablets stack the dial
> above the tasks. Opened drawers always fit on screen.

## 2026-10-21 — Console pane fits opened drawers  (status: committed; tests 557 green; shipped in the 1.0.9 AAB, see (b))

Owner reviewed the tablet layout as a Linux desktop window (`flutter run -d linux`, resized): with the record drawer
(vinyl) or the archive (dispenser) open, the module ran past the pane and looked cut off (it scrolled silently).
`FitScaledLayout` (in `lib/app/scaled_layout.dart`) keeps the console scale while the module fits and shrinks it down
to 0.8 as it grows; past that the pane scrolls with a bottom fade (`_FitPane` in `master_console_landscape_layout.dart`).
Measured: 1209x691 vinyl+drawer 1.06 (fits), 5 slips + archive 0.80 (+34 px scroll); 800x1280 fits; phone landscape
891x411 0.80 + small scroll. Version is already 1.0.9+10 (`6210645`); next step: owner re-checks on Linux, then AAB.
Review commands for the owner: `flutter run -d linux` (resize the window for tablet sizes; Android-only features
don't run there) or emulator `wllte` + `flutter run --dart-define=ENABLE_PRO_SIMULATION=true`.

## 2026-10-20 — Tablet layout: bigger instruments, stacked portrait console  (status: committed `27deabf`; tests 556 green; NOT built; version 1.0.8+9 → next release 1.0.9+10)

Render check (widget-test goldens, Ahem font) at phone 411x891 / 891x411, 7" 600x960 / 960x600, foldable 720x840,
10" 800x1280 / 1280x800, 13" 1024x1366 / 1366x1024 + Vinyl tab, Settings, Analytics: no overflow or errors, but the
instruments kept phone size on big tablets and portrait tablets (>= 720 wide) got thin side-by-side columns.
- `lib/app/scaled_layout.dart`: `ScaledLayout` (real layout scale: hit tests, scrolling, rotary pan follow) and
  `instrumentScale()` (never < 1, so phones are unchanged).
- `MasterConsoleLandscapeLayout`: one scale for dial and module (cap 1.7); height ≥ 1.25 × width → stacked rack
  (`stacked_console_rack`: dial, unlatch, DISPENSER/VINYL tabs, module; cap 1.8).
- `DeskCanvasScreen` phone column: 560–719 wide → up to 1.4× (7" portrait).
- Measured scales: 600x960 1.25, 800x1280 1.25, 1024x1366 1.34, 1280x800 1.45, 1366x1024 1.67; 960x600, 720x840 and
  phones 1.00.
- Not covered by renders: real foldable hinge, keyboard/mouse, split-screen resizing — check on a device if possible.
- Play Console: after release, add 7" and 10" tablet screenshots to the store listing.

## 2026-10-19 (b) — v1.0.8 (versionCode 9) AAB built  (status: built + tagged `v1.0.8`; owner uploads to Play)

Owner approved the 1.0.8 dev APK. Built 08:37: `build_outputs/zykl-playstore-release.aab` (62.7 MB), `com.zykl.app`,
1.0.8 / vc 9, jarsigner verified, upload key `27:5B:8E:D7…`. No `MIIBIjAN` / `SHA1withRSA` / `verifyPurchase` /
`com.zykl.app/billing` in `libapp.so` or `classes.dex`. Dart symbols: `build_outputs/symbols/1.0.8+9-aab/`. 1.0.7 AAB
archived in `build_outputs/previous/2026-10-14-v1.0.7/`.
**After upload**: license tester → buy or restore PRO → uninstall → install from Play → PRO must come back.

Release notes (en-US):
> Security update: Studio PRO purchases are checked more strictly against Google Play.

## 2026-10-19 — REA reverse-engineering simulation; purchase check moved to Dart  (status: committed `78bd5ba`; tests 551 green; version 1.0.8+9; dev-pro APK built 2026-10-19 08:29 — no `MIIBIjAN` / `SHA1withRSA` / `verifyPurchase` left in libapp.so or classes.dex; AAB in (b))

Owner approved running REA (`rea-agents` 6.7.0, npm, MIT) and JADX 1.5.6 against ZYKL; both installed only in the
session scratchpad (not global, no `rea setup`). Targets: 1.0.7 dev APK (manifest, Kotlin) and the 1.0.7 release AAB's
arm64 `libapp.so`. REA's `inspect-android-package` / decompile need a `jadx-headless-mcp` JAR (not downloaded), so the
Kotlin was read with the JADX CLI.
- Good: Dart obfuscation works (`inspect-dart-aot`: complete string pool, 1,737 class-like tokens, none of our class
  names); R8 renamed the Kotlin classes; no secrets; exported components are only launcher, widgets, tile (with
  `BIND_QUICK_SETTINGS_TILE`).
- Main hole: the Kotlin purchase verifier was found by grepping "SHA1withRSA" / "verifyPurchase"; JADX showed one line
  `zVerify = signature.verify(...)`, a one-line smali patch.
- `78bd5ba` fixes it: `lib/core/billing/play_signature.dart` verifies RSASSA-PKCS1-v1_5/SHA-1 in Dart (BigInt.modPow +
  `crypto`), key stored as masked bytes (no `MIIBIjAN…` string); Kotlin verifier and `com.zykl.app/billing` removed.
  Tests use JDK-made vectors (`test/core/billing/signature_vectors.dart`) and check the built-in key equals the Play
  Console key.
- Left as is (low value): readable string literals such as `isProSimulated`, `studio_pro_lifetime`, widget keys.
- **Before 1.0.8 ships**: same Play test as 1.0.7 (license tester: buy or restore → PRO; reinstall → PRO back). If a
  real buyer sees "Google Play could not confirm this purchase", suspect `PlaySignature` first.
- Next optional step: blutter (Dart AOT decompiler) to see how far the obfuscated logic can be read.

## 2026-10-14 (b) — v1.0.7 (versionCode 8) AAB built  (status: built + tagged `v1.0.7`; owner uploads to Play)

Owner approved the obfuscated 1.0.7 dev APK. Built 10:30: `build_outputs/zykl-playstore-release.aab` (62.6 MB, smaller
than 1.0.6's 66.1 MB thanks to obfuscation), `com.zykl.app`, 1.0.7 / vc 8, jarsigner verified, upload key `27:5B:8E:D7…`.
No Dart class names in libapp.so. Dart symbols: `build_outputs/symbols/1.0.7+8-aab/` (keep: only way to read Play crash
stacks). 1.0.6 AAB archived in `build_outputs/previous/2026-10-13-v1.0.6/`.
**After upload**: install from Play (internal testing / license tester), uninstall + reinstall, PRO must come back
(first real test of the signature check).

Release notes (en-US):
> Under-the-hood security update: Studio PRO purchases are now verified with Google Play's signature, and the app is
> harder to tamper with.

## 2026-10-14 — Reverse-engineering hardening for 1.0.7  (status: committed `892a9e5`, `9d19568`; version 1.0.7+8; obfuscated dev-pro APK built 10:22 (63.7 MB), symbols in `build_outputs/symbols/1.0.7+8-developer-pro`; AAB not built)

Owner asked how safe ZYKL is from reverse engineering. Baseline was already sound: no secrets or API keys in the app,
Kotlin minified by R8, release builds ignore the stored PRO flag and ask Play on every launch (refunds lose PRO).
Play Console → Protected with Play → **Automatic protection is on** (1 of 1); Play Integrity API not used (needs a server).
- `892a9e5` purchases unlock PRO only when Google Play's signature checks out (`PlayPurchaseVerifier.kt`, channel
  `com.zykl.app/billing`, Licensing public key from Play Console, RSA 2048) and the signed JSON is `com.zykl.app` /
  `studio_pro_lifetime`. A failed check is still acknowledged (no refund of a real purchase), unlocks nothing, and
  says "Google Play could not confirm this purchase…". Algorithm verified with a JDK harness.
- `9d19568` `scripts/build_test_apks.sh` builds with `--obfuscate --split-debug-info=build_outputs/symbols/<version>-<target>`.
  Keep those folders: they are the only way to read Dart crash stack traces (`flutter symbolize`).
- **Device check before 1.0.7 ships**: the first obfuscated build must be tested end to end (dev APK), and on a Play
  build (internal testing / license tester) PRO must still restore after reinstall. If a real buyer reports "could not
  confirm", check the Licensing key in `PlayPurchaseVerifier.kt` first.
- Obfuscation check: class names such as `ProPurchaseController` / `DeskPreferencesController` are gone from libapp.so
  (4 hits in 1.0.2, 0 now); only drift's generated field-name strings (`isProSimulated: `) remain.
- Accepted risks: soundscape OGGs can be unzipped from the APK (some are public previews on the website anyway); a
  determined attacker can still patch the binary.

## 2026-10-13 (f) — v1.0.6 (versionCode 7) AAB built; website pushed  (status: built + tagged `v1.0.6`; owner uploads to Play; website `4901da5` live)

Owner approved the 1.0.6 dev APK. Built 11:06 with the standard 4.5 GB cap (3.6 GB free, Chrome open):
`build_outputs/zykl-playstore-release.aab` (66.1 MB), `com.zykl.app`, 1.0.6 / vc 7, jarsigner verified, upload key
`27:5B:8E:D7…` (CN=RSQUARE, OU=ZYKL), backup rules in the manifest, native debug symbols in BUNDLE-METADATA. The 1.0.5
AAB is archived in `build_outputs/previous/2026-10-12-v1.0.5/`. Includes (c), (d) and (e): first release with the
P1 chime fix. Schema 11 → 13 migrates on first launch.

Website `4901da5` pushed to production and verified live (Terms, Privacy dated 13 Oct; FAQ_05; specs rows).

Release notes (en-US):
> Focus analytics now has a YEAR view, with a day-by-day heatmap in Studio PRO, and TOP SLIPS shows which tasks took
> your time. Night owl? Let the day start as late as 6 am, and start weeks on Sunday. Exports now name the task of each
> session. Plus fixes: the finish chime plays to the end, music resumes after a call and pauses when headphones are
> unplugged, and a Studio PRO edition is kept after a restart.

## 2026-10-13 (e) — Play rating prompt, TOP SLIPS, website copy  (status: app committed `bbbcb41`, `b917fcb`, version 1.0.6+7 `7964859`, tests 544 green; dev-pro APK built 10:37 (67.2 MB); website `4901da5` pushed in (f); AAB in (f))

- `bbbcb41` **Play In-App Review** (`in_app_review` 2.0.12 → Play `review` 2.0.2 + `play-services-base`): requested once per
  install, 3 s after a focus phase runs to its end, once 10 cycles are done (`completedCycleCount()`), app on screen and
  not in lockdown (`lib/core/review/review_prompter.dart`, `reviewPromptSyncProvider` watched by the desk,
  `ChronoDialController.focusCompleted`). **Schema v13**: `desk_preferences.reviewAskedAt`. Sideloaded dev APKs: Play
  usually shows nothing (only Play-installed builds get the sheet; internal app sharing / internal testing to test).
- `b917fcb` **TOP SLIPS** in Focus Analytics (every period): top 3 slips by focus time with their share of the period;
  sessions of deleted slips pooled as "DELETED SLIPS"; titles reload when the dialog opens. `_periodRange()` now shared
  by day/week bounds and TOP SLIPS.
- Website (`zykl.app` `4901da5`, pushed and live, see (f)): Terms + FAQ say focus analytics is free and Studio
  PRO adds the year heatmap; new FAQ_05 (analytics); Privacy: the one-time rating card, backup exclusions, export;
  HonestSpecs rows Analytics + Your history; changelog highlights; Terms/Privacy dated 13 Oct 2026. `next build` OK.
- Build note: Flutter warns that `in_app_review` 2.0.12 applies the Kotlin Gradle Plugin; a future Flutter may refuse
  to build until the plugin moves to Built-in Kotlin (check its changelog before upgrading Flutter).
- About page "NO STREAKS, NO BADGES" → "NO BADGES, NO LEADERBOARDS" (owner, website `1eb373c`, live): the app shows a FOCUS STREAK.
  FAQ "download under 20 MB": re-check the Play download size after the 1.0.6 AAB (Play services base added).
  Play Console Data safety: no change expected (Play's own review flow), owner to confirm.

## 2026-10-13 (d) — P2 / P3 from review (b) + the suggestions  (status: committed `052e3ab`..`ef8adef`; analyze 0, tests 536 green, Kotlin compiles; NOT built; needs a device check)

**P2 / P3** (all of review (b) is now done):
- `052e3ab` audio: vinyl resumes after a call; refused focus lifts the needle; headphones unplugged pause it
  (`AUDIO_BECOMING_NOISY`); Android 7–11 back-exit stops the media service; MASTER VOLUME applies to foley; no
  foley/haptics while hidden (`core/app_visibility.dart`); record drawer reopens on the right drawer (10 per drawer).
- `637c82e` "today" rolls over at midnight (`currentDayProvider`); widget counters carry `KEY_STATS_DAY`; no phantom
  countdown in widgets / tile after a reboot or force-stop (`liveStatus()`).
- `0cef1f2` new slips go to the end (`nextTaskSortOrder()`); RESTORE reloads the dispenser.
- `5cafdc3` desk clock: any touch anywhere wakes it; no dimming while another route is on top.
- `45b9269` "Start focus" shortcut starts focus and doesn't re-fire from Recents; silent alert channel
  (`zykl_session_alerts`); "CYCLE n"; custom change while paused ends the session; dial shows the real paused value.
- `7f0ed25` analytics: calendar-day bounds (DST); bars round per bar so they add up to the total.
- `c993bea` readable accents on light editions (`TaktColors.readableAccent`), bigger targets + semantics, reduce motion
  everywhere (`app/motion.dart`), tear drag no longer rebuilds the dispenser, volume writes on drag end, no 0-byte backups.
- "PRO chime kept after refund": moot — no chime is PRO-only (`AlarmChimes.all` has none with `isPro`).

**Suggestions**
- Session token (P1, (c)); Dart clock 30 s while hidden `4e4c426`; RepaintBoundary under the tilt + platter rests
  while dimmed `145e49e`; billing "No Studio PRO purchase found…" + quiet recheck on resume `fcc29f1`.
- `74bf54d` **schema v12**: Settings → DAY STARTS AT (00:00–06:00, stepper keys `day_start_*`) and WEEK STARTS ON
  SUNDAY (`week_starts_sunday_switch`). `logicalDay()` / `dayStartOf()` in `core/time/current_day.dart` drive analytics,
  streaks, today's stats, the desk slip and the midnight ticker. `timer_sessions.taskId`: a focus session records its
  slip; CSV gains a quoted `task` column; the JSON backup carries `task: {title, createdAt}` per session and a restore
  inserts slips first, then links sessions to the new ids (backup `format` stays 1; older apps ignore the field).
- `4221a88` **YEAR view** in Focus Analytics: 12 month bars, totals, best day; **Studio PRO** month×day heatmap
  (`widgets/focus_year_heatmap.dart`, levels <25 / 25 / 50 / 100+ min, today ringed, tap a day → read-out). Without PRO:
  a dimmed made-up sample + UNLOCK → `showStudioProDialog(feature: 'year heatmap')`.
- `74a8304` explicit backup rules (`res/xml/data_extraction_rules.xml`, `backup_rules.xml`): Auto Backup / phone
  transfer no longer copy `takt_widget_prefs`, `zykl_lockdown`, `zykl_permissions` (the new phone never asked for the
  notification permission), `zykl_shortcuts`. The database still moves.
- `ef8adef` widgets roll "today" over at DAY STARTS AT too (`KEY_DAY_START_HOUR`, same rule as `logicalDay`).
- Not done: moving the soundscape player / focus / noisy receiver fully into `MediaNotificationService` — targeted fixes
  in `052e3ab` instead; a full move is a large native refactor with device-only testing.

**Owner decisions / follow-ups**
- Website copy (Terms, FAQ, HonestSpecs, Studio PRO dialog sync note) says PRO = editions + soundscapes. If the YEAR
  heatmap ships as PRO, the site should mention it — not changed (website push = production deploy, ask first).
- Release **1.0.6** recommended: P1-1 (chime cut off) is in the shipped 1.0.4/1.0.5. Schema 12 migrates from 11 on
  first launch (tested in `database_test`).
- **Device checks**: DAY STARTS AT 03:00 → a 01:30 session counts for yesterday (analytics, streak, desk slip, widget
  counter until 03:00); WEEK STARTS ON SUNDAY; YEAR tab with and without PRO (heatmap tap); export CSV → `task` column;
  backup → restore on a clean install keeps session↔slip links; vinyl + phone call; unplug headphones; desk clock in
  Settings; "Start focus" shortcut on a break.

## 2026-10-13 (c) — Priority 1 fixes from review (b)  (status: committed `2d349ed`, `324b4e6`, `60ac46c` + lockdown `83270ee`; analyze 0, tests 510; NOT built)

- **P1-1 chime cut off** (regression 7e2d320, in the 1.0.4/1.0.5 AABs): Dart no longer calls `stop()` when native
  ended the phase (`tick(ringAlarm:false)` with auto-start off); `stopCountdown()` skips `stopSelf()` while
  `bellPlayer` plays — the chime's completion / `COMPLETION_HOLD_MS` ends the service (`finishIfIdle`).
- **P1-4 auto-start race / stale completion**: session id. Dart `start()` sends `sessionId` (µs epoch);
  `TimerForegroundService.activeSessionId` (generated natively for widget/tile starts) is echoed by
  `getRemainingMillis` and carried by the completion alarm (`EXTRA_SESSION_ID`). `resyncWithNative` ignores a status
  of another session; `ACTION_COMPLETE` of an older session is ignored while a countdown runs.
- **P1-2 PRO edition reset**: `DeskPreferencesController._editionAwaitingPro` keeps the refused premium edition; applied
  by `setProSimulated(true)` (the Play restore), so it is no longer overwritten with Braun Classic.
- **P1-3 billing stuck**: productless results (cancel / error / `itemAlreadyOwned`) return to idle; already-owned
  triggers `restore()`.
- **P1-5 DND left on**: lockdown keeps `dnd_applied` + previous filter in prefs `zykl_lockdown`; `restoreLockdownDnd()`
  on unlock, `onDestroy` and `onCreate`; only reverts if DND is still "Alarms only" (user changes are respected).
- Tests: productless purchase (3), PRO edition restore, chime/no-stop + stale-status race, session id round trip.
- **Device checks**: lock the phone in a focus session (auto-start off) → full chime at the end; auto-start on with
  the screen on → focus → break → focus with no skipped break; Play build with a PRO edition → relaunch keeps it;
  cancel the Play sheet → BUY usable again; lockdown with DND access → unpin + swipe away → reopen: DND back to before.
- Next: release 1.0.6 (P1-1 is in shipped builds), then P2 from review (b).

## 2026-10-13 (b) — Second app review (4 parallel read-only audits)  (status: review; P1 fixed in (c), P2/P3 + suggestions in (d))

Verified by hand: P1-1, P1-2, P1-3, P2 vinyl-resume, P2 drawer index, P2 sortOrder. The rest are traced by the audits.

**P1 (fix first; P1-1 is in the shipped 1.0.4/1.0.5 AABs)**
1. Finish chime cut off when the app is alive in the background and auto-start is off: `TimerForegroundService`
   always sends `nativePhaseFinished` (added in 7e2d320) → Dart `resyncWithNative` → `tick(ringAlarm:false)` →
   `_backgroundService.stop()` → `stopCountdown()` → `stopSelf()` → `onDestroy` releases `bellPlayer` mid-ring.
2. Release builds: a PRO user's edition resets to Braun Classic on every cold start, and the reset is saved
   (`settings_controller.init` refuses the premium edition while PRO is still false; `setProSimulated(true)` then
   saves the theme's current edition).
3. Cancelling the Play sheet leaves billing stuck in `purchasing` (BUY/RESTORE disabled): the plugin reports cancel /
   error / already-owned with `productID: ''`, and `_onPurchases` skips it.
4. Auto-start race: `resyncWithNative` trusts the kept `deadlineElapsed` of the previous phase → a phase can be
   skipped or a phantom focus session recorded. Related: a stale `ACTION_COMPLETE` can cancel the next phase's alarm.
5. Lockdown DND stays on ("Alarms only") if the app is unpinned and swiped away (`previousInterruptionFilter` in memory).

**P2**
- Vinyl never resumes after a call (`resumeOnFocusGain` cleared by the echoed pause); soundscape plays even if audio
  focus is refused; no `AUDIO_BECOMING_NOISY` (unplugging headphones); Android 7–11 back-exit leaves a dead "playing"
  media notification; master volume not applied to foley; record drawer assumes 6 discs per drawer (there are 10).
- "Today" stats and widgets go stale after midnight (streams fixed at creation; widgets store no date).
- Restore doesn't reload the dispenser (new slip can be lost); new slips get `sortOrder = active count` so focus credit
  can go to a slip other than the one marked NOW.
- Desk clock dims while the user is in Settings / task sheet / dialogs (wake listener only on the desk route).
- After a reboot / force-stop mid-session, widgets and the tile show a phantom countdown (stale `KEY_END_ELAPSED`).

**P3**: "Start focus" shortcut can start a break and can re-fire after the process is recreated from Recents;
"CYCLE 5/4" with a custom interval; double sound + vibration on native finish (alert channel has default sound);
paused custom-duration change keeps the old session; dial shows 25:00 when touched while paused; DST day/week ranges;
totals vs bars rounding; SAF picker result lost after process death (empty file); PRO chime kept after refund;
low-contrast labels on light editions; small/unlabelled touch targets; tear-drag rebuilds the whole dispenser per frame;
volume slider writes the DB on every step; a few animations ignore reduce-motion.

**Suggestions**: session token between Dart and native; native owns the phase end while hidden (pause the Dart clock);
`MediaNotificationService` owns the soundscape player/focus/noisy receiver; midnight ticker + "day starts at" + week
start; `task_id` on sessions; retry PRO restore on resume and "No purchase found"; RepaintBoundary under the tilt
Transform; stop the platter while the desk clock is dimmed; 48 dp targets and semantics; explicit backup rules.

## 2026-10-13 — Lockdown muted the vinyl  (status: committed; Kotlin compiles; NOT built; needs a device check)

Owner: with Monastic Lockdown on, the vinyl soundscape is silent. Cause: `enableFocusLock` set DND to
`INTERRUPTION_FILTER_NONE` ("Total silence"), which mutes media too (also the foley and the end-of-session alarm
chime). Now `INTERRUPTION_FILTER_ALARMS` ("Alarms only"): calls and notifications stay blocked, media and alarms play.
Only applies when DND access is granted (without it there was no DND, so audio already played). Restore on unlock is
unchanged (previous filter). Device check: grant DND access, play a record, start lockdown → music keeps playing, a
test call is silenced, the session-end chime rings.

## 2026-10-12 (e) — Website: Search Console "Duplicate without user-selected canonical" / "Page with redirect"  (status: website pushed `b823196`, verified live)

Search Console mail (Oct 12): Duplicate without user-selected canonical (2), Page with redirect (2), Crawled – not
indexed (1). All sitemap pages are fine (200, own canonical, index). Causes found: the static export serves Next.js RSC
payloads (`/about.txt`, `/index.txt` …, 200 text/plain, no canonical); `/coming-soon` was indexable; `/get` → `/coming-soon/`
→ 307 `/coming-soon` (two hops). Redirects of `http://` and `www.` are expected.
Fix (zykl.app repo): `public/_headers` `/*.txt` → `X-Robots-Tag: noindex`; `/coming-soon` `robots: noindex, follow`;
worker `/get` targets `/coming-soon`. Verified live ~70 s after the push. Owner: open the "Duplicate…" row to see the
example URLs and press "Validate fix"; redirect rows need no action. Remove the coming-soon noindex is not needed when
Play goes live (/get then points to Play).
Follow-up: the example URLs were /about and /privacy (crawled Oct 10). Their canonical has been correct since 09-29;
they still inherited og:url = home. `9edcd22` adds `src/lib/seo.ts` `pageOpenGraph()` on privacy, terms, changelog,
coming-soon (verified live). Owner: URL Inspection → Test live URL → Request indexing for /about and /privacy, then
Validate fix.

## 2026-10-12 (d) — v1.0.5 (versionCode 6) AAB built  (status: built + tagged `v1.0.5`; owner uploads to Play)

Owner approved the dev APK with the crown sounds and the status LED. `pubspec.yaml` 1.0.5+6. Built 11:06 with a 3.5 GB
cap (2.9 GB free): `build_outputs/zykl-playstore-release.aab` (65.8 MB), `com.zykl.app`, 1.0.5 / vc 6, jarsigner
verified, upload key `27:5B:8E:D7…` (CN=RSQUARE, OU=ZYKL). Adds (b) and (c) on top of v1.0.4.

Release notes (en-US):
> A more mechanical dial: winding the hand now clicks like a real watch crown, and pulling and pressing the crown
> sound like a Swiss stopwatch. The LED beside ZYKL now shows the timer state: amber while you focus, green on a
> break, dark on standby.

## 2026-10-12 (c) — Custom-set crown sound; status LED  (status: committed `8c7dce9`, LED commit; tests green (503); NOT built)

- Owner on the dev APK (b): crown taps in the custom set (focus → short → long) still played the dial tick; now every
  step plays the crown push (`advanceCalibrationStage`).
- Owner: the dot beside "ZYKL" looked decorative, and the opening had one above the dial. New
  `widgets/timer_status_led.dart` (portrait + landscape): off on standby, amber while focus runs or lockdown holds,
  green during a break. Opening power LED removed (`opening_micro_led` gone; the chassis warm-up glow stays).
- Device check: start → LED amber, break → green, stop/pause → dark; opening shows no dot.

## 2026-10-12 (b) — Crown sounds v2: real CC0 recordings, crown pull  (status: committed `b0e1677`; tests green (501); NOT built)

Owner: v1 (entry below) too loud and unnatural; wants a pull-crown sound too. Owner chose CC0 recordings from
Freesound and approved downloading two HQ previews (sources and cut points in `assets/audio/CREDITS.md`):
475185 "Stopwatch start - stop" (mycompasstv, Meylan Type 200A) and 847217 "Antique Pocket Watch Ticking and Winding"
(apintofmild). Only trimmed, high-passed 120 Hz, levelled; no pitch shift.
- `foley_crown_press.wav` (springButton) = stopwatch press incl. finger touch, peak −5 dB, 190 ms.
- `foley_crown_pull.wav` (new `SoundEffect.crownPull`, played by `enterCustomCalibration`, was `drawerLatch`) = the
  stopwatch's crown release, peak −8 dB.
- `foley_crown_wind_[abc].wav` = three pocket-watch winding clicks, peaks −16…−17 dB (v1 was −5 dB); native
  `MainActivity.FOLEY_VARIANTS` plays a random take per step (preloaded with the rest). `foley_crown_wind.wav` removed.
- The CC0 previews are 192 kbps MP3 (Freesound originals need a login); fine for these short clicks.
- Device check: pull crown → soft click out; wind → quiet, varied ratchet; push / start / pause → stopwatch press.

## 2026-10-12 — Crown sounds: winding ratchet and crown push  (status: committed `709336d`; analyze 0, tests green (500); NOT built)

Owner asked for a sound while winding the hand by hand and when pressing the crown to start, for a more mechanical
dial. Found: `SoundEffect.springButton` (crown start/pause/set, lockdown lever) had no entry in
`MainActivity.FOLEY_ASSETS`, so the crown push was silent; winding (`setTargetMinutes`) only buzzed.
- New `assets/audio/foley_crown_wind.wav` (40 ms) and `foley_crown_press.wav` (170 ms), cut with ffmpeg from the
  app's own original field recordings recovered from git: escapement tick `1bd8534:foley_dial_click.wav`, tactile
  switch `1bd8534:foley_switch_click.wav`, latch `e3b3316:foley_drawer_latch.wav`. Wind = tick pitched ×1.35 + pawl
  echo at 11 ms (−10 dB), peak −5 dB. Press = switch ×0.9 + latch ×0.7 low-passed (−8 dB) + spring return ×1.2 at
  92 ms (−9 dB). Not AI-generated. 
- `SoundEffect.crownWind` (new) plays once per minute the hand moves (`_windTick`; also stops the haptic firing on
  every pan event in calibration). `springButton` → `foley_crown_press.wav`.
- Spotted, NOT changed: since `711a2c9` `foley_dial_click.wav`, `foley_switch_click.wav` and `foley_drawer_latch.wav`
  are byte-identical (the latch sound); the original tick and switch recordings exist in `1bd8534`. `stepperPrint`
  (printing a slip) also has no native asset, so it is silent. Ask the owner before changing either.
- Device check: wind the dial (preset and calibration) → fine ratchet per minute; crown tap → press + spring return.

## 2026-10-09 (j) — v1.0.4 (versionCode 5) AAB built  (status: built + tagged `v1.0.4`; owner uploads to Play)

Owner approved the dev APK (island now expands with the progress bar and shows the minutes) and asked for the Play
update. `pubspec.yaml` 1.0.4+5 (`d2bfb44`). Built 16:11 with `scripts/build_test_apks.sh aab` (3.8 GB free):
`build_outputs/zykl-playstore-release.aab` (65.8 MB), `com.zykl.app`, 1.0.4 / versionCode 5, jarsigner verified,
signed with the upload key `27:5B:8E:D7…` (CN=RSQUARE, OU=ZYKL). Contains groups B, C, D and (i). Drift schema v11
migrates from any earlier install. Play Console: Android 16 Live Updates need no declaration
(POST_PROMOTED_NOTIFICATIONS is a normal permission); no new sensitive permission.

Release notes (en-US):
> Your timer now lives on the lock screen: on Android 16 it shows as a Live Update in the status bar, with the
> minutes left and a progress bar. Pause, resume or stop from the notification. New: auto-start the next phase,
> a Quick Settings tile, app shortcuts, desk clock mode, focus time per task slip, CSV export and backup/restore of
> your history. Widgets follow your theme and edition, and can be resized. Smoother dial and vinyl, and better battery
> life.

## 2026-10-09 (i) — Live Update chip shows minutes; owner feedback on the dev APK  (status: committed; NOT built)

Owner tested the dev APK (h): everything works, the Live Update shows in the phone's status island. Feedback:
- **No number in the island** → fixed: on Android 16 the countdown notification now sets `setShortCriticalText("24m")`
  (minutes left, ≤ 7 chars) and a `Notification.ProgressStyle` bar of the session for the expanded card. Built with
  `Notification.Builder.recoverBuilder` over the compat notification (androidx.core 1.13 has neither); re-posted on
  the existing minute tick in `startWidgetTick` (`refreshRunningNotification`). On a Pixel this replaces the live
  seconds chronometer in the chip by minutes; the notification itself keeps the chronometer.
- **Tap on the island should expand, not open the app**: not controllable by an app. The system / launcher decides
  what a tap on the chip does (screen record is a system chip). On most skins a long-press or a swipe down on the
  island expands it; the expanded card now has the progress bar and PAUSE / STOP.
- **Nothing on the AOD**: apps cannot draw on the AOD. Android 16 shows Live Updates there only where the OEM
  supports it (Pixel); other skins show at most the notification icon, depending on the AOD notification settings.
- **Dev APK rebuilt 15:58** (`build_outputs/zykl-developer-pro-universal.apk`, "ZYKL Dev", 66.8 MB; dex checked for
  setShortCriticalText/ProgressStyle). Built with a 3.5 GB cap while one Chrome window was still open (3.1 GB free).
- Device check after the next dev build: island shows "25m" → "24m" each minute; expanded card shows the bar.

## 2026-10-09 (h) — Group D: auto-start, QS tile, shortcuts, history files, focus per slip, English, widgets  (status: committed `7e2d320`..`0968694`; analyze 0, tests green; NOT built; needs a device check)

Review (d) section D, in the owner's order, with two changes from the owner: auto-start is a setting, and the app is
English only (no localization). Kotlin compiles; `flutter analyze` 0; full `flutter test -j 1` green (497 passed,
1 skipped). No APK/AAB built. Drift schema is now **v11** (v9 desk clock, v10 auto-start, v11 focus per slip).
- **D1 auto-start** (`7e2d320`): setting AUTO-START NEXT PHASE (Pomodoro Interval Engine; `auto_start_next_phase`,
  default off). At the end of a phase `start(auto: true)` (no button sound, the chime plays) restarts the native
  countdown in place, no stop. The native alarm now always tells a living Flutter `nativePhaseFinished` (→
  `resyncWithNative`), and with auto-start on (`EXTRA_AUTO_START_NEXT`) the service stays in the foreground until
  Flutter's START arrives (`finishIfIdle` after the chime / 6.5 s otherwise) — a backgrounded app may not restart a
  stopped FGS. App process gone: the phase ends in standby as before.
- **D2 Quick Settings tile** (`775cf94`): `ZyklTileService` "ZYKL Focus" = the widget toggle
  (`WidgetActionReceiver.toggleTimer`). Not an active tile: state + "FOCUS · N MIN" subtitle (API 29+) read from the
  widget prefs when the shade opens.
- **D3 launcher shortcuts** (`799ffd8`): dynamic (follow the dev-pro id): Start focus, Tasks, Analytics. Start focus
  carries a per-install token (`AppShortcuts`, prefs `zykl_shortcuts`) because the launcher activity is exported and
  external intents must not control the timer; Tasks/Analytics use `open_feature` ("analytics" added).
- **D4 history files** (`4c64ac8`): Settings → Telemetry → HISTORY FILES: EXPORT CSV, BACKUP (JSON format 1:
  sessions + slips incl. focusSeconds), RESTORE (merge: duplicates skipped, malformed ignored, foreign/newer files
  refused, never more than 5 active slips). System file picker via `com.zykl.app/backup` (SAF, no permission).
- **D7 focus per slip** (`3e9fe5b`): `tasks.focus_seconds`; each focus session counts for the top open slip when it
  started (finish, or abandon ≥ 1 min), even if stamped/torn meanwhile. Slip header "#01 // NOW · 50 MIN", minutes in
  the archive drawer. The dispenser refreshes on `AppDatabase.taskFocusChanges` (plain stream — drift `watch()` left
  timers that hung widget tests).
- **D5 English** (`7843c04`): a scan of every string in lib/, android/ and assets/ found one Indonesian string (the
  5-task limit exception); now English. Nothing else was Indonesian.
- **D6 widgets** (`0968694`): Material You corners (`@android:dimen/system_app_widget_background_radius` on 12+);
  Console / Focus Strip / Analog Dial follow the app's light/dark mode and edition (`widgetThemeSyncProvider` →
  `com.zykl.app/widget_theme` → `WidgetTheme` prefs; 12+ tints the chassis, older picks dark/light drawable);
  dispenser stays paper. All widgets resizable (min 110 dp; strip/dispenser 180 dp wide); dial bitmap drawn at the
  widget size (240–640 px) with the edition needle. Picker previews: `previewLayout` (12+) was already the live
  layout; no `previewImage` for ≤ 11 (would need rendered PNGs).
- Testing lesson: widget tests that touch a drift DB must end with `pumpWidget(SizedBox())` +
  `pump(100 ms)`, or `db.close()` waits forever (cost two 10-min hangs today). Run new test files with `timeout`.
- **Dev APK built 2026-10-09 15:21** for the owner's phone check (no AAB): `build_outputs/zykl-developer-pro-universal.apk`
  (66.8 MB, `com.zykl.app.devpro`, 1.0.3 / versionCode 4, debug key). Home-screen label is now **"ZYKL Dev"** (was
  "ZYKL DEV PRO", cut off by launchers; build.gradle.kts). Built after the owner closed Chrome (3.8 GB free).
- **Device checks**: auto-start on → focus ends, chime, break starts by itself (also with the screen off / app in
  background); QS tile toggles and shows minutes; long-press icon → 3 shortcuts work (Start focus from cold start);
  export CSV/backup to Downloads, restore on a clean install; run a focus with slips → "NOW · 25 MIN"; widgets in light
  mode + another edition, resize Console/Dial bigger and smaller, corners match other widgets on Android 12+.

## 2026-10-09 (g) — Group C: Live Update on the lock screen, paused card, desk clock mode  (status: committed `916028d`, `9920ef5`; analyze 0, tests green; NOT built; needs a device check, ideally an Android 16 phone)

Review (d) section C, options 1 and 2. Kotlin compiles; `flutter analyze` 0; full `flutter test -j 1` green (473 passed,
1 skipped). No APK/AAB built. No dependency bump: compileSdk is already 36.
- **C1 Live Update** (`TimerNotifications.kt`, `TimerForegroundService.kt`, manifest): the running countdown requests
  promotion with the extra `android.requestPromotedOngoing` (what NotificationCompat 1.17's `setRequestPromotedOngoing`
  writes; the SDK constant is only public from 36.1) + `POST_PROMOTED_NOTIFICATIONS` (normal permission, no prompt).
  It already met the rules (ongoing, title, standard style, not colorized, channel DEFAULT, no custom view), so on
  Android 16 it shows as a status-bar chip with the countdown and an expanded card on the lock screen / AOD. No
  `setShortCriticalText` on purpose: it would replace the live chronometer in the chip. The user can switch Live
  Updates off per app; then it is the normal notification. Older Android: unchanged.
- **Buttons**: running = PAUSE / STOP, paused card = RESUME / STOP (`WidgetActionReceiver.ACTION_NOTIF_*`). App alive →
  forwarded to Flutter as `pauseTimer` / `resumeTimer` / `stopTimer` (`appWidgetSyncProvider` routes them to
  pause/start/reset). App gone → the service pauses natively (`ACTION_PAUSE`, remaining from the boot-clock deadline),
  RESUME restarts it from the extras on the button, STOP stops it.
- **Paused card** (fixes A6 "nothing on the lock screen while paused"): `pausedTimerNotificationSyncProvider`
  (watched by the desk) posts it whenever the timer is stopped part-way (`pausedCardOf`) and clears it on start, reset,
  phase change and app start (a card from a session the app no longer knows). Not ongoing (swipeable), PUBLIC, id 1003.
  `ACTION_STOP` does not touch it (Dart pause = stop service + card); `ACTION_START` clears it.
- **C2 Desk clock mode**: setting "DESK CLOCK WHILE RUNNING" (System clearance card; Drift schema **v9**, column
  `desk_clock_mode`, default off; `.g.dart` regenerated). `DeskClockHost` (wraps the desk route in
  `takt_opening_screen.dart`): mode on + timer running → `FLAG_KEEP_SCREEN_ON`; 60 s without a touch → window brightness
  0.04 + 40 % black veil, desk shifts 3 px every minute (9 positions) against burn-in; the first touch only wakes (veil
  swallows it); app resume wakes too. Pause/finish/mode off → flag cleared, brightness back. `MainActivity` keeps
  separate claims for lockdown and desk clock on the keep-screen-on flag (`applyKeepScreenOn`).
- Not done: C3 DreamService (screen saver), C4 full-screen intent (Play restricts it). A settings shortcut to the
  system "Live Updates" toggle (`canPostPromotedNotifications`) could come later.
- Known, pre-existing: a session started natively while the app was closed (widget, or RESUME on a stale card) is not
  adopted by Flutter when the app opens later (Flutter only re-syncs a session it started itself).
- **Device checks**: Android 16 (Pixel / One UI 8): start focus → chip with countdown in the status bar, card on the lock
  screen and AOD; PAUSE from the lock screen → paused card "PAUSED · mm:ss LEFT", app shows paused; RESUME → counts on
  from the same time; STOP → card gone, app reset. Swipe the app away, then PAUSE / RESUME / STOP from the notification
  still work. Android ≤15: same buttons, normal notification. Desk clock: on, start a timer, don't touch → dims after
  1 min and moves slightly each minute, first tap only wakes; pause → screen times out normally; lockdown + desk clock
  → releasing lockdown keeps the screen on while the timer still runs.

## 2026-10-09 (f) — Group B: battery / performance fixes  (status: committed `391a5b4`..`6a9721c`; analyze 0, tests green; NOT built; needs a device check)

Fixes for review (d) section B. Kotlin compiles (`compileDebugKotlin --offline`); `flutter analyze` 0; full `flutter test -j 1`
green (461 passed, 1 skipped). No APK/AAB built.
- **B1 dial needle** (`chrono_dial_widget.dart`): the per-frame Ticker is gone; the needle notifier follows the
  controller's `remainingSeconds` (`ref.listen` + select), i.e. it repaints with the 250 ms clock instead of every frame.
- **B2 sensors** (`desk_canvas_screen.dart`, `parallax_controller.dart`): device gyro/accelerometer subscriptions are
  CANCELLED on `onHide` (pausing a sensors_plus stream keeps the hardware sensor on) and re-listened on `onShow`;
  injected test streams keep pause/resume. Touch/hover parallax respects the paused/opt-out state. Smoothing steps below
  `stepDeadband = 0.00008` no longer emit state (0.0002 broke the clamp convergence test).
- **B3 rebuilds**: dial tilt moved into `_DialTilt` / `_DialTiltShadow` (select on tilt only); `MaterialChassisBox`
  selects tilt only when `enablePerspective`, and light only when texture/glass rim is shown, quantised to 1/50
  (`_quantize`; the GlassRimPainter test uses `closeTo(.., 0.01)`); `IsometricDeskLayout` selects tilt only.
- **B4 vinyl** (`vinyl_deck_painter.dart`, `vinyl_player_widget.dart`): `VinylDeckLayer { all, base, disc, arm }`. The
  widget stacks base (static), disc (painted once in a RepaintBoundary, spun by `Transform.rotate` keyed
  `vinyl_disc_spin`, pivot `Alignment(-0.12, 0)`) and arm (repaints only while it moves). `layer: all` stays for stills.
  Tests read the spin angle from the Transform matrix.
- **B5 media telemetry**: the media notification shows "N MIN" (minutes left, rounded up) and `_syncMediaTelemetry` only
  pushes when phase, cycle or the minute changes (was every second). NOT done: stopping the Dart 250 ms clock while
  backgrounded (too risky for the phase-end logic; the foreground service owns the real deadline anyway).
- **B6 widgets** (`TimerForegroundService.kt`, widget providers, `takt_appwidget_focus_strip_4x1.xml`): the widget tick
  runs on minute boundaries of the remaining time (+20 ms) instead of every second, plus once on `SCREEN_ON` (receiver
  registered only while ticking). New pref `KEY_END_ELAPSED` (elapsedRealtime of the phase end, 0 when stopped, cleared in
  `stopWidgetTick`). Focus Strip: "FOCUS // " + a count-down `Chronometer` (`widget_status_chrono`) the launcher ticks by
  itself; falls back to static mm:ss if no end time is known (state pushed by the app). Analog dial: "N MIN", redrawn per
  minute. Console widget: only on start/stop (it has no countdown).
- **B7** plaques decode at display size (`cacheWidth = size × devicePixelRatio`; rsquare_logo 2000 px, zykl_icon 512 px).
  Tests unwrap `ResizeImage` via `_assetName`.
- **B8** (5 s opening) left as is: product decision.
- **Device checks**: run a 25-min session: dial needle moves smoothly, tilt still works, no jank; leave the app (home) →
  sensors stop (battery stats / no parallax drift on return); vinyl spins smoothly, arm drops/lifts; Focus Strip widget
  counts down every second, Analog dial widget shows "25 MIN" → "24 MIN" at the right time, screen off/on refreshes it;
  stop/finish → strip shows "STANDBY // READY" and the Chronometer stops; media notification shows "N MIN".

## 2026-10-09 (e) — Bug group A fixed (alarm, widgets, tear line, reduce motion)  (status: code done, analyze 0, tests green; NOT built; needs a device check)

Fixes for review (d) section A. Kotlin compiles (`compileDebugKotlin --offline`); `flutter analyze` 0; full `flutter test -j 1`
green (461 passed, 1 skipped). No APK/AAB built.
- **A1 alarm cut off** (`TimerForegroundService.kt`): one `COMPLETION_HOLD_MS = 6500` for the teardown safety net and the
  completion wakelock (was 3500 ms < zen gong 4.2 s / tibetan bowl 3.6 s); the chime `MediaPlayer` now has
  `setWakeMode(PARTIAL_WAKE_LOCK)`. The completion listener still stops the service as soon as a chime ends.
- **A2 widget check-off**: `WidgetActionReceiver` writes `completed_at` in Unix seconds (`/ 1000`, Drift's default).
  `AppWidgetService.onWidgetTaskToggle` (new stream with `taskId` + `isCompleted`) → `appWidgetSyncProvider` →
  `ReceiptRunnerController.applyExternalCompletion(id, isDone)`: mirrors the check-off into the in-memory list (no stamp
  sound) and rewrites it through Drift, so the active-task stream and the next widget sync agree instead of reverting.
- **A3 widget timer**: with the app process alive (also backgrounded), the toggle only forwards `toggleTimer` to Flutter,
  which starts with the real profile/chime/cycle and truly PAUSES (no more double toggle / reset). With the app gone, the
  native start uses the app's last `profile_name` / `alarm_chime_id` / `cycle_count` (new widget prefs keys written by
  `updateAllWidgetData`) instead of "CLASSIC 25/5" + braunBell + cycle 1; there it still stops (no Flutter state to pause
  into) — the label still says PAUSE. Widgets get today's real cycle count + `dailyGoalCycles` as target; the 4 LEDs show
  the share (`TaktAppWidgetProvider.litLeds`, goal 4 = one LED per cycle).
- **A4 tear line**: `AnimatedReceiptStrip` paints only its own drag (`currentTearProgress` param removed); the provider
  still receives the progress (tested), its per-frame cost is in group B.
- **A5 reduce motion**: opening→desk route (900 ms → 0), instrument `AnimatedSwitcher`, flip digits, receipt extrusion
  (decided in `didChangeDependencies`), crown press/pull and ink stamp durations → 0 when animations are disabled.
- **A6**: manifest FGS subtype text now says "home-screen widgets" (if the Play Console special-use declaration quotes the
  old text, update it there too). `isLockTaskPermitted` returning true is correct (plain screen pinning) → comment only.
  The "paused" lock-screen notification is part of the C1 Live Updates work, not done here.
- Tests: new `applyExternalCompletion` (state + no sound; persisted with a sane `completedAt`), `onWidgetTaskToggle`
  parsing; payload tests updated for `profileName`/`alarmChimeId`/`cycleCount`; the old "quadrant" test now asserts the
  real count (7 → 7) and the goal as target.
- **Device checks**: background the app, finish a session with Zen Gong → full ring; check a slip on the Task Dispenser
  widget with the app open and closed → stays checked, archive order sane; widget START/PAUSE with the app backgrounded
  → real pause, correct preset; daily goal 6 → LEDs fill by share; Reduce motion on (Settings → Accessibility) → no
  entry/switch/roll animations.

## 2026-10-09 (d) — App review: bugs, battery, lock screen / AOD plan  (status: review; group A fixed in (e), group B in (f), group C (1, 2) in (g), group D in (h))

Read-only review (3 parallel code audits + spot checks by the agent). Verified items are marked (✓ checked in code).

**A. Bugs (small, fix first)**
1. ✓ Alarm cut off when the app is in the background: `TimerForegroundService.onTimerFinished` posts a 3500 ms
   `stopSelf()` teardown (line ~364) and a 3500 ms wakelock; `onDestroy` releases the MediaPlayer. zen_gong 4.2 s and
   tibetan_bowl 3.6 s get cut (tubular_chime 3.2 s is borderline). Fix: teardown/wakelock = chime length + ~1.5 s,
   `MediaPlayer.setWakeMode(PARTIAL_WAKE_LOCK)`.
2. ✓ Widget task check-off writes `completed_at = System.currentTimeMillis()` (`WidgetActionReceiver.kt:137`) but Drift
   (default, no build.yaml) stores DateTime as Unix SECONDS → far-future dates, archive order broken. Also the
   `toggleTask` message to Flutter has no Dart handler, so the in-app list stays stale and the next widget sync can undo
   the check-off.
3. Widget timer: "⏸ PAUSE" actually stops and resets (`WidgetActionReceiver.kt:401-416`); start hard-codes
   "CLASSIC 25/5" + braunBell + cycle 1 (`:383-385`); possible double toggle with Flutter `toggleTimer`; cycle LEDs fixed
   at 4 instead of `dailyGoalCycles`.
4. Tear drag: every receipt strip paints the shared `currentTearProgress` (`animated_receipt_strip.dart:128-131`), so all
   slips show the tear line while one is dragged.
5. Reduce-motion gaps: desk entry transition, instrument AnimatedSwitcher, flip digits, receipt extrusion, crown/stamp.
6. Pausing removes the countdown notification (nothing on the lock screen while paused); `isLockTaskPermitted` always
   returns true; manifest FGS subtype text mentions "lock-screen widgets" (widgets are home_screen only).
   Checked, NOT a bug: `isProSimulated` defaults to true in the DB, but release builds force PRO false
   (`settings_controller.dart:167`).

**B. Battery / performance**
1. ✓ Dial hand Ticker repaints every frame while running (`chrono_dial_widget.dart:46-56` → painter `repaint:`), for a hand
   that moves ~0.17 px/s (≈90k–180k frames per 25 min, 3 blurred strokes each). Repaint at 1 Hz instead.
2. ✓ Gyro + accelerometer (~30 events/s, parallax on by default) never pause in the background (AppLifecycleListener has
   only onResume, `desk_canvas_screen.dart:79-85`); deadband 0.0001 before the low-pass; touch-move parallax ignores the
   opt-out (`:349-370`).
3. Parallax watches the whole provider in `isometric_desk_layout`, `chrono_dial_widget`, every `MaterialChassisBox` →
   desk transform + dial rebuild ~30×/s. Use `select`/listenables on small subtrees.
4. Vinyl deck repaints the whole static scene (blurred shadows, gradients) every frame; only the disc rotates. Split
   static painter + rotating cached disc layer.
5. A media notification is re-posted every second while the timer runs, even without vinyl (`_syncMediaTelemetry` →
   `MediaNotificationService ACTION_UPDATE_TIMER`); Dart 250 ms clock keeps running in the background.
6. Widgets: 1 Hz Handler redraws a 320×320 bitmap + writes SharedPreferences every second, no screen-state check; use
   `RemoteViews.setChronometer` (count-down) and minute-level dial updates. Console widget updated for nothing.
7. `rsquare_logo.png` 2000×2000 decoded for a 22–36 px plaque (≈16 MB); add `cacheWidth` or ship a small asset.
8. Opening ≈5.1 s on every cold start (product decision from 10-01 (f); could shorten after first launch).

**C. Lock screen / "AOD" (owner question)** — third-party apps cannot draw on the system AOD itself. Realistic options:
1. **Android 16 Live Updates** (recommended): promote the existing countdown notification (already ongoing, PUBLIC,
   chronometer countdown, no custom view). Needs `POST_PROMOTED_NOTIFICATIONS`, `setRequestPromotedOngoing(true)`
   (androidx.core ≥1.17; project has 1.13.1 → bump, or platform `Notification.Builder` behind SDK 36),
   `setShortCriticalText`, channel not MIN. Shows as a status-bar chip and expanded on the lock screen (AOD on supported
   devices). Add Pause/Stop actions and keep a "paused" notification. Older Android keeps today's notification.
2. **Desk clock mode** (all Android versions): optional "keep screen on while running" with an OLED-dark, dimmed dial,
   pixel shift against burn-in; best while charging. `setShowWhenLocked` only if the owner wants it over the keyguard.
3. Optional: a `DreamService` (screen saver while charging/docked) showing the dial.
4. Full-screen intent at the end of a session: Play restricts `USE_FULL_SCREEN_INTENT` to alarm/calling apps (Android
   14+); treat as risky, not planned.

**D. Feature gaps (nice to have)**: auto-start next phase; Quick Settings tile; launcher shortcuts; file export/backup of
history (only clipboard today); Indonesian localization (strings hard-coded, mixed EN/ID); widgets: Material You
corners/colors, light/dark + edition theming, real picker previews, `minResize*`; per-task time tracking.

Suggested order: A1–A4 → B1–B3, B5–B6 → C1 + C2 → rest. Every fix needs `flutter analyze`, `flutter test -j 1` and a
device check; no APK/AAB unless the owner asks.

## 2026-10-09 (c) — HD feature videos (Dispenser, Vinyl, Dial, Editions+Analytics) + Konten baru captions  (status: videos done; captions revised; film_capture + compose committed `463e858`, `7ce1c1a`, `624ffbe`)

- **Editions v2 (owner: show that the whole chassis changes, with a light pass):** gallery (Bauhaus) → dial montage
  Brass / Walnut / Indigo → Walnut (dark) on Dial, Tasks, Vinyl → real tap on the DARK/LIGHT pill → Bauhaus Heritage
  (light) on Vinyl, Tasks, Dial. Three slips are added in code before the first frame (`runner.addTask` via runAsync +
  `settle`) so the dispenser isn't empty. 31.7 s; shots EDITIONS, DIAL, then one steady `TOUR` (0.16–0.82) frame for both
  tours so the dispenser and turntable read large without the camera moving per tab. B11 caption updated (364 chars,
  "restyles the whole instrument"). Committed `624ffbe`.
  **Exception to the no-music rule (owner, 2026-10-09): the Editions video only** gets a bed of ZYKL's own recording
  "Warm Tape & Felt Piano" (`assets/audio/vinyl_warm_tape.ogg`, -7 dB, 2 s fade in, 3 s fade out before the bell,
  loudnorm -16 LUFS), because that clip is almost silent otherwise. Muxed after compose with ffmpeg (no re-render);
  the silent cut is kept as `Konten baru/feature_videos/ZYKL_Feature_Editions_4x5_no_music.mp4`. All other demo/feature
  videos stay without music; never add a bed to a clip that already plays a vinyl soundscape. B11 tip names the track.
- **Lockdown feature video done** (owner go-ahead): the Claude-chat `feat_lockdown` test passed unchanged (DND pre-flight
  does not get in the way under FilmFocusLockService; 5.25 s hold releases). `ZYKL_Feature_Lockdown_4x5.mp4` 17.1 s, one
  LOCK shot 3.0–11.9. In Konten baru it posts as **B8 (Mon 19 Oct, "Meet Monastic Lockdown.")**: same caption (it already
  described the 5-second hold), format Video, `08_Oct19_feature_lockdown.mp4`; the old PNG is in `_replaced_by_feature_videos/`.
  Konten baru now has 6 HD feature videos: B4 Dial, B8 Lockdown, B11 Editions, B12 Analytics, B18 Vinyl, B25 Dispenser.
- **Sound decision (owner A/B, 2026-10-09): no background music/bed in demo or feature videos**, only the app's own
  sounds. Test files: `Konten baru/AB_test_backsound/` (A = as is, B = quiet piano bed from 0 s); A won.
- **Owner follow-up (same day): Editions and Analytics split into two videos.** `feat_editions` now = equip Bauhaus
  Heritage once through the gallery (how), then a dial montage while it runs: Raw Brass → Walnut → Titanium → British
  Racing Green → Indigo, swapped in code via `deskPreferencesControllerProvider.notifier.setHardwareEdition` every 2.2 s
  (26.0 s video; shots EDITIONS + one long DIAL hold). The first attempt (4× `_equip`) spent most of 31 s in the settings
  sheet. New `feat_analytics`: desk plate → telemetry slip → Focus Analytics DAY / WEEK / MONTH (15.5 s; shots TELEMETRY +
  STATS). In Konten baru: B11 = editions-only caption (366 chars); **B12 (Fri 23 Oct, Principle) now posts the analytics
  video** with a privacy caption (331 chars; the old text said "No analytics", which clashed with the feature: now "no
  tracking"); `12_Oct23_data_stays_here.png` moved to `_replaced_by_feature_videos/`.
- **Videos** (all captured from the real Flutter widgets at 3× = 1152×2400, composed 1080×1350 @60 fps with the app's own
  sounds on the exact frames): `promo/Konten/Konten 3/feature_videos/ZYKL_Feature_{Dispenser,Vinyl,Dial,Editions}_4x5.mp4`
  (20.3 / 17.2 / 19.6 / 20.3 s). Lockdown is on hold (owner: not yet).
- Capture recipe used (owner keeps Chrome open, so a tighter cap than run_content.sh's 4 GB; peak RSS was only ~0.7 GB):
  `systemd-run --user --scope -p MemoryMax=3000M -p MemorySwapMax=256M -p CPUQuota=200% nice -n 19 flutter test
  film_capture/content_clips_test.dart --plain-name "content feat_<x>" --dart-define=FILM_DIR=$HOME/.cache/zykl-film/content
  --dart-define=FILM_PR=3 --dart-define=FILM_HIDE_DEV_TOOLS=true` (smoke first with FILM_PR=1 and content_smoke), ~3 min
  each; then `compose.py feat_<x> --cues` → SHOTS → `--still` check → `--out`.
- `content_clips_test.dart`: new `feat_dial` (presets 50/10 → 15/3 → 25/5, CUSTOM + crown 40/8, start) and
  `feat_editions` (settings gallery → equip Mid-Century Walnut, desk plate → telemetry slip → analytics WEEK, MONTH).
  `_seedWeek` dates history from the REAL `DateTime.now()`: the DB/analytics use `DateTime.now()` while FilmScene freezes
  package:clock at 2 Oct 2026, so a clock-based seed showed an empty week on 9 Oct. `_period()` helper for the tabs.
  The Claude-chat `feat_dispenser` / `feat_vinyl` tests ran unchanged and pass (tear swipe really archives the slip).
- `compose.py`: SHOTS for all four (calm camera: few long holds) and regions `PLATTER` (turntable card) and `EDITIONS`
  (settings carousel). Note: the mockup status bar draws "9:41" (iPhone-style) in every demo; left as is for consistency.
- **Konten baru** (owner: base = the OLD 8 Oct docs, not Konten 3):
  - `ZYKL/media/`: `04_Oct15_feature_dial.mp4`, `11_Oct22_feature_editions.mp4`, `18_Oct29_feature_vinyl.mp4`,
    `25_Nov05_feature_dispenser.mp4`; replaced PNGs moved to `ZYKL/media/_replaced_by_feature_videos/`. Copies of the four
    masters in `Konten baru/feature_videos/`.
  - `Founder/images/`: 11 images replaced by the Konten 3 versions (ZYKL mark + @zykl.app, no personal name, owner's
    earlier request); old ones in `Founder/images/_old_with_personal_name/`. f29–f35 (Konten 3 only) not added: the old
    founder doc ends on 8 Nov.
  - `ZYKL/zykl-threads-pack-3-ZYKL.docx`: Thursdays B4/B11/B18/B25 are now "Feature video" posts (captions 262/406/278/315
    chars), calendar + weekly rhythm + intro updated, B19 "Android 7.0 and newer". `Founder/...FOUNDER.docx`: F17 (Wed
    28 Oct) is now a behind-the-build post about the HD clips that teases B18 (387 chars). Originals in
    `Konten baru/_arsip_sebelum_revisi_09okt/`. Edited by unzipping and rewriting run texts (script in the agent
    scratchpad; docs were docx-js output, one run per paragraph). The old founder doc still has 5 yellow placeholder
    lines (e.g. "[Day 14 done / Day N of 14]") the owner must fill; the root `zykl-threads-pack-3-brand-founder-en.docx` is
    the even older combined draft and was not edited.

## 2026-10-09 (b) — Website film updated to the 44 s remaster  (status: pushed `43dbc1e` + `158d8f2`, verified live)

- Web cuts from the four remaster masters with `promo/Video Motion Remaster/source/web_cuts.sh` (same recipe as the v3
  `composite.sh` web(): 720p/30 fps, CRF 27 ≈ 400 kbps, AAC 96k, poster at 00:14 = the "Pull the crown" scene) →
  `zykl.app/public/video/zykl-promo-{dark,light}[-portrait].{mp4,-poster.jpg}`, 2.6–2.8 MB each, 44.01 s.
- `FilmSection.tsx`: "40" → "44" in the header label, play button, aria labels and doc comment. `FILM_VERSION =
  "?v=2026-10-09"` appended to the 8 video/poster URLs, because `/video/*` is cached 30 days under fixed names (returning
  visitors would keep the 40 s cut and the dark/light twins could differ in length). **Bump it on every re-cut.**
- Verified live: the four mp4s served by Cloudflare are byte-identical to the local cuts (44.01 s); the version string is
  in the live page chunk (the poster is client-rendered, so it is not in the HTML).
- **Range requests fixed (website `27f517a`, live).** Cause: Workers Static Assets ignore `Range` and always send the whole
  file with 200 (on zykl.app and on workers.dev alike); iOS Safari needs 206 to play <video>. `wrangler.jsonc`
  `run_worker_first` now also has `/video/*` and `/audio/*`; `worker/index.js` `serveMedia()` fetches the asset without
  Range and slices one byte range (206 + Content-Range, 416 + `bytes */size`, multi-range → whole 200, HEAD/full 200 with
  Content-Length + Accept-Ranges; 304/404 pass through). Do NOT `export` helpers from the Worker module (named exports are
  read as entrypoints). Tested: 10 Node cases with a fake ASSETS binding; live curl 206/416 with bytes identical to the
  local file, audio 206, `/` 200, `/get` 302; Chromium plays and seeks to 30 s in 0.8 s (206 in the network log).
  Not tested on a real iPhone/Safari yet (owner).

## 2026-10-09 — Threads Content Pack 3 (both accounts) + feature videos; HD Flutter feature capture prepared  (status: content delivered to `promo/Konten/Konten 3/`; capture scripts written but NEVER RUN, nothing committed)

Done in a Claude cloud session (Cowork). It had no Flutter and no shell on this PC, so the agent only wrote files. Next agent: run, fix and commit.

**Content pack (`promo/Konten/Konten 3/`, untracked like the other renders in `promo/Konten`; keep mp4/png out of git):**
- `ZYKL/zykl-threads-pack-3-ZYKL.docx`: @zykl.app, 35 posts, 12 Oct–15 Nov 2026 (5 weeks, one a day). `ZYKL/media/` has
  22 PNG (1080×1350), the 8 Konten 1 demo videos and 2 feature videos, all named in posting order `NN_MonDD_slug`.
- `Founder/zykl-threads-pack-3-FOUNDER.docx`: @rickyprayasa, 35 posts, 12 Oct–15 Nov. `Founder/images/` has 18 PNG.
  F29–F35 (9–15 Nov) are a Gen Z "My setup" week (studying, coding, admin, languages, writing, creative, reading).
  Founder images carry the ZYKL mark and @zykl.app only, no personal name (owner request).
- Every caption placeholder is filled from this log. Guesses the owner must check: tester/day counts (F8, F15, F22, F28),
  morning routine (F5), RSQUARE one-liner (F12).
- Price everywhere: "US$4.99, or Rp 69.000 in Indonesia". Old "BRAUN" labels in recordings were replaced by the current
  "ZYKL TP-01" / "MODERNIST CLASSIC".
- Sources to rebuild docx/images: `Konten 3/_source/` (see its README: `posts.js`, `brand5.js`, `build.js`, `img/gen.py`).
- Stale files the owner should delete: `Konten 3/ZYKL/media/18_Oct29_record_spins.png`, `25_Nov05_torn_edge.png`,
  `Konten 3/ZYKL/images/`, `Konten 3/images/`, `Konten 3/zykl-threads-pack-3-brand-founder-en.docx`.

**Feature videos (new series: one feature per video, same look as the Konten 1 demos, Thursday slot on @zykl.app):**
- Done from device screen recordings (lower quality, owner wants HD instead): B18 Thu 29 Oct `18_Oct29_feature_vinyl.mp4`
  (`New Vinyl Dark.mp4`), B25 Thu 5 Nov `25_Nov05_feature_dispenser.mp4` (`Dispenser Light.mp4`). compose.py keys
  `rec_vinyl` / `rec_dispenser`; frame prep in `Konten 3/_source/feature_video/`.
- **HD from Flutter (NOT RUN YET):**
  - `film_capture/content_clips_test.dart`: new tests `content feat_lockdown` (crown → LOCKDOWN → hold unlatch 5.25 s →
    released), `content feat_dispenser` (light: print 3 tasks → stamp first → swipe tear), and `content feat_vinyl`
    (Kyoto Bamboo → needle → Debussy, then platter).
  - `film_capture/run_features.sh [lockdown dispenser vinyl]` runs `run_content.sh feat_<x>` (3×, cgroup) and then
    `promo/Konten/demo/compose.py feat_<x>`. Output goes to `promo/Konten/Konten 3/feature_videos/ZYKL_Feature_<X>_4x5.mp4`.
  - `compose.py`: `feat_*` entries have `shots=[]` (whole phone, no zoom). After the first capture, run
    `compose.py feat_<x> --cues` and add SHOTS like the demos (regions DIAL / DIAL_LOCK / LOCK / SLIP / DISP / DECK).
  - Untested guesses to check first: `find.bySemanticsLabel('Lift tonearm')` after the needle drop (vinyl), whether a
    swipe on `AnimatedReceiptStrip` tears in the test (dispenser), and the Lockdown hold time.
- `film_capture/film_scene.dart`: added `FilmScene.settle(seconds, {step})` (advance without recording) and
  `FilmScene.still(path)`. `film_capture/stills_test.dart` + `run_stills.sh`: 22 HD stills (dial in all 12 editions,
  dispenser, vinyl, lockdown) plus a JSON of component rects, for social images. Not run yet either.

**Next steps:**
1. `bash film_capture/run_features.sh lockdown` → fix any test failure → time SHOTS from `--cues` → re-compose.
2. Then `dispenser` and `vinyl`. Replace the B18/B25 videos (same filenames) and put Lockdown in a Thursday slot
   (`Konten 3/_source/brand5.js` → `FEATURES`, rebuild the ZYKL docx with `build.js`).
3. `flutter analyze` and commit the `film_capture/` + `compose.py` changes (owner OK first).

## 2026-10-08 (f) — Pricing: USD 4.99 base + Rp 69.000 Indonesia; website copy fixed  (status: owner set Play prices; website pushed `2ad3501`, verified live)

- Problem (owner): with IDR 69,000 as the Play base price every other country was converted from rupiah (e.g. USD 3.86),
  so the dollar price drifted down. Fix (owner did in Play Console → `studio_pro_lifetime` → Set prices): all regions
  from **USD 4.99**, then **Indonesia overridden to IDR 69,000**. Prices only change again if someone presses "update
  exchange rates".
- Website (`zykl.app`, commit `2ad3501`, auto-deployed): every "Rp 69.000, about $4.99" → "US$4.99, or Rp 69.000 in
  Indonesia" (HonestSpecs, FAQ, Terms, OwnershipFaq, changelog); JSON-LD has a USD 4.99 offer plus the IDR one
  (`eligibleRegion: ID`). Android support corrected to **7.0–16** (app `minSdk` = 24 via `coerceAtLeast(24)`, target 36;
  Play shows "API levels 24+"): HonestSpecs, FAQ, SpecsMatrix, PlayStoreCta, JSON-LD `operatingSystem`. The SpecsMatrix
  note no longer claims testing on specific Android versions. "under 20 MB" kept: Play download is ~13 MB.
- Not built locally (a promo render was using the RAM; files were parse-checked with the TypeScript parser instead);
  Cloudflare built it fine, live HTML checked with curl. The site still shows `V1.0.0` on purpose until the public release.

## 2026-10-08 (e) — Promo Remaster: 8 s Dial scene fixed, polish pass, new 44 s music  (status: 540p full preview + music c/d/e awaiting owner review; masters NOT rendered)

Owner decision (2026-10-08): keep the film at **44 s** (not 40 s, so it isn't rushed); regenerate the music so nothing
repeats. Supersedes the 10-05 "4 s Dial scene / 40 s" plan. All files are in `zykl.app/promo/` (git-ignored).
- Found: `anim.js` had been edited on 10-05 (8 s `dialScene`, 12–20 s) but was never rendered and was broken: `#s4c` stayed
  `display:none`, so the crown phone + copy were invisible for 12–17 s, and the analog phone sat LEFT (Lockdown is RIGHT →
  jump). Backup of that state: `source/anim_2026-10-05_dial8s.backup.js`. No backup exists of the anim.js behind the
  approved 10-02 Dark 16:9 (its MP4 is safe).
- Rewrote `dialScene()`: crown phone LEFT (starts in a 1.42× macro on the crown, one ease-back 0.6–2.6 s), copy +
  counters RIGHT; 4.25–5.65 s the phone glides LEFT → RIGHT with a sheen while crown → analog clips crossfade; analog =
  the v3 S4 layout (phone x=134, ry −13, copy LEFT), which is exactly where Lockdown starts at 20 s. Portrait keeps the
  phone in place (crossfade only) — 9:16 NOT checked yet.
- Music: `promo/scripts/generate_zykl_promo_audio_v3_44s.py` (ElevenLabs `/music`, composition plan 11 × 4 s @ 120 BPM; the
  Dial scene gets two distinct sections "Groove A Crown" / "Groove A Analog"). Output `scripts/zykl_promo_audio_v3_44s/
  music_{a,b}.mp3` (take b fell back to the plain prompt after a timeout, so it is less grid-locked). Mix:
  `source/mix3_44s.py SFX_DIR MUSIC.mp3 OUT.wav` = mix2 cues, +4 s after 15.9 s, plus a soft glide whoosh (16.25 s) and three
  1 Hz escapement ticks (17.6/18.6/19.6 s) → `source/audio_remaster_44s_v3{a,b}.wav`. The old `audio_remaster_44s.wav`
  (with the duplicated bars) is untouched.
- Preview: `Video Motion Remaster/PREVIEW_Dial_10-22s_Dark_16x9_music_{a,b}.mp4`.
- **Polish pass (owner: "masterpiece", 2026-10-08 afternoon)** after reviewing stills of the whole film:
  zooms shrunk so the phone body never leaves the frame (lockdown 1.3 → 1.14, vinyl 1.25 → 1.12 in `sceneZooms`);
  UNIT numbering now Dial 01 / Lockdown 02 / Dispenser 03 / Turntable 04 (`index.html` labels + `.numeral`);
  small copy ≈1.4× for phone viewing (`.lab` 2.5rem, `.row` 2.6rem, `.rows`/`.ticker` 70rem wide, `.ename`, `.badgeM span`,
  `.counter span`, `.slots span`). Backup: `source/index_2026-10-08_pre-polish.backup.html`. Verified with stills in
  16:9 and 9:16 (portrait Dial scene = crossfade in place, looks fine).
- **Music, round 2.** Owner picked take b for its audible clock tick, but b (loose prompt) had the hit at 4 s instead of
  8 s and went silent at 40 s. The plan now asks for a clock tick on every beat for the whole piece, a quiet Lockdown
  breakdown and "no silence before the end"; the generator retries the plan 3× and never falls back (`python3
  generate_zykl_promo_audio_v3_44s.py c d e`). Measured (4 s RMS): **c** = cleanest arc (silent chaos, hit at 8 s, level
  to 42 s); **e** = same with a louder second half; **d** = quiet until 12 s. Mixes: `source/audio_remaster_44s_v3{c,d,e}.wav`.
  Agent recommendation: c.
- Preview for the owner: `Video Motion Remaster/PREVIEW_Full_44s_540p_music_{c,d,e}.mp4` (960×540 render of the full
  film, same layout as 1080p since everything scales with `R`).
- Next after the owner picks a take: set that wav in `render_chunks.sh` (currently still `audio_remaster_44s.wav`!) →
  Dark 16:9 → Light 16:9 → Dark 9:16 → Light 9:16, one at a time.
- **Owner picked music take b** (`audio_remaster_44s_v3b.wav`; `render_chunks.sh` now muxes it). Owner flagged 3 clicks in
  the Analog half with nothing being tapped: those were my 1 Hz `tick` cues → removed.
- **Analog half now demos the presets** (owner idea): new capture `clip presets {dark,light}` in
  `film_capture/clips_test.dart` (timer idle so the cassette keys are live: 25/5 → 50/10 → 15/3 → back to 25/5 for the
  Lockdown hand-off), 156 frames, taps at frames 31/67/103; frames converted with `Video Motion v4/source/prep_frames.py`
  (manifest backup `frames/manifest_2026-10-08.backup.js`). `anim.js`: `ph4` uses `presets`, `KN.presets` lands the taps at
  17.45 / 18.25 / 19.05 s, and the DEEP FOCUS / SHORT REST / LONG RECOVERY rows switch with each press (short accent glow).
  The mix has a soft `ui_click` (−13) on each of those three presses instead. (`anal` = analytics, not analog; unused.)
- Preview: `PREVIEW_Dial_10-22s_Dark_16x9_v3b.mp4`. Masters still NOT rendered.
- **Polish round 3 (owner OK'd all four suggestions, 2026-10-08; English only; keep the Google Play badge):**
  1. Preset copy: label `UNIT 01 // PRESET CASSETTE`, headline "Classic. Monastic. / Sprint." (was "Analog hands. A calmer
     rhythm.", which repeated "rhythm" after the crown line), first row `PRESET CLASSIC→MONASTIC→SPRINT→CLASSIC`
     switching with the other rows (`PRESET_VALS`).
  2. Hook: `chipT0()` lands six notifications in the first 0.3 s (film opens mid-chaos); the mix uses the same curve +
     a buzz at 0.02 s.
  3. ~~Vinyl sound moment~~ (music duck + app stylus + `vinyl_warm_tape.ogg` at the 26.27 s needle drop) was tried and
     **rejected by the owner** ("breaks the promo mood"). Vinyl keeps the v2 `needle` cue at the scene start (24.18 s).
  4. **Session order:** Dial 12–20 → Dispenser 20–24 → Vinyl 24–28 → Lockdown 28–32 → Editions → Ownership → Outro.
     Done in `SEGS` (slot 4/5/6 = s5/s6/s4b) + the GRID visibility rule in `renderOld`; hero dial behind Lockdown now
     fades in (`.16 * seg(t, 40, 40.8)`); UNIT numbers Dial 01 / Dispenser 02 / Turntable 03 / Lockdown 04; lockdown zoom
     1.14 → 1.06 (the scene-out scale stacks on it and cropped the phone top).
  New mix script `source/mix4_44s.py SFX_DIR APP_AUDIO_DIR MUSIC OUT` (explicit per-scene cues; mix3 is obsolete) →
  `audio_remaster_44s_v4b.wav` (music b); `render_chunks.sh` muxes v4b. Backups of the pre-round-3 state:
  `source/*_2026-10-08_presets.backup.*`. Verified with stills 16:9 + 9:16. Preview: `PREVIEW_Full_44s_540p_v4.mp4`.
- **Owner approved the 540p preview (2026-10-08).** Old 10-02 masters moved to `Video Motion Remaster/previous_2026-10-02/`.
  **Dark 16:9 master rendered 11:40** → `ZYKL_Promo_Remaster_44s_EN_Dark_16x9.mp4` (1920×1080, 60 fps, 2640 frames, 44.0 s,
  12.7 Mbps, AAC from `audio_remaster_44s_v4b.wav`; seams at 11/22/33 s checked with a tblend frame-difference pass, no
  freeze/jump). Awaiting owner review; then Light 16:9 → Dark 9:16 → Light 9:16, one at a time (`./render_chunks.sh <variant>`).
  Note: the 540p preview looks soft on the phone UI; that is the preview resolution only (1080p is sharp).
- **Owner approved Dark 16:9 ("Masterpiece!!", 2026-10-08) and asked for the rest.** Light stills checked first (the dim
  phone in Ownership is the app's own modal scrim behind the light analytics dialog: correct). Old 10-02 chunk caches
  were deleted (otherwise `render_chunks.sh` skips `.done` parts and reuses old picture), then Light 16:9 → Dark 9:16 →
  Light 9:16 rendered back to back in one sequential loop (logs `~/.cache/zykl-film/render_remaster_<variant>.log`).
  If interrupted: re-run `./render_chunks.sh <variant>` (resumes per chunk). Light masters are large (~140 Mbps at
  crf 14 because of the grain on a light background); make a lighter delivery encode if needed.
- **Owner review of the new masters found 3 bugs → ALL FOUR masters re-rendered** (Light 9:16 run was stopped; old
  Light 16:9 / Dark 9:16 from this morning are superseded):
  1. Portrait crown too small: `growPhone` caps portrait zoom at 1.18; it now takes a per-call cap and the crown macro is
     2.1× in portrait (v=.28, eases back .9–2.6 s). 16:9 unchanged (1.42×).
  2. Glitch at 27–28 s (all variants, incl. the approved Dark 16:9): Editions (`s7`) still crossfaded in at the end of
     Vinyl, as in the v3 order. GRID rule now hides `s7` while `NT < 27.8`.
  3. Portrait Editions labels overlapped the lower phones (labels were enlarged 1.4×) and then the footer HUD: phones 29 →
     24 wide, rows y 81/146 → 77/143. Checked dark + light stills.
  Queue: dark_16x9 → dark_9x16 → light_16x9 → light_9x16 (sequential).
  4. Tear SFX (owner): it played at 21.95 s (the v3 overlay timing) but the slip only leaves the phone's dispenser at
     ~23.1 s (clip frames 169–183 → 23.03–23.27 s; checked frame by frame). `mix4_44s.py` tear cue → 23.08 s; wav rebuilt
     before the re-render queue reached its mux step, so all four masters carry it. Audio-only fixes never need a video
     re-render: re-mux the chunk list in `~/.cache/zykl-film/render_remaster/<variant>/list.txt` with the new wav.
  5. **My regression:** the portrait-editions edit appended a `//` comment mid-line and commented out the 16:9 `else`
     branch, so in 16:9 all four Editions phones sat at (0,0). Fixed (comment on its own line); every changed line with a
     trailing comment re-checked. Lesson: verify stills in BOTH orientations after any layout edit.
  6. Boom (`hit`): owner wants it ON the white flash of the ZYKL reveal. Measured frame luma: flash peaks at **8.367 s**
     (rises from 8.28); hit.mp3 peaks 0.015 s in → cue at **8.35 s** (onset measured at 8.36 s in the muxed master).
     `riser` 4.85 s so it ends on it. (A first try at 8.8 s, aligned to the letters, was wrong.)
  **Owner rule (2026-10-08): do NOT queue all renders; send review material first, render one variant on approval.**
  State: Dark 9:16 master = final picture + current audio (remuxed). **Dark 16:9 re-rendered (chunks 22–44) 16:06**,
  verified (2640 frames, seams, editions row, no bleed at 27.7–27.95, boom onset 8.36, tear 23.03–23.1); the PC hung once
  mid-render (RAM: owner's Chrome + LibreOffice) and the orphaned chunk was killed and redone. Light 16:9 has chunks 0 and 11
  done (correct), 22/33 pending. Light 9:16 not started. Review sheets: 14 stills per variant.
  7. Owner: the big background dial was frozen during the Dial scene (12–20 s). `dialScene` lays the background out from
     one frozen v3 time (`renderOld(warp(15.5))`), so the hero needle stopped. It now overrides `#dneedle` with the same
     escapement (2 steps/s) continuing from v3 time 11.2: measured 404° at 11.9 and 12.0 s (no jump at the cut), 500° at
     19.98 s, identical in 16:9 and 9:16. **Chunk 11–22 is stale in every variant**: `part_011` deleted from the caches of
     dark_16x9, dark_9x16 and light_16x9 (Dark masters on disk still have the frozen needle until re-rendered).
     **Both Dark masters re-rendered (chunk 11–22 only, ~4 min each, 16:18–16:27)** and verified: 2640 frames, seams,
     needle visibly advancing at 12.2/15/17 s in both. Dark 16:9 + Dark 9:16 are now final pending owner review.
     Remaining: Light 16:9 (chunks 11–44) and Light 9:16 (full), one at a time on the owner's OK.
  8. **PAUSED 2026-10-08 16:50 at the owner's request (resume tomorrow).** Light 16:9 chunks 0, 11 and 22 are done
     (`.done` markers; part_022 was finished after the queue was stopped, verified 660 frames, marker written by hand).
     Resume, one variant at a time, after checking `free -m` (owner closes browsers first):
     ```
     cd "/home/tuneeca/RSQUARE/Android/zykl.app/promo/Video Motion Remaster/source"
     ./render_chunks.sh light_16x9   # only chunk 33–44 left (~10 min), then it muxes the master
     ./render_chunks.sh light_9x16   # full render
     ```
     Speed-up used with the browsers closed: raise the running chunk's cgroup with
     `systemctl --user set-property --runtime <run-…scope> CPUQuota=380%` (find it with
     `systemctl --user list-units --type=scope | grep run-`); render.mjs now encodes with 3 x264 threads
     (`FF_THREADS` env overrides). Light renders ~1 fps at the default 150% quota vs ~2.7 fps for Dark.
  9. **2026-10-09: all four masters DONE.** Owner found the mirror of bug 2: at 32 s (Lockdown → Editions) Vinyl (`s6`)
     faded back in, because v3 time jumps back to 24.4 s where Vinyl's scene-out still runs. GRID rule now hides `s6`
     while `NT >= 24`. To stop whack-a-mole, a **scene-bleed scan** renders t = 0…44 s every 0.05 s and flags any `.scene`
     visible outside its slot ±0.45 s (session order s1,s2,s3,s4c|s4,s5,s6,s4b,s7,s8,s9): 960×540 and 540×960 both
     **CLEAN** (script: `source/scan_scene_bleed.mjs DIR W H QUERY`; run it after ANY timeline/order change). Chunk 22–33 re-rendered for Dark
     16:9, Dark 9:16, Light 16:9; Light 9:16 rendered fully after the fix. All four: 2640 frames, 44.0 s, 0 render
     errors, 31.9/32.1/32.3 s frames checked. Gotcha: a `pgrep -f "<pattern>"` wait loop matches its own bash command
     line and never ends; wait on a PID or a log line instead.
- Next after owner OK: pick take a/b → point `render_chunks.sh` at that wav → render Dark 16:9 (≈30 min) → then the other
  three variants one at a time (old Light 16:9 / Dark 9:16 from 10-02 are obsolete; Light 16:9 was 140 Mbps, check bitrate).

## 2026-10-08 (d) — v1.0.3 (versionCode 4) built and verified  (status: built + pushed with tag; owner uploads the AAB)

- Commits `448fbf6` (countdown notification channel), `328f9ae` (deps), `c072e56` (`version: 1.0.3+4`), tag
  **`v1.0.3`**. Built 2026-10-08 08:04–08:08 with `scripts/build_test_apks.sh aab developer-pro` (AAB + dev-pro only,
  as the owner asked). v1.0.2 outputs archived in `build_outputs/previous/2026-10-08-v1.0.2/`.
- Verified (next session, read-only): `zykl-playstore-release.aab` (65.5 MB) base module → aapt2 badging
  `com.zykl.app`, versionCode 4, 1.0.3; signed with the upload key `27:5B:8E:D7…` (CN=RSQUARE, OU=ZYKL).
  `zykl-developer-pro-universal.apk` (66.4 MB) → `com.zykl.app.devpro`, versionCode 4, 1.0.3.
  Tip: to badge an AAB, unzip `base/`, move `manifest/AndroidManifest.xml` to the root, zip with `resources.pb` + `res`,
  `aapt2 convert --output-format binary`.
- Next (owner): Play Console → Closed testing → Tester → Create new release → upload the AAB. Device checks after
  install over 1.0.2: countdown notification sits with normal notifications and stays silent; existing SQLite data still
  opens (sqlite3_flutter_libs removed); parallax still works.
- Don't commit `promo/Konten/Konten 1/.~lock.*.docx#` (LibreOffice lock file while the docx is open).

## 2026-10-08 (c) — Website: Google Search Console "Blocked by robots.txt"  (status: FIXED and verified live; owner validates in Search Console)

- **Root cause:** `www.zykl.app` was a proxied CNAME to `zykl.app`, but the `zykl-app` Worker is bound only to the apex,
  so www had no origin → HTTP 522 → Google treats a 5xx robots.txt as "disallow all" for that host.
- **Owner did in Cloudflare (2026-10-08):** Redirect Rule "Redirect from WWW to root" (`https://www.*` →
  `https://${1}`, 301, preserve query string; the "DNS may not be proxied" warning was a false alarm, the www CNAME is
  proxied) and SSL/TLS → Always Use HTTPS = On.
- **Verified with curl:** `http://zykl.app/` → 301 https; `http://www.zykl.app/terms` → 2 redirects → 200
  `https://zykl.app/terms`; `https://www.zykl.app/robots.txt` → 301 apex; live `/changelog` canonical is its own URL.
- Remaining (owner, Search Console): Validate fix on each issue, resubmit `sitemap.xml`, Request indexing for /changelog.
  Optional: disable the `zykl-app.ricky-yusar-40b.workers.dev` route (duplicate host; canonicals already point to zykl.app).
- **Done (website `c90cca2`, auto-deployed):** `src/app/changelog/layout.tsx` gives /changelog its own canonical (verified
  in the export: `out/changelog.html` → `https://zykl.app/changelog`); `public/sitemap.xml` lastmod per page's last
  commit. `/coming-soon`'s relative canonical already resolves via `metadataBase` (export shows the absolute URL).

Original diagnosis (kept for reference). Owner request 2026-10-08. Search Console (domain property `sc-domain:zykl.app`) reports: Blocked by robots.txt (1),
Indexed though blocked by robots.txt (1), Alternate page with proper canonical tag (1), Discovered – currently not
indexed (4). Findings so far (read-only checks):
- `zykl.app/public/robots.txt` and the live `https://zykl.app/robots.txt` (and `http://`) both say `Allow: /` with the
  sitemap. So the apex host is NOT blocking.
- **`https://www.zykl.app/robots.txt` returns HTTP 522** (Cloudflare: origin connection timed out). Google treats a 5xx
  robots.txt as "disallow all" for that host, so any `www.` URL shows as blocked. Most likely cause of both robots.txt
  rows. Fix in Cloudflare (owner dashboard): either add `www.zykl.app` as a custom domain / route on the `zykl`
  Worker, or add a Redirect Rule `www.zykl.app/*` → `https://zykl.app/${1}` (301), or delete the dangling proxied `www`
  DNS record. Then in Search Console: URL Inspection on the affected URL → "Validate fix".
- `/changelog` has no own canonical, so it inherits `alternates.canonical: "https://zykl.app"` from
  `src/app/layout.tsx:52` → "Alternate page with proper canonical tag". Add `alternates: { canonical:
  "https://zykl.app/changelog" }` (as `terms`, `privacy`, `about` do). `/coming-soon` uses a relative canonical
  (`/coming-soon`); make it absolute or set `robots: { index: false }` if it should not rank.
- `http://zykl.app` serves 200 instead of redirecting to https (enable "Always Use HTTPS" in Cloudflare).
- `public/sitemap.xml`: all `lastmod` are 2026-09-22; update when pages change. "Discovered – currently not indexed"
  (4) is normal for a new site; resubmit the sitemap after the fixes.
- First confirm in Search Console which exact URL is blocked (Pages → Blocked by robots.txt → example URL) before
  changing anything. Website deploys automatically on push (Cloudflare); DNS/rules are dashboard-only.

## 2026-10-08 (b) — Timer notification no longer "Silent"; dependency upgrade  (status: committed `448fbf6`, `328f9ae`; shipped in v1.0.3, see entry (d))

- `TimerForegroundService.kt`: countdown channel was `IMPORTANCE_LOW` (folded into Android's "Silent" section). New
  channel `zykl_timer_countdown` with `IMPORTANCE_DEFAULT`, no sound/vibration/badge; the legacy
  `takt_desk_timer_channel` is deleted on start (Android never lets an app raise an existing channel's importance).
  The notification is `setSilent(true)` + `setOnlyAlertOnce(true)` so per-second updates never alert. Kotlin compiles.
  Device check: start a timer → the countdown appears with normal notifications, silently.
- Dependencies: `sensors_plus` 5.0.1 → **7.1.1** (supports Flutter's built-in Kotlin; the "plugins that apply KGP will
  fail" warning came from it; needs AGP ≥ 8.12.1 / Gradle ≥ 8.13 / Kotlin 2.2, project has AGP 9.0.1 / Gradle 9.1 /
  Kotlin 2.3.20). Sensor events now carry a `timestamp` (tests updated). **Removed `sqlite3_flutter_libs`** (EOL: only
  for `package:sqlite3` v2; we already use sqlite3 3.5.2, which bundles SQLite via build hooks). `drift` 2.35.2 /
  `drift_dev` 2.35.1; regenerated `app_database.g.dart` is byte-identical. Not upgraded on purpose: riverpod 3 (app-wide
  migration), flutter_lints 6. `android.builtInKotlin=false` / `android.newDsl=false` in `gradle.properties` come from
  the Flutter template; leave them to Flutter's own migration.
- Verified: analyze 0, `flutter test -j 1` **458 pass**. Release build not run yet: build the next AAB as **1.0.3+4**
  and check on device that SQLite still opens (existing data intact) and parallax still works.

## 2026-10-08 — v1.0.2: real version label + live DND status, AAB + dev-pro built  (status: built; owner uploads the AAB)

- Owner spotted Settings still said `v1.0.0 (BUILD 1)` on 1.0.1. It was hardcoded in the creed card and the licence
  page (`v1.0.0 (Build 2026.09)`). Now `appVersionLabelProvider` / `UrlService.appVersionLabel()`
  (`lib/core/services/url_service.dart`) reads `versionName` / `versionCode` from the installed package via the existing
  native `getDeviceInfo`; off-device the line shows no version. **Never hardcode the version again**: bump only
  `pubspec.yaml`.
- The Lockdown badge in Settings always said `STATUS: VERIFIED (ANDROID DND / APP PINNING)`. It now reports the real
  DND access: `GRANTED · APP PINNING READY` (olive LED) or `NEEDED · CALLS WILL STILL RING` (ochre LED), rechecked on
  resume (`_DndAccess` builder, shared with the GRANTED / NOT GRANTED label).
- Tests: `test/core/services/app_version_label_test.dart` (2), settings sheet tests mock the
  `com.takt.desk/focus_lock` channel explicitly (an unmocked channel call is timing-dependent in a full file run).
  Full suite **458 pass**, analyze 0.
- Release: `version: 1.0.2+3`, tag **`v1.0.2`** on the fix commit (moved before it was ever pushed). 1.0.1
  (versionCode 2) is live on Closed testing; 1.0.2 is the update. Owner asked for **AAB + developer-pro APK only** (no
  user-testing APK). v1.0.1 outputs archived in `build_outputs/previous/2026-10-07-v1.0.1/`.
- **Built 2026-10-08 07:19–07:27** (`scripts/build_test_apks.sh aab developer-pro`, exit 0):
  `build_outputs/zykl-playstore-release.aab` (65.4 MB; verified by converting the base module with aapt2:
  `com.zykl.app`, versionCode 3, 1.0.2; signed with the upload key `27:5B:8E:D7…`) and
  `zykl-developer-pro-universal.apk` (66.4 MB; `com.zykl.app.devpro`, label ZYKL DEV PRO, debug key `5c83ace3…`).
  Next: owner uploads the AAB to Closed testing → Tester → Create new release.
- Gotcha: `pkill -f` with broad patterns killed the agent's own shell (exit 144) while stopping a build; kill build
  processes by PID instead.

## 2026-10-07 (e) — YouTube channel assets  (status: done; owner uploads)

- `promo/YouTube/`: `ZYKL_YouTube_Banner_2560x1440.png` (1.8 MB; logo, clock avatar and copy inside the 1546×423
  all-devices safe area; dial scales only on the desktop-only sides), `ZYKL_YouTube_Watermark_150.png` (owner choice:
  the ZYKL wordmark from `ZYKL_Wordmark_OnDark_transparent.png`, transparent, soft shadow for light frames, 9 KB) and `ZYKL_YouTube_Watermark_150_Tagline.png`
  (wordmark + "QUIET TIME. PHYSICAL INTENT."; tagline is ~5 px tall at 150 px, unreadable as a player watermark;
  `make_watermark.py tagline`), `DESCRIPTIONS.md` (channel description, links, promo video title/description/
  tags, Play Console video requirements). Regenerate with `make_banner.py [--guides]` and `make_watermark.py`
  (sources: `promo/Logo ZYKL/`). `banner_guides_preview.png` is only a crop-box check.
- `ZYKL_YouTube_Thumbnail_1280x720.jpg` (90 KB) for the promo upload (youtu.be/NiKlyjlACEI, uploaded by the owner):
  phone from the remaster's Lockdown scene at 21.5 s + "Quiet Time. / Physical / Intent.". `make_thumbnail.py [VIDEO] [SECONDS]`.
- YouTube "AI use" for the promo: the music and SFX are ElevenLabs-generated (`zykl.app/promo/scripts/
  generate_zykl_promo_audio_v2.py`); visuals are real app captures + motion graphics. Owner advised: answer "Yes" to be
  transparent (music is AI-created). App soundscapes are separate (real recordings).
- Security: `zykl.app/promo/scripts/generate_zykl_promo_audio{,_v2}.py` had an old ElevenLabs key hardcoded as a
  fallback (git-ignored, never in either repo's history; different from the current key in `11labs.md`). Now
  `os.environ["ELEVENLABS_API_KEY"]` only. Owner: revoke that old key in the ElevenLabs dashboard if still active.
- Channel: handle @zyklnow. Suggested Play promo video: `zykl.app/promo/Video Motion Remaster/
  ZYKL_Promo_Remaster_44s_EN_Dark_16x9.mp4` (public/unlisted, embeddable, no ads, normal watch URL, not Shorts).

## 2026-10-07 (d) — Lockdown: Do Not Disturb pre-flight  (status: committed in v1.0.2)

- Problem (owner): during Monastic Lockdown phone calls still rang. Lockdown = screen pinning (`startLockTask`, no
  device owner, so the user can always leave) + DND `INTERRUPTION_FILTER_NONE`, but DND is applied **only if the user
  granted Notification Policy (DND) access**, and the only way to grant it was a button buried in Settings. Most users
  locked without DND, so calls rang through.
- `lib/features/desk/presentation/widgets/monastic_switch_widget.dart` (now stateful): tapping LOCKDOWN checks
  `isNotificationPolicyAccessGranted`. Granted → lock as before. Not granted → dialog "SILENCE CALLS TOO?" with
  **GRANT ACCESS** (opens Android DND access settings; when the app resumes and access is granted, it locks
  automatically) or **LOCK WITHOUT SILENCE**. Dismiss = no lock. Keys: `lockdown_silence_preflight`,
  `lockdown_grant_dnd`, `lockdown_without_silence`.
- Settings → DND button shows `GRANTED` / `NOT GRANTED` (`_DndAccessStatus`, rechecked on resume; key
  `dnd_access_status`).
- `film_capture/film_scene.dart` `FilmFocusLockService` reports DND granted so demo captures show no dialog.
- Tests: 5 new in `test/features/desk/monastic_switch_test.dart` (granted, without silence, grant → resume locks,
  resume without grant, dismiss). Full suite **455 pass**, analyze 0.
- Device check: with DND access granted, start Lockdown and call the phone: it must not ring. Limits told to the owner:
  pinning cannot fully block other apps without device-owner (kiosk) provisioning; a stronger opt-in "Strict Lockdown"
  would need an AccessibilityService (Play declaration + prominent disclosure). Rejecting calls outright is only
  possible via `CallScreeningService` for numbers NOT in contacts. Not started; owner chose the DND fix first.

## 2026-10-07 (c) — Audit hardening  (status: committed + pushed; website auto-deployed by Cloudflare)

App (`Takt Desk`):
- **Release signing fails closed** (`android/app/build.gradle.kts`): `assembleRelease`/`bundleRelease` without
  `android/key.properties` now throws instead of silently using the debug key. Escape hatch for a throwaway local
  release: `ZYKL_ALLOW_DEBUG_RELEASE=1`. Verified with Gradle dry runs (`-m`): no key → fails; no key + escape → ok;
  debug build → ok; devpro → ok; with key → ok.
- **Developer-pro APK is now a separate app**: Gradle decodes `-Pdart-defines` (what `flutter build --dart-define`
  passes); when `ENABLE_PRO_SIMULATION=true` it sets `applicationIdSuffix = ".devpro"`, launcher label
  "ZYKL DEV PRO" (manifest `android:label="${appLabel}"` placeholder, default `@string/app_name`) and signs with the
  **debug key**, never the upload key. It installs next to the Play version and a leaked copy cannot pass as the store
  app. `scripts/build_test_apks.sh` needs no change. Note for the owner's test phone: the old dev-pro install
  (`com.zykl.app`) stays until uninstalled; the new one is `com.zykl.app.devpro`.
- `MainActivity.startAmbient` accepts a Dart asset path only if it matches `assets/audio/vinyl_[a-z0-9_]+\.ogg`
  (all 20 tracks do); anything else falls back to the index table.
- Root `.gitignore`: `.env`, `.env.*`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `key.properties`, `Claude outputs/`;
  `android/.gitignore`: `/build/` (Gradle reports).

Website (`zykl.app`):
- CSP drops `'unsafe-eval'` (`public/_headers`, `vercel.json`); the production bundles contain no `eval`/`new Function`.
  `'unsafe-inline'` stays: the static export inlines ~10 per-build RSC/JSON-LD scripts and has no server for nonces.
  Verified by serving `out/` locally with the exact `_headers` CSP: home, /coming-soon, /changelog, /terms, /about
  hydrate with no CSP violations; `frame-ancestors 'none'` blocks framing.
- Removed dead `src/components/sections/FeedbackTerminal.tsx` (never imported).
- Apps Script webhook: global rate limit 20 requests / 10 min via `CacheService` under the script lock → `busy`
  (no caller IP in Apps Script). Stub-tested. **Owner must redeploy the Apps Script** (new version of the existing
  deployment) for this and the formula fix to go live.

Not done (by design or owner action): billing server verification (no backend), `WidgetActionReceiver` writing SQLite
next to Drift (consistency, not security), GitHub token in `11labs.md` (owner: move to credential helper + rotate),
`img-src https:` in CSP (needed for external images in content).

## 2026-10-07 (b) — Security audit + fixes, demo videos v3 rendered, v1.0.1+2 built  (status: committed + pushed, tag v1.0.1; AAB not uploaded yet)

- **Demo videos v3 rendered** (all 8, 1080×1350, 60 fps, AAC): `promo/Konten/Konten 1/video/ZYKL_Demo_*_4x5.mp4`
  (Overview 31.1 s, Reading 20.9, Coding 29.2, Studying 33.8, Writing 26.3, Creative 34.3, Languages 25.2, Admin 29.3).
  Calm camera: whole phone, still, zooms only on the SHOTS in `promo/Konten/demo/compose.py`. Awaiting owner review.
  Old v2 videos: `~/.cache/zykl-film/content_videos_v2/`.
- **Security audit** (skill `security-audit`, quick profile, scoped to this repo + `zykl.app/`, source-only: no target
  code executed). Artifacts: `~/security-audit-skill/zykl/run-1/` (`REPORT.md`, `NEEDS-VALIDATION.md`, `findings.json`,
  `coverage-ledger.json`; both skill validators pass). 0 confirmed, 3 needs_validation leads, all fixed below.
  1. **Unpaid pending purchase unlocked PRO** via restore: `in_app_purchase_android` 0.5.3 `restorePurchases` marks every
     Play purchase `restored`, including `purchaseState == pending` (cash not paid). Fix: `isPaidPurchase()` in
     `lib/core/billing/pro_store.dart` (GooglePlayPurchaseDetails → `purchaseState == purchased`);
     `ProPurchaseController._onPurchases` keeps such purchases `pending`, grants nothing and does not acknowledge them.
     `in_app_purchase_android: ^0.5.3` is now a direct dependency (lock unchanged except "direct main").
     Tests: 2 new cases in `test/core/billing/pro_purchase_controller_test.dart`; the pending one fails without the fix.
     Device check still worth doing: closed-testing licence tester + Play "slow test card", relaunch before approval.
  2. **Other apps could start/pause the timer** with `open_feature=toggleTimer` on the exported `MainActivity`
     (`onNewIntent` forwarded any value to the widget-action stream). Fix: `MainActivity.externalFeature()` allowlists
     `studio_pro`, `tasks`, `dial` at all three reads; `toggleTimer` now only comes from the non-exported
     `WidgetActionReceiver` via `sendWidgetAction`. Kotlin compiles. Emulator check: `adb shell am start -n
     com.zykl.app/.MainActivity --es open_feature toggleTimer` must not change the timer.
  3. **Website feedback → Sheet formula injection** (`zykl.app/scripts/feedback-apps-script.gs`): values starting with
     `= + - @` were stored as formulas. Fix: `text_()` caps every field, `literal_()` prefixes an apostrophe, category
     allowlist (unknown → `OTHER`), lock result honoured (`busy`), generic `error` response (details in `console.error`).
     Verified with a node stub harness (scratch only). **Owner must paste the new script into the Apps Script editor and
     deploy a new version**; the repo copy does not update the live web app.
- Hardening done: `promo/Video Motion v4 (wip)/audio/generate_audio.py` reads only the first line of `11labs.md`
  (that file also holds a GitHub token; whole-file read could send it to ElevenLabs). Owner advised to move the token to
  a credential helper and rotate it.
- Hardening NOT done (open): release signing falls back to the debug key silently (`build.gradle.kts:52-55`, make it
  fail); developer-pro APK is a release build with PRO unlocked, same applicationId and upload key (use a `.devpro`
  flavor + debug signing); CSP `'unsafe-inline' 'unsafe-eval'`; unused `FeedbackTerminal.tsx`; webhook rate limit;
  root `.gitignore` patterns for `.env*`, `*.jks`, `*.pem`.
- Verified: `flutter analyze` 0 issues; `flutter test -j 1` **450 pass** (1 skipped); Kotlin compiles.
- Version bumped to **1.0.1+2** (pubspec). v1.0.0 outputs archived in `build_outputs/previous/2026-10-02-v1.0.0/`.
- **Built 2026-10-07 12:28–12:36** with `scripts/build_test_apks.sh aab user-testing developer-pro` (exit 0):
  `build_outputs/zykl-playstore-release.aab` (65.4 MB), `zykl-user-testing-universal.apk` (66.9 MB),
  `zykl-developer-pro-universal.apk` (66.4 MB). versionCode 2 / 1.0.1. All signed with the upload key (SHA-256
  `27:5B:8E:D7…A1:23`, same as v1.0.0; no debug-key fallback). Next: owner uploads the AAB to Play Console → Closed
  testing → Create new release.
- **Committed and pushed 2026-10-07:** app repo `16f64a0` billing, `e435002` android intent, `1b743b1` promo key,
  `db83929` release (tag **`v1.0.1`**, source identical to the build), handoff; website repo `0ab09ea` (Apps Script fix).
- **Website NOT deployed yet:** `npx wrangler whoami` = not authenticated on this machine. The owner runs
  `npx wrangler login` once (browser OAuth), then `npm run deploy` in `zykl.app/` (next build passes; `out/` verified:
  opt-in link on /coming-soon, Rp 69.000 copy on /terms). Unless Cloudflare Workers Builds is connected to the GitHub
  repo (check the Worker's Settings → Build), pushing does not update zykl.app. The Apps Script fix is separate: paste
  into the Apps Script editor and deploy a new version of the existing web app deployment.

## 2026-10-07 — Closed test live; PRO badge, docs rewrite, beta link, calm camera for the demo videos  (status: committed + pushed; website NOT deployed)

- **Play status (owner, 2026-10-07):** Closed testing track "Tester" is **Active**, release 1 (1.0.0) available to
  testers since 2026-10-05, 178 countries. Owner still needs **3 more testers** to reach 12, then 14 days.
- **PRO badge bug fixed** (`vinyl_disc_drawer_widget.dart`): premium sleeves showed "STUDIO PRO 🔒" even when owned.
  Now `STUDIO PRO 🔒` only while locked, `STUDIO PRO` when unlocked (uses the card's existing `isUnlocked`).
  Test assertions added (scoped to `record_sleeve_14`; the PageView also builds neighbour cards).
  `flutter test -j 1 test/features/vinyl` → 36 pass. Note: `dart format` reformats whole files here; don't run it
  on untouched files (noise diffs).
- **Docs:** `docs/zykl-summary/01_APP_ARCHITECTURE.md` **rewritten from the real code** (the old one described Kotlin
  Jetpack Compose, Room, Billing v7, EncryptedSharedPreferences, SKU `zykl_studio_pro`: none of that exists).
  `00_OVERVIEW_PRODUCT.md`: version (was "v1.0.5 Build 105"), the 12 edition names (the old table was invented),
  the 20 soundscape names (8 free / 12 PRO), SDK levels (minSdk 24, targetSdk 36). `02_UI_UX…`: note that the app
  uses system `monospace`, JetBrains Mono is website-only. README index updated.
- Verified while auditing: release builds ignore the DB's `isProSimulated` (`settings_controller.dart` forces
  `effectivePro = false` unless simulation), so the column default `true` is harmless. Tag `v1.0.0` = HEAD for
  `lib/`, `android/`, pubspec (the uploaded AAB matches the source). Website remote URL no longer embeds a token.
- **Website** (`zykl.app/src/data/app.ts`): `BETA_OPT_IN_URL` = `https://play.google.com/apps/testing/com.zykl.app`,
  so step 02 on `/coming-soon` is a live button. `tsc` clean; checked on `next dev` (link present, no console errors).
  **Needs `npm run deploy` (owner OK)**; that deploy also ships the pricing copy from `0bf41f7`.
- **Content-pack demo videos, camera v3** (owner: too much auto-zoom following the cursor, viewers get dizzy).
  `promo/Konten/demo/compose.py` no longer follows the per-tap `cam` cues. The phone stays whole and still; each clip
  has 2–4 **SHOTS** (key moments only: preset dial in Overview, typing the first task, DONE stamp, crown wind,
  countdown start, lockdown hold). Each shot frames a screen **region** (`DIAL`, `DIAL_LOCK`, `SLIP`, `DISP`,
  `LOCK`) between the caption scrims, max zoom 1.55, holds perfectly still, eases in/out once (smootherstep 1.0 s,
  zoom interpolated geometrically); shots < 1.6 s apart glide directly. Result: 2–6 moves per clip (was 12–23 cue
  changes), camera moving 11–21 % of the time. `--cues` prints a capture's chapter/tap timeline for retiming SHOTS
  (times are capture seconds; re-check after any re-capture). No re-capture was needed.
  Render: `~/.cache/zykl-film/render_content_v3.sh` (sequential, cgroup 3 GB, resumable: skips existing files), log
  `~/.cache/zykl-film/render_content_v3.log`. Old v2 videos moved to `~/.cache/zykl-film/content_videos_v2/`.
- Still open: timer notification channel is `IMPORTANCE_LOW` (lands in "Silent"); changing it needs a NEW channel ID
  (existing installs keep the old importance). `promo/Konten/` (≈71 MB of mp4/png) is untracked; keep renders out of
  git. README.md is still the Flutter template.

## 2026-10-06 — Content-pack demo videos (all 8 use-case posts)  (status: v2 with opening/closing rendered, awaiting owner review; nothing committed)

- Owner asked for "screen-record style" demo videos with a device mockup and smooth auto-zoom, matching the
  use-case content pack (`promo/Konten/Konten 1/zykl-use-case-content-pack-en-id.docx`, posts 1/4/2 = overview,
  reading, coding). Video remaster work is **paused** by the owner.
- Q&A same day: on the Play internal-test build, "Upgrade PRO" unlocking instantly is a **license-tester test
  purchase** (no charge), not a leak. Release code only unlocks on Play `purchased/restored`. Non-license testers pay
  for real. Cosmetic bug noted, not fixed: vinyl card badge still shows "STUDIO PRO 🔒" when owned
  (`vinyl_disc_drawer_widget.dart:587`).
- **Capture (real widgets, no device):** `film_capture/content_clips_test.dart` + `film_capture/run_content.sh
  [--smoke] [overview|reading|coding]` (one at a time, cgroup-capped). Output `~/.cache/zykl-film/content/<clip>/`.
  The clips drive the UI like a person: tap preset segment, open record drawer, page to the disc, LOAD, tap the platter,
  "+" → type the task into the slip sheet → FEED PAPER, double-tap to stamp, crown to start.
- `film_capture/film_scene.dart`: new `FilmAudioService` (overrides `audioServiceProvider`) logs every foley/ambient
  event per frame; new `s.cam(point, zoom)` / `s.camOn(finder, zoom)` camera cues, `s.typeText`, and
  `s.rec.chapter = 'NN|Label|Value'` captions. All written into `touches.json` (`cam`, `sfx`, `ch`).
- **Compose:** `promo/Konten/demo/compose.py <clip> [--still s ...]` → 1080×1350 (4:5, matches the carousel
  slides) 60 fps: phone mockup + status bar, critically-damped spring camera toward the cues (no touch circles),
  slide-style header/footer/frame, step captions, audio = the app's real foley (MainActivity mapping; springButton /
  stepperPrint are silent on device too) + the loaded soundscape, loudnorm −16 LUFS. Output:
  `promo/Konten/Konten 1/video/ZYKL_Demo_<Clip>_4x5.mp4`.
- Rendered 2026-10-06: Overview 18.6 s, Reading 16.9 s, Coding 25.2 s (1080×1350, 60 fps, AAC). Capture ≈3–4 min per
  clip at 3×, compose ≈2–5 min per clip (cgroup 3 GB). Possible next steps if the owner wants them: ID-language captions,
  a 9:16 cut (change W/H/DEVICE_H/ANCHOR in compose.py), and the remaining posts (studying, writing, creative, languages,
  admin; their slides are not in Konten 1 yet). `flutter analyze film_capture` = 0 issues.
- **v2 (owner feedback, same day):** Overview now also shows tasks (2 typed, 1 stamped). All videos get a 1.2 s
  opening (copy reveals, phone rises in) and a 2.8 s closing (phone fades, end card: icon, ZYKL, "Pomodoro Focus Timer",
  tagline, zykl.app, the app's twin-hammer bell). No "beta" wording (content-pack rule). Added the 5 remaining posts:
  studying (25/5, Lo-Fi Rain, 3 tasks, Lockdown + 5 s hold), writing (crown → 40/8, Warm Tape), creative (crown → 45/10,
  Atelier Cream edition via Settings + LIGHT theme, Clair de Lune), languages (25/5, Kyoto Bamboo), admin (15/3,
  Monastic Cello Solo, stamp all 3). Headlines for these 5 are my own (no slides yet): edit `CLIPS` in compose.py.
- **App code touched:** `AppSecurityConfig.showDeveloperTools` now also requires `!FILM_HIDE_DEV_TOOLS` (dart-define
  set only by `run_content.sh`) so the debug-mode capture doesn't show the "SIMULATE STUDIO PRO CLEARANCE" switch.
  Release behaviour unchanged. `app_security_config_test` + `takt_settings_sheet_test` pass (28).

## 2026-10-05 — Closed Testing submitted to review & Promo Remaster unified Dial scene plan  (status: Play review pending; film revision planned, NOT executed)

- **Google Play Console Closed Testing (v1.0.0, versionCode 1) submitted for review:**
  - 14 changes submitted: attached `zykl-playstore-release.aab` from library, completed declarations for Foreground Service (Special Use + Media Playback with video demo links), Exact Alarm (`USE_EXACT_ALARM`), Data Safety (0 data collected/shared), and Advertising ID (`No`).
  - Status is currently **"Changes in review"** (automated checks passed; under Google Play review).
  - One-time product **`studio_pro_lifetime`** (Rp 69.000, "ZYKL Studio PRO") is verified active in One-time products.
  - Next for release: once Google approves, share opt-in link (`zykl-beta@googlegroups.com`) and run the mandatory 14-day closed test with ≥12 active testers before applying for Production.
  - Device test note: if ongoing countdown notification does not show on Android 13+, check system settings (sideloaded APKs default `POST_NOTIFICATIONS` to off); consider promoting channel importance from `IMPORTANCE_LOW` to `IMPORTANCE_DEFAULT` with `setSound(null, null)` in future update so it doesn't get collapsed into "Silent notifications".

- **Promo Video Motion Remaster: Unified Dial Scene Plan (Agreed with owner; DO NOT EXECUTE YET):**
  - **Context & Feedback:** In the 44s remaster, audio was artificially extended to 44s by duplicating 2 bars (11.97–16.0s), creating an audible repetitive music loop. Moreover, having separate scenes for Analog Preset and Pull Crown caused duplicate static layouts (mockup sitting statically on the right side across two scenes).
  - **Decision:** Merge **Pull the Crown (Custom rhythm calibration)** and **Analog Presets & Cycle (1.0 Hz escapement)** into **ONE single unified Dial scene** (Scene 04 / 4.0 seconds, 12.0s – 16.0s on the 120 BPM grid).
  - **Duration & Music:** Overall video duration returns to **40.0s** (2400 frames @ 60 fps, 10 scenes x 4.0s). Audio returns to the original, seamless **40.0s master mix** (`ZYKL_Promo_Motion_40s_EN_audio_v2.wav` or `mix2.py` with `music_a`), eliminating the music loop repeat completely. If extra audio/SFX is needed, owner provided ElevenLabs API (`11labs.md`).
  - **Choreography (Continuous Take):**
    1. **12.0s – 13.5s (Beat 1: Macro Crown Pull):** Scene starts with device already **zoomed in macro (~1.4x scale)** focused on the top crown button. Crown is pulled and dial wound. As it pulls back to ~0.92x scale, device docks on the **LEFT side**. Text appears on the RIGHT: `UNIT 01 // CROWN CALIBRATION`, `Pull the crown. Set your own rhythm.`, with dynamic counters `40 · 05 · 15`.
    2. **13.5s – 14.2s (Beat 2: Dynamic Glide Across):** On the musical beat, the mockup glides with a smooth 3D tilt across from the **LEFT side to the RIGHT side** with a light sheen across the screen glass. Crown text blurs out.
    3. **14.2s – 16.0s (Beat 3: Analog Presets & Escapement):** Mockup settles on the **RIGHT side**, needle ticks smoothly at 1.0 Hz. Text appears on the **LEFT side**: `UNIT 01 // ANALOG CHRONOMETER`, `Analog hands. A calmer rhythm.`, with rows `ESCAPEMENT 1.0 Hz`, `DEEP FOCUS 25 MIN`, `CYCLE 1/4`.
    4. **Transition to Scene 05 (16.0s):** Because the device ends on the **RIGHT side**, it seamlessly connects into Scene 05 (**Monastic Lockdown**, which is also positioned on the right) with zero position jump cut!
  - **Files involved when executed later:**
    - `zykl.app/promo/Video Motion Remaster/source/anim.js` (re-route S4 timeline & device position interpolation; restore `TOTAL = 40`, `DUR = 36` warped to 40).
    - `audio_remaster_44s.wav` replaced by 40s audio master (`ZYKL_Promo_Motion_40s_EN_audio_v2.wav`).
    - Render pipeline: `render_chunks.sh` with 40s duration (`DUR=40`), 10s chunks, render one variant at a time under nice/cgroup only when owner instructs.

## 2026-10-02 (p) — v1.0.0 built and tagged  (status: owner uploads the AAB to Play Console Internal testing)

- `build_outputs/zykl-playstore-release.aab` (65.4 MB), `zykl-user-testing-universal.apk`, `zykl-developer-pro-universal.apk`.
  versionCode 1 / 1.0.0, targetSdk 36, signed with the upload key (SHA-256 `27:5B:8E:D7…A1:23`), BILLING permission
  present, 16 KB-aligned native libs. The AAB's `libapp.so` is byte-identical to the user-testing APK's (so PRO
  simulation is off); the dev-pro build differs, as expected.
- Git tag `v1.0.0` marks the commit these were built from.
- Copy-paste texts for Play Console (exact alarm, foreground service, Data safety, content rating, the
  `studio_pro_lifetime` product, release steps): `docs/play-console-declarations.md`.
- Next releases: bump `version:` in pubspec.yaml (e.g. 1.0.1+2). The versionCode must increase on every upload.

## 2026-10-02 (o) — Everything committed and pushed  (status: ready to build the v1.0.0 AAB)

- Flutter repo → `github.com/rickyprayasa/TaktDesk` `main`: `387f844` feat(app) v1.0.0 RC, `28e505e` film_capture,
  `e2b3478` docs, `a639ea6` promo, plus the 23 older local commits that had never been pushed. Secret scan clean;
  `11labs.md` and `android/key.properties` are git-ignored. `Claude outputs/` (old preview PNGs) is left untracked on purpose.
- Website repo → `github.com/rickyprayasa/ZYKL` `main`: pricing copy is in `0bf41f7` (final text, no paid packs).
  It is NOT deployed (deploy is manual: `npm run deploy`, wrangler).
- ⚠ **Security:** the website repo's `origin` URL embeds a GitHub personal access token (`https://ghp_…@github.com/…`).
  The owner was advised to revoke it and use a credential helper (the Flutter repo already uses `credential.helper store`).
  Never print or commit it.
- Next: build `aab` + both universal APKs with `scripts/build_test_apks.sh aab user-testing developer-pro` (one at a
  time, capped), tag `v1.0.0` on the built commit, then the owner uploads the AAB to Play Console → Internal testing.

## 2026-10-02 (n) — PRO promise finalised: every future addition is free for PRO owners  (status: DONE, not committed)

Owner decision: **no optional/themed paid packs, ever.** Studio PRO = a single payment for every edition and soundscape,
**including everything added in future updates at no extra cost**. Revenue grows by raising the price for *new* buyers as
the library grows (Rp 69k launch → e.g. 89k → 99k, only a Play Console price change), plus an optional tip jar that
unlocks nothing (not built yet). **Do not add paid content packs.** That would break the public promise.
- App: `studio_pro_dialog.dart` copy ("Every new edition & soundscape in future updates"; body text says "including
  everything added in future updates").
- Website (local, NOT committed/deployed): `src/app/terms/page.tsx` (packs sentence removed, "plus every new soundscape
  and edition we add in future updates, at no extra cost"), `src/data/faq.ts`, `src/components/sections/HonestSpecs.tsx`
  ("all future additions included"). Deploy before the public release.

## 2026-10-02 (m) — RENDERING (started 2026-10-02 afternoon, sequential light_16x9 → dark_9x16 → light_9x16; logs `~/.cache/zykl-film/render_remaster_<variant>.log`; if interrupted, re-run the same command and it resumes) — the 3 remaining remaster videos  (status: Dark 16:9 approved by the owner)

The owner approved `zykl.app/promo/Video Motion Remaster/ZYKL_Promo_Remaster_44s_EN_Dark_16x9.mp4` (13:45) and
**postponed** the other three. Work moved to the AAB/APK release. When the owner asks, render ONE AT A TIME (PC freezes
otherwise; each takes ~30 min):
```
cd "/home/tuneeca/RSQUARE/Android/zykl.app/promo/Video Motion Remaster/source"
./render_chunks.sh light_16x9      # then show the owner, then:
./render_chunks.sh dark_9x16
./render_chunks.sh light_9x16
```
Nothing else needs changing: the same `anim.js` (device-only zooms, single crown push-in, no zoom on Honest
Ownership/editions) and `audio_remaster_44s.wav` are used. Check each output: `ffprobe -count_frames` = 2640 frames,
and the chunk seams at 11/22/33 s. Afterwards (only when asked): 720p/30 fps web cuts + posters for
`zykl.app/public/video/` (names `zykl-promo-{dark,light}[-portrait].mp4/-poster.jpg`, encode as in v3 `composite.sh`),
then commit/deploy the website only on the owner's request.

## 2026-10-02 (l) — FILM DIRECTION CHANGED: remaster of the v3 website film (44 s)  (status: rendering Dark 16:9)

**Owner feedback on v4 (82 s):** too long and boring; there was a sound gap at the noise → opening cut; many SFX did
not fit the picture; they prefer the current website film. **v4 is shelved** (kept in `zykl.app/promo/Video Motion v4/`
for reference; do not continue it). **New brief:** remaster the v3 film exactly (animation, music, SFX unchanged),
replace the phone screen recordings with the crisp Flutter captures, add a **Pull Crown** scene, stay under 60 s.
Zooms (owner, 2026-10-02 after reviewing): **device zoom only.** `growPhone` scales the WHOLE mockup about the feature
point (so the phone stays on its side, clear of copy and overlays). The in-screen zoom (`scrZoom`) is **not used**:
it cropped the UI. Zoom only rhythm, crown, lockdown, dispenser (light) and vinyl. **No zoom on Honest Ownership**
(analytics + badges) or the editions.

**Remaster source:** `zykl.app/promo/Video Motion Remaster/source/` (a copy of `Video Motion 40s EN/source_v3`;
`anim_v3_original.js` = untouched original; `frames` symlinks to `../../Video Motion v4/source/frames`, i.e. the JPG
captures + `manifest.js`).
- `anim.js` changes (search "remaster"): `CAP()` maps v3 clip names to the captures (dark/light via `?theme`). `KN`
  holds per-clip retiming knots (tau since the scene's `setFrame` t0 → clip frame) so the captures hit v3's overlay
  beats: lock pill at 1.15 s, hold bar 2.33–3.97 s, receipt stamp 2.52 s, needle ≈2.4 s. `scrZoom()` / `sceneZooms()`
  do the in-screen zooms. The **crown scene is inserted at 16–20 s** (`crownScene()`: background from the pomodoro
  shot at NT 15.5, its own phone/text/counters, a speed-ramped crown clip via `KN.crown`), and everything after shifts
  +4 s (`render()` wrapper; HUD counts 11 scenes). Always render with `?lang=en&grid=1` (the 40 s grid = the website
  cut).
- Audio: `audio_remaster_44s.wav` = v3 master audio (identical in all v3 masters) with 2 bars (11.97–16.0 s)
  duplicated at 16 s. 30 ms crossfades; the tail is verified identical to the original shifted by +4 s. No new SFX
  (owner: keep sound unchanged).
- Render: `./render_chunks.sh dark_16x9` (11 s chunks, fresh browser each, cgroup 2.5 GB / 1.5 cores, resumable;
  parts in `~/.cache/zykl-film/render_remaster/<variant>/`). Output:
  `zykl.app/promo/Video Motion Remaster/ZYKL_Promo_Remaster_44s_EN_<Variant>.mp4`. **One variant at a time; wait for
  the owner between variants.** Website `public/video/` (720p/30 fps web cuts + posters, see v3 `composite.sh`
  for the encode settings) is updated only when the owner asks.
- **2026-10-02 12:05: `ZYKL_Promo_Remaster_44s_EN_Dark_16x9.mp4` DONE** (2640 frames = 44 s, chunk seams verified). Bug
  fixed: `render.mjs` must read `window.DUR`, because v3's global `const DUR = 36` shadows it and the last chunk had
  stopped at 36 s. Waiting for the owner's review; next variants one at a time on request.
- **2026-10-02 13:33: Dark 16:9 re-rendered with device-only zooms** (2640 frames, seams OK). Waiting for review; the
  other 3 variants have NOT been rendered yet.
- **13:45:** the crown scene had two zooms (looked like a double zoom). It is now ONE continuous push-in (`qZ`), with the
  focus gliding crown → dial (`wD`). Only chunk 11–22 was re-rendered. Dark 16:9 is final pending the owner's OK.

## 2026-10-02 (k) — Film v4 IN PROGRESS: resume here  (status: clips captured, film source built, NOT rendered)

**Owner decisions:** 82 s master is fine (later cut 30 s / 15 s versions for social); **full English**; storyboard
approved (`promo/Video Motion v4 (wip)/STORYBOARD.md`); camera rules in memory `film-camera-style` (calm, zoom only
on key moments, no touch circles).

**Where everything is**
- App clips (PNG 3×): `~/.cache/zykl-film/frames/<clip>/` (`opening|pomo|crown|lock|disp|vinyl|anal`_`dark|light`,
  `edition_{bauhaus,walnut,brass,titanium}`). Capture log: `~/.cache/zykl-film/capture_full.log`.
  Re-capture one clip: `film_capture/run_clips.sh "crown dark"` (add `--smoke` for 1× tests).
- Film source v4: `/home/tuneeca/RSQUARE/Android/zykl.app/promo/Video Motion v4/source/` (promo/ is git-ignored
  in the website repo):
  - `index.html` (EN copy, v3 CSS + counters/flare). Edit `v4_scenes.js`, then run `python3 build_anim.py`. This
    regenerates `anim.js` from v3 intro pieces + v4 scenes. **Never edit anim.js by hand.**
  - `prep_frames.py`: PNG → `frames/<clip>/NNNN.jpg` + `frames/manifest.js` (FR = frame counts, EV = touch spans
    used for zoom timing, crown counters and SFX). Incremental; run after captures.
  - `render.mjs W H "?theme=light" OUT.mp4` = full film at 60 fps; `render.mjs W H "" OUTDIR 12.5 30 …` = stills.
    Needs `NODE_PATH=~/.cache/zykl-render/node_modules`. Wrap every render in
    `systemd-run --user --scope -p MemoryMax=3000M -p CPUQuota=150% nice -n 19 …`, and **never run it alongside a
    capture** (RAM).
  - `mix_v4.py [score_v1|score_v2] OUT.wav`: score + SFX + app foley cued from EV, hard silence at 4.96 s, music duck
    under the lockdown hold, normalised to −14.5 LUFS. score_v1 is chosen (better dynamic arc); the owner can compare.
- Audio sources: `Takt Desk/promo/Video Motion v4 (wip)/audio/{music,sfx}` (ElevenLabs, key in `11labs.md`),
  app foley `assets/audio/foley_*.wav`, older SFX `zykl.app/promo/scripts/zykl_promo_audio_v2/`.

**Verified so far:** stills at 2.5/7/11/16.5/21.5/26/28/31/36 s look right (boot, rhythm zoom, crown counters
25→40 / 5→8 / 15→20 synced to the dial). The crown dial zoom keeps the phone on the right (`fx: 134`) so the copy and
counters stay readable. Mix test passes (−59 dB silence at 5.0–5.3 s).

**Progress 2026-10-02 09:05:** all 18 clips captured and prepped (frames 607 MB). Stills for every scene verified
in dark, light and 9:16. The final mix is written (`source/mix_v4.wav`, 88 cues, score_v1). **`source/render_all.sh` is
rendering the 4 masters sequentially** (log `~/.cache/zykl-film/render_all.log`, ~28 min each at ~2.9 fps; temp
video in `~/.cache/zykl-film/render/`, final muxed files in `zykl.app/promo/Video Motion v4/ZYKL_Film_v4_*.mp4`).
If interrupted: `./render_all.sh light_16x9 dark_9x16 …` re-renders only the given variants. Steps 1–3 below are
done; continue at step 4.

**2026-10-02 09:45: the PC froze again during the first full render** (at frame ~3900 the browser's memory had
grown until the system thrashed). Rendering is now **chunked**: `source/render_chunks.sh <variant>` renders 10 s chunks,
each in a fresh browser (cgroup 2.5 GB / 1.5 cores), marks them `part_XXX.mp4.done` in
`~/.cache/zykl-film/render/<variant>/`, joins them with ffmpeg concat (`-c copy`) and muxes `mix_v4.wav` into
`zykl.app/promo/Video Motion v4/ZYKL_Film_v4_<Variant>.mp4`. **Re-running resumes.** The owner wants ONE master at a
time: render `dark_16x9` first, show it, and start the next variant only when the owner says so.
(`render_all.sh` is obsolete; do not use it.)
**2026-10-02 10:35: `ZYKL_Film_v4_Dark_16x9.mp4` is DONE** (4920 frames, 82 s, seams at 10 s / 30 s verified
identical). It is waiting for the owner's review (pacing, camera, audio balance, score_v1 vs score_v2, which needs
only a re-mix plus re-mux). **Do not render light_16x9 / dark_9x16 / light_9x16 until the owner says so; one at a time.**

**Remaining (in order):**
1. Wait for the capture to finish, then `python3 prep_frames.py`.
2. Stills for scenes 7–13 (e.g. 39, 42.5, 45, 49, 51, 56, 59.5, 63, 68.5, 70, 75, 79.5), dark AND light AND portrait
   (1080×1920). Fix framing (zoom targets u/v in `v4_scenes.js`: lock hold point, disp `tear[3]`, vinyl
   needle `.6/.46`, analytics panel `.5/.34`).
3. `python3 mix_v4.py score_v1 mix_v4.wav`.
4. Render 4 masters ONE AT A TIME (~25–40 min each): 1920×1080 `""` and `"?theme=light"`; 1080×1920 the same.
   Mux: `ffmpeg -i video.mp4 -i mix_v4.wav -c:v copy -c:a aac -b:a 256k -shortest out.mp4`. Output names:
   `zykl.app/promo/Video Motion v4/ZYKL_Film_v4_{Dark,Light}_{16x9,9x16}.mp4`.
5. Show the owner. Later: 30 s / 15 s cutdowns; website `public/video/` update only when asked (outward-facing).

## 2026-10-02 (j) — Film v4: all app clips scripted + ElevenLabs audio  (status: 3× capture running, film not built)

- Owner direction (memory `film-camera-style`): calm camera, zoom only on key moments, **no touch circles**,
  duration free (~82 s), "cinematic masterpiece". Storyboard: `promo/Video Motion v4 (wip)/STORYBOARD.md`
  (13 scenes). **Awaiting owner OK before generating the score.**
- `film_capture/film_scene.dart` = shared stage: real `DeskCanvasScreen`/opening under a fake clock, fake
  FocusLockService (no DND off-device), silent sensor channels (EventChannels + `sensors/method`), in-memory DB,
  `seed` hook, teardown that disposes providers and flushes timers (otherwise "Timer still pending").
- `film_capture/clips_test.dart` = 18 clips (opening/pomo/crown/lock/disp/vinyl/anal × dark/light + 4 editions),
  each asserting its steps. Gotchas fixed: `FocusAnalyticsDialog.show()` must not be awaited (completes on close);
  the record drawer uses local state (tap `vinyl_drawer_1_handle`, `02 · HARMONICS`, `load_track_button_<index>`);
  the analytics seed must not create a preferences row (it would force dark mode).
- `film_capture/run_clips.sh [--smoke] [clips…]`: one clip at a time in a 4 GB cgroup. Smoke = 1× into
  `~/.cache/zykl-film/smoke`; full = 3× into `~/.cache/zykl-film/frames` (log: `capture_full.log`).
- **ElevenLabs**: key in `11labs.md` at the repo root (now git-ignored, chmod 600; never print it). Generator:
  `promo/Video Motion v4 (wip)/audio/generate_audio.py sfx|music [N]`. The score is a composition plan with 13
  sections = storyboard scenes (82 s, music_v1, respect_sections_durations). The 14 cinematic SFX are generated
  (`audio/sfx/`). UI sounds = the app's own foley (`assets/audio/foley_*.wav`). Account: Starter, ~37k credits
  on 2026-10-02 (music ~900/min, SFX ~200 each).
- Security cleanup: removed a hardcoded (different, old) ElevenLabs key from the git-ignored
  `zykl.app/promo/scripts/generate_elevenlabs_sfx.py`. It was never committed.
- Next: owner approves the storyboard → `generate_audio.py music 2` → build `source_v4` (fork of
  zykl.app/promo/Video Motion 40s EN/source_v3: scene timeline per storyboard, phones load the new 3× clips,
  eased zoom keyframes per scene, crown counters) → render 4 masters one at a time, memory-capped → mix.

## 2026-10-02 (i) — Promo film v4: app footage rendered from the real widgets (no screen recording)  (status: PoC clip done)

- Owner wants the 40 s film remade with the current UI, including the new **crown-pull custom cycle**, and without
  screen recording (so auto-zoom stays sharp).
- **`film_capture/`** (outside `test/`, so the normal suite ignores it):
  - `capture_kit.dart`: loads real fonts (`monospace` = Noto Sans Mono, the Android system mono family; Roboto;
    MaterialIcons) instead of the test Ahem boxes; phone view 384×800 logical @3× = **1152×2400 PNG** frames;
    `FilmFinger` drives real pointer events frame by frame; `FilmRecorder` writes `NNNN.png` + `touches.json`
    (normalised finger position per frame, for auto-zoom).
  - `crown_clip_test.dart`: a scripted clip on the real `DeskCanvasScreen` under a fake clock (`withClock`,
    1 frame = 1/30 s): standby → pull crown → wind 40 → 8 → 20 → seat → press crown → countdown. It **asserts every
    stage** (a crown drag must exceed ~18 px slop + 8 px, so use ~48 px). `FILM_OUT` and `FILM_DARK` dart-defines.
  - `make_zoom_preview.py`: 4:5 preview with a camera that follows the finger.
- Run (≈1 frame/s, 360 frames ≈ 3 min), always memory-capped:
  `systemd-run --user --scope -p MemoryMax=4000M -p MemorySwapMax=512M -p CPUQuota=200% nice -n 19 flutter test film_capture/crown_clip_test.dart --dart-define=FILM_OUT=/tmp/zykl_film/crown`
- Output: `promo/Video Motion v4 (wip)/ZYKL_clip_crown_custom_preview_4x5.mp4` (promo/ is tracked in this repo; keep large renders out of commits).
- Film pipeline to reuse: `/home/tuneeca/RSQUARE/Android/zykl.app/promo/Video Motion 40s EN/source_v3`
  (`index.html` + `anim.js` + `render.mjs`, Playwright, 60 fps). Phones load `frames/<clip>/NNNN.jpg` at 30 fps,
  with clip lengths in `FR`. Clips needed: lock, pomo, disp, vinyl, anal (+L light variants), bauhaus, walnut,
  brass, titanium. Next: write the remaining clip scripts, add a crown scene to the storyboard, re-render the
  4 masters (dark/light × 16:9/9:16), one at a time, memory-capped.

## 2026-10-01 (h) — Console: fixed-width cycle track + quick sheets  (status: DONE in code, NOT built: owner reviews on Linux)

Owner decision: keep the Pomodoro Interval Engine in Settings (do not merge the steppers into the dial console:
it would shrink the dial), but make it reachable from the desk.
- **CYCLE capsule shrank with 5–8 cycles** (`chrono_profile_selector_widget.dart`): the capsule is inside a
  `FittedBox(scaleDown)` and drew one dot per cycle, so 8 cycles scaled the whole capsule, text included. New
  `_CycleTrack` is always 30 px wide: ≤ 4 cycles = round lamps (unchanged look), 5–8 = a segmented battery-style bar.
  Verified with a throwaway golden render: capsule width identical for 4 and 8.
- **Long-press CUSTOM** on the console now opens `showIntervalEngineSheet(context)` (before, it duplicated "tap
  active CUSTOM" = crown calibration). Calibration is still on tap-when-active and crown pull. Allowed while running
  (the steppers lock themselves).
- **Tap the TODAY tally** (right column of the desk plate, key `desk_spec_plate_goal`) opens
  `showDailyGoalSheet(context)`. The rest of the plate still opens the telemetry log. Note: the tally column is
  ~half the plate width.
- Sheets live in `lib/features/settings/presentation/settings_sections/quick_sheets.dart` (a part of the settings
  library) and reuse `_PomodoroIntervalEngineSection` and the new top-level `_stepperRow(...)` (was the instance
  method `_buildStepperRow`; it now takes `isDark`).
- Tests: the long-press test now expects the sheet; plate taps use the left side; new "TODAY tally opens the daily
  goal sheet" test. timer, desk and settings suites: 207 pass. analyze 0 issues.

## 2026-10-01 (g) — Focus Analytics: correct data + daily goal + streak  (status: DONE, universal APKs rebuilt, NOT committed)

**Bugs fixed (numbers were wrong):**
- **Double counting under Monastic Lockdown**: the timer recorded the cycle AND `FocusLockController.completeUnlock`
  recorded the lock duration as another "completed" session (25 min with lockdown showed 2 sessions / ~50 min).
  Now the lock records only when no timer ran during the lock (`noteTimerActivity()` from the chronometer on start
  and finish, plus the `isTimerRunning` probe wired in `chronoDialProvider`), only if ≥ 60 s, and flagged
  `isLockdownOnly = true`.
- **Completion rate was always 100%**: abandoned sessions were never stored. `ChronoDialController._discardSession()`
  (reset, profile/phase/target change, calibration) records a focus session abandoned after ≥ 60 s of focus as
  `isFinished = false` with the real focused seconds.
- **Daily average** divided by 7 / days-in-month even for the period in progress → now `_elapsedDays` (future period = 0).
- **Month chart**: 5 × 7-day buckets left an always-empty "W5" → 4 near-equal day ranges labelled `1–8`, `9–16`, …
- **Sessions lost when the app was closed**: `TimerForegroundService.onTimerFinished` stores finished focus sessions
  in SharedPreferences `zykl_pending_sessions` when `MainActivity.activeInstance == null` (Dart is dead).
  Flutter imports them via channel method `takePendingSessions` (`ChronoDialController.importPendingNativeSessions`,
  called in `DeskCanvasScreen.initState` and on resume). The completion PendingIntent now also carries the target minutes.
- Day view "BEST FOCUS" repeated the total → now the peak 4-hour bin (`08h · 50m`).

**Single rule set**: `lib/features/analytics/domain/focus_session_rules.dart`. `isCompletedCycle` = timer session and
finished. Minutes include lockdown-only. Completion rate = finished / timer sessions. Used by analytics, the desk
"TODAY" plate (`todayFocusStatsProvider`) and lifetime stats. **Use it for any new statistic.**

**DB schema v8** (migration `from < 8`): `timer_sessions.is_lockdown_only` (bool, default false) and
`desk_preferences.daily_goal_cycles` (int, default 4). Regenerated `app_database.g.dart` with build_runner.
Old rows stay as they were (old double counts can't be separated reliably).

**Features:**
- **Daily goal** (1–12, default 4): `DeskPreferencesController.setDailyGoalCycles`, a stepper "DAILY GOAL" in Settings →
  Pomodoro Interval Engine (editable while running). Desk plate: `TODAY: x / goal CYCLES`; the 4 LEDs are quarters of
  the goal (all lit when met, no longer modulo 4).
- **Focus streak**: `FocusStreak.compute` counts consecutive days with ≥ 1 completed cycle. The current streak survives
  until today ends; also tracks the best streak; DST-safe. Shown as `· 5D STREAK` on the plate and in a new
  `_GoalStreakPanel` in the analytics dialog (goal meter + streak + best).

**Tests**: new `test/features/analytics/focus_session_rules_test.dart` (8), `test/core/focus_lock_no_double_count_test.dart` (6),
plus plate goal/streak and goal clamp tests. Updated: month buckets, "4 CYCLES" ambiguity, `TimerSession(isLockdownOnly:)`
in the desk tests. Full suite `flutter test -j 1`: **447 pass**. Kotlin release compiles.

**Backlog (analytics, not done):** tasks stamped DONE per period, "most productive hours", CSV export (local),
tap a bar for detail, refresh the dialog at midnight.

## 2026-10-01 (f) — Cinematic opening + seated crown  (status: DONE, universal APKs rebuilt, NOT committed)

- Owner feedback after the device test: alarm preview audio is now instant (entry 1 confirmed working). Two more
  requests: the opening was too fast, and the crown looked like it was floating in light mode.
- **Opening** `takt_opening_screen.dart`: 1.8 s → 4.2 s (`_totalMs`, `_seatMs = 2900`). Same choreography with more
  breathing room, a 200 ms hold on the full lockup, and the hand-off to the desk now runs 900 ms (`easeInOutCubic`,
  scale 1.06 → 1). Tap-to-skip and the reduced-motion static lockup are unchanged. The prefs safety timeout stays 3 s.
  Timeline is documented in the class doc comment. Test updated (not navigated at 2 s, navigated after 4.2 + 0.9 s).
- **Crown** `crown_push_button.dart` + `chrono_dial_widget.dart`: it actually hovered. The crown box ended at y=28 but the
  bezel edge is at y=24+8=32 (painter `outerRadius = size/2 - 8`). Crown is now `Positioned(top: 6)` (collar seated
  2 px into the bezel), with a darker gradient collar, a radial contact shadow (`crown_socket_shadow`), dark knurl
  grooves and a slightly stronger shadow on light finishes (`isLightFinish` = first gradient colour luminance > 0.4).
  Crown box (36×28) and cap positions (12/16/4) are unchanged, so crown tests stay valid; the dial test now expects top 6.
  Verified visually with a throwaway golden render in light and dark.
- Verified: analyze 0 issues; timer and opening tests pass.

## 2026-10-01 (e) — Google Play Billing for Studio PRO + Gradle memory fix  (status: CODE DONE, NOT built, NOT committed)

**Business decision (owner, 2026-10-01; REVISED 2026-10-02, see entry (n): no paid packs, all future content free for PRO):** keep a one-time PRO, no "PRO Plus" or subscription. PRO = every core
edition and soundscape, including future core additions. Optional themed packs and a tip jar may come later as
separate one-time products. Launch price Rp 69.000, which may rise later (to Rp 89–99k) by changing the price in Play Console only.

- **Gradle froze the PC**: `android/gradle.properties` had `-Xmx8G` on a 7.6 GB machine. Now `-Xmx3g`,
  `workers.max=2`, `kotlin.daemon.jvmargs=-Xmx1g`. Still run with `nice -n 19 ./gradlew --no-daemon` and kill `java` afterwards.
- **Security bug fixed**: in release builds the PRO dialog's "UNLOCK NOW (SIMULATED)" button unlocked PRO for free
  until restart. Simulation is now only reachable when `AppSecurityConfig.isProSimulationEnabled`.
- **Billing**: `in_app_purchase` (Play Billing Library 8.0.0, auto-adds `com.android.vending.BILLING`; verified in the
  merged manifest).
  - `lib/core/billing/pro_store.dart`: `kStudioProProductId = 'studio_pro_lifetime'` (**must match Play Console; IDs
    can never be reused**), plus a `ProStore` seam and the `PlayProStore` implementation.
  - `lib/core/billing/pro_purchase_controller.dart`: `proPurchaseProvider`. States: unavailable / idle / purchasing /
    pending / owned. At launch it calls `restorePurchases()`; `purchased`/`restored` → `setProSimulated(true)` (after
    `prefs.ready`). Every purchase is acknowledged via `completePurchase`, otherwise Google auto-refunds after 3 days.
    Ownership is never trusted from the DB: release builds start locked each launch. Refunds simply stop restoring.
    Pending (Indomaret/Alfamart cash) is shown in the dialog and unlocks later via the stream.
  - Started eagerly in `DeskCanvasScreen.initState` (`ref.read(proPurchaseProvider)`). No-op in simulation/debug
    builds (`proStoreProvider` returns null), so tests and dev-pro APKs never touch Play.
  - Legacy name: `DeskPreferencesState.isProSimulated` now means "PRO unlocked" (simulated or purchased).
- **PRO dialog** (`studio_pro_dialog.dart`): real BUY (`UNLOCK · <Play price>`), RESTORE, pending/error messages.
  Removed the fake "47% OFF / Rp 129.000 / $9.99" (misleading-pricing policy risk). Benefits now accurate:
  8 more editions, 12 more soundscapes, future core additions. Widgets and focus lock are free, so they are no longer
  listed as PRO.
- **Website** (`/home/tuneeca/RSQUARE/Android/zykl.app`, edited locally, NOT committed/deployed): Terms, FAQ and
  HonestSpecs now say launch price + future core additions included + optional packs possible.
- Tests: `test/core/billing/pro_purchase_controller_test.dart` (7 cases); the dialog test now asserts there is no fake discount.
  Verified: analyze 0 issues; billing, settings, desk, opening, smoke tests pass; Kotlin compiles.

**Owner's Play Console steps (in order):** 1) Payments profile (category "Computer Software", support
support@zykl.app, statement name "ZYKL RSQUARE"). 2) Upload an AAB that contains this billing code to Internal testing.
3) Monetize with Play → One-time products → create `studio_pro_lifetime`, Rp 69.000, Activate. 4) Setup → License
testing → add tester emails. 5) Test buy / reinstall / restore on a device installed via the Internal testing link
(sideloaded APKs cannot buy).

## 2026-10-01 (d) — Reduce motion, contrast (WCAG AA), settings sheet split  (status: DONE, NOT built, NOT committed)

- **Reduce motion** (Android "Remove animations" → `MediaQuery.disableAnimations`):
  - `vinyl_player_widget.dart`: platter does not spin and the per-frame ticker never runs (`_syncPlatter`).
    Tonearm/strobe still show the playing state. Test: "platter stays still when the system removes animations".
  - `desk_canvas_screen.dart`: parallax sensors run only if `parallaxEnabled && !_reduceMotion` (`_syncSensors`).
    `parallaxProvider.reset()` is now deferred by a microtask because it can run in `didChangeDependencies`.
  - The opening screen already handled reduced motion (static lockup).
- **Contrast audit** (`test/app/theme/contrast_test.dart` now enforces 4.5:1 on all 12 editions × light/dark):
  - Primary chassis text was already fine (8.8–15.8:1).
  - Light-mode muted text `chassisMutedTextColor` went from 60% to 75% alpha (`0xBF1B1E23`): 3.5:1 → ≥4.99:1.
  - Amber used as TEXT on light panels was 1.0–2.3:1. New `TaktColors.amberInk` (#7A4A12) and
    `TaktColors.amberText(isDark)` (filament on dark, ink on light). Applied to 27 `TextStyle`s in the settings
    sheet, studio PRO dialog, feedback dialog, analytics dialog + bar chart and the vinyl disc drawer.
    Decorative amber (LEDs, borders, fills, icons) was intentionally left alone. **Use `amberText(isDark)` for any new
    amber text.** Always-dark displays (flip digits, VU meter) keep `filamentAmber`.
  - ⚠ Visual review on emulator (light mode): amber labels such as EQUIPPED, PRO, section titles, analytics totals
    are now dark amber/brown. If any of them sits on a dark inset in light mode, switch that one back to `filamentAmber`.
- **Settings sheet split** (pure move, no logic change, verified token-identical): `takt_settings_sheet.dart`
  2676 → 1404 lines. New `part` files in `lib/features/settings/presentation/settings_sections/`:
  `alarm_acoustics_section.dart`, `pomodoro_interval_section.dart`, `hardware_editions_section.dart`,
  `section_header.dart`. They are `part of` the sheet, so private names stay shared and imports live only in the
  main file. The card builders (`_build…Card`) remain in the State class (moving them would require extensions plus
  protected `setState`).
- Verified: analyze 0 issues; every test folder run with `-j 1` (app, core, features/*, smoke, tool): all pass.

## 2026-10-01 (c) — Notification permission + resume re-sync  (status: DONE, NOT built, NOT committed)

- **Bug: Android 13+ never asked for `POST_NOTIFICATIONS`** (targetSdk 35). The countdown notification, the
  "session done" alert and the vinyl media notification were silently blocked. Fix in `MainActivity.kt`:
  `requestNotificationPermissionOnce()` runs on the first `startService` (in context, not at launch), once per
  install (SharedPreferences `zykl_permissions/post_notifications_asked`). On grant mid-session,
  `TimerForegroundService.ACTION_REFRESH_NOTIFICATION` re-posts the ongoing notification. If the user denies,
  we don't ask again; they can enable it in system settings. The alarm sound still plays either way.
- **Resume re-sync (closes the "clock moved forward" gap)**:
  - Native: `TimerForegroundService.deadlineElapsed` / `isCountingDown` (companion, boot-clock). The deadline is
    kept after completion and cleared on stop. New `com.takt.desk/timer_service` method `getRemainingMillis` →
    `{remainingMillis, running}` or null (negative = finished).
  - Dart: `TimerBackgroundService.status()` → `NativeTimerStatus?`; `ChronoDialController.resyncWithNative()`
    catches up if Dart is behind, gives time back if Dart over-counted (forward jump), and if native already
    finished it advances the phase with `tick(..., ringAlarm: false)` (native already rang, so no double chime).
    Drift < 1 s is ignored. Triggered by an `AppLifecycleListener(onResume)` in `desk_canvas_screen.dart`.
  - Tests: `test/features/timer/chrono_dial_resync_test.dart` (4 cases).
- Verified: analyze 0 issues; `flutter test -j 1 test/features/timer test/features/desk` 152 pass; Kotlin compiles.
- To check on emulator (API 33+): first START → permission dialog appears; allow → countdown notification shows.
  Start 2 min, background the app, change the system time +10 min, reopen → time shown must still be about 2 min.

## 2026-10-01 (b) — "Other bugs & risks" pass  (status: DONE, NOT built, NOT committed)

- **Clock robustness (Dart)** `chrono_dial_controller.dart`: `_elapsedSeconds()` clamps negative wall-clock
  deltas to 0, so setting the clock back (manual or NTP) never adds time. Wall-clock is kept on purpose: Dart's
  `Stopwatch` uses CLOCK_MONOTONIC, which stops in Android deep sleep, so it could not catch up after suspension.
  A forward clock jump still shortens the session (can't be told apart from suspension in Dart). The native
  alarm below covers this case. Test: `test/features/timer/chrono_dial_clock_test.dart`.
- **Clock robustness (native)** `TimerForegroundService.scheduleExactCompletion()` now triggers on
  `ELAPSED_REALTIME_WAKEUP` (boot-time clock: immune to clock changes, counts through deep sleep). `endAt` (epoch)
  is still the session identity and drives widgets/notification chronometer.
- **Silent DB errors**: `recordTimerSession` and task writes in `receipt_runner_controller.dart` now
  `debugPrint` failures (`_logDbError`) instead of swallowing them. No retry; UI behaviour unchanged.
- **Foreground service type**: kept `specialUse`, which is the correct type for a user-started countdown
  (`shortService` = 3 min max, `mediaPlayback` would be a false declaration). Rewrote
  `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` in the manifest as a clear justification for Play review. Paste the same text
  in Play Console → App content → Foreground service permissions.
- **Removed unused `rive`** dependency and the empty `assets/rive/` folder (no `package:rive` import anywhere).
  `pubspec.lock` updated via `flutter pub get`.
- Verified: `flutter analyze` 0 issues; `flutter test -j 1 test/features/timer test/features/tasks` pass (120);
  Kotlin compiles. The full suite was not re-run, to save the user's CPU.
- ⚠ Resource note: machine is 4 cores / 7.6 GB. Use `flutter test -j 1 <dir>` and `./gradlew --no-daemon`;
  kill leftover `java` daemons afterwards. Don't `pkill -f kotlin-daemon` from the same shell: the pattern matches
  the shell itself.

## 2026-10-01 — Audio alarm fix, exact alarm, audio compression, a11y  (status: DONE, NOT built, NOT committed)

### 1. Alarm-chime audition needed many taps  → fixed (native side was never done before)
- Root cause: Dart `previewAlarmChime()` already sent `preview:true`, but `MainActivity.kt` ignored it and ran
  every tap through `shouldPlayAlarm()` (3.5 s global de-dup shared with the real alarm), dropping taps.
- Fix: new `EffectSoundPlayer.kt` (SoundPool, USAGE_MEDIA). Samples are decoded once at engine start; a tap
  plays instantly, replaces the previous preview, honours `volume`, and a tap before the sample finished loading
  is queued and fired from the load callback. Foley (`playFoley`) uses the same pool (overlapping).
- `playAlarmChime` in `MainActivity.kt`: `preview == true` → SoundPool path, **skips** `shouldPlayAlarm()`.
  Real alarm path unchanged (MediaPlayer, USAGE_ALARM, 3.5 s de-dup vs `TimerForegroundService`).
- Asset→file maps now live in `MainActivity` companion (`FOLEY_ASSETS`, `ALARM_ASSETS`). Add new chimes there
  AND in `lib/features/timer/domain/alarm_chime.dart` AND `TimerForegroundService.getAlarmAssetPath`.
- Tests: `alarm_acoustics_settings_test.dart` now expects `previewedChimes` on tile tap (was stale).

### 2. End-of-session alarm now exact (works with screen off / Doze)
- Before: `Handler.postDelayed` (uptime clock, stalls while CPU sleeps) + only a 3.5 s wake lock at the end.
- Now: `TimerForegroundService.scheduleExactCompletion()` → `AlarmManager.setExactAndAllowWhileIdle(RTC_WAKEUP)`
  with a `PendingIntent.getService` (`ACTION_COMPLETE`, extras: end epoch, phase, chime id). Falls back to
  `setAndAllowWhileIdle` if exact alarms are denied (API 31–32 without grant). Handler stays as same-process fallback.
- `onTimerFinished(phase, endAt)` is idempotent via `lastCompletedEndAt`. Alarm cancelled in start/stop/finish
  (NOT in `onDestroy`, so it survives an unexpected service kill).
- Manifest: `SCHEDULE_EXACT_ALARM` (maxSdk 32) + `USE_EXACT_ALARM` (API 33+, timer/alarm app category).
  ⚠ Play Console: declare exact-alarm use (core function: timer) in App content → expect review questions.
- Removed unused `HIGH_SAMPLING_RATE_SENSORS` (parallax uses `SensorInterval.uiInterval`, paused on lifecycle).
- NOT verified on a real device/emulator: set a 1-min focus, lock screen, confirm bell fires on time.

### 3. Audio compression (37 MB → 5.7 MB)
- `assets/audio/vinyl_*.wav` (20 loops, 22.05 kHz mono, 40 s) → `vinyl_*.ogg` (Vorbis q4, ffmpeg). Alarm + foley
  stay WAV (tiny, latency-critical). Unused `binaural_alpha_432.wav` and `vinyl_surface_crackle.wav` were moved out.
- Lossless originals: `assets_src/audio_wav/` (NOT bundled; not in pubspec assets). Regenerate OGG with:
  `ffmpeg -i X.wav -c:a libvorbis -q:a 4 X.ogg`. The python generators in `scripts/` still write `.wav` into
  `assets/audio/` — re-encode after running them.
- Updated paths in `vinyl_track.dart`, `MainActivity.kt`, `MediaNotificationService.kt`, `vinyl_audio_assets_test.dart`.
- ⚠ To verify by ear on emulator: loops (MediaPlayer `isLooping`) must be gapless at the 40 s seam. If a click/gap
  is audible, try `-c:a libopus -b:a 96k` or encode with a longer crossfade; fall back to WAV only for that track.

### 4. Accessibility
- `Semantics` added: dial (label "Focus timer, M minutes S seconds remaining, running/paused", tap toggles),
  crown button, theme switch, settings rivet tooltip. Test: `chrono_dial_widget_test.dart` ("exposes the countdown").
- Painters already had RepaintBoundary / cached texture (earlier agent); nothing more done there.

### Backlog (not done, ordered by value)
1. Verify items above on emulator/device (gapless OGG loops, exact alarm with screen off, preview instant tap).
2. ~~FGS type~~ (kept specialUse + justification, see entry b). ~~Clock robustness~~ (entry b).
3. ~~Resume re-sync~~ done (entry c). ~~POST_NOTIFICATIONS~~ done (entry c).
4. ~~Swallowed DB errors~~ now logged (entry b); add retry/user-visible error if it shows up in practice.
5. ~~rive~~ removed (entry b).
6. ~~Settings split, contrast, reduce motion~~ done (entry d). Possible follow-up: move the `_build…Card` methods into widgets.
7. ~~Play Billing~~ code done (entry e). Remaining: owner's Play Console steps, real-device purchase test, website deploy.
8. Replace default `README.md`; commit work by topic; ~~upgrade deps~~ done in v1.0.3 (riverpod 3 and flutter_lints 6 still pending).
9. Note: during this session `chrono_dial_widget.dart` was modified by something other than the agent
   (likely IDE format-on-save); re-run `flutter analyze` after pulling external edits.
