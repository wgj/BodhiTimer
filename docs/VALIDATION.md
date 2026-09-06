# Validation

Checked on September 5, 2026, with Xcode 26.5 and an iPhone 17 Pro simulator running iOS 26.5. Deployment target: iPhone, iOS 26.0 or later.

The complete **46-test run passed** at 15:00 MDT.

## Build and automated tests

- The simulator Debug build and app launch passed.
- **42 unit tests passed:** 15 timer-engine tests, 9 store tests, 12 lifecycle/delivery tests, and 6 speech-parser tests.
- **4 UI tests passed:** preset hold/tap, pause/Clear/replay, Advanced sequences, Preferences/themes/animation/About, and typed speech input with completion and relaunch.
- A preset gesture defect found by the first UI run was fixed. Holding a preset or Adv now performs only the hold action.
- Opening an installed app through the URL scheme exposed a missing scene-manifest entry. The corrected build launched from `bodhitimer://timer?times=30` and started the timer.
- The final Preferences test also checks volume adjustment, persistence after reopening the screen, and scrolling past the sliders.
- Timer ticks and foreground notifications share one delivery handler. New tests cover both arrival orders, silent background catch-up, cold launch, and stale callbacks after Clear or pause/resume.
- Stopped simple timers now refresh after sound/preparation changes. Tests confirm that this survives relaunch and leaves Advanced/deep-link sequences intact.

The unit tests cover precise deadline boundaries, sparse updates, preparation, pause/resume, saved-state recovery, auto-restart, bounded notification forecasts, invalid durations, preset clearing, custom sound path validation, and the Android volume curve. They do not depend on wall-clock sleeps.

Run all tests with `./scripts/ios.sh test`. Test results are stored under `build/DerivedData/Logs/Test`. The final result bundle is `Test-BodhiTimer-2026.09.05_14-58-28--0600.xcresult`. Screenshots exported from that run are in `artifacts/final-ui-tests`, with named copies in `artifacts/screenshots`. Logs are in `artifacts/validation`. Generated build and test artifacts are excluded from Git.

## Background notification check

A normal installed build started a 30-second timer through its URL scheme. Notification permission was allowed. The app moved to the background and became suspended at 14:49:13 MDT. At 14:49:34 MDT, SpringBoard fired the scheduled notification, completed its delivery pipeline, and saved it to delivered notifications. The notification had alert content and sound enabled.

This confirms simulator delivery while the app is suspended. It does not establish audible volume on a physical iPhone. A banner screenshot was not captured.

## Visual checks

The Timer, time picker, Advanced editor, Preferences, theme dialog, and About screenshots were inspected. The layouts were built from the pinned Android XML and Kotlin source. The four upstream phone screenshots were also inspected. An Android emulator was not run, so this is source-based screen matching, not a pixel-difference certification.

The port uses the original brush vectors, Bodhi leaf, fonts, and sounds. Vector conversions were visually checked. All 17 bundled CAF files decoded with Apple's audio tools. The asset catalog references and source hashes were checked. Asset provenance and licenses are in `BodhiTimer/Resources`.

## Remaining device checks

- Real microphone and speech-recognition permissions, including denied permissions. The typed input path and parser are tested.
- Photo and audio import through the iPhone system pickers. These paths build but have not been exercised with user files.
- Audible alarms with the screen locked, silent mode, Focus, and connected audio devices.
- Long unattended or repeated sessions that exhaust the 60-boundary notification queue.
- Small iPhone displays, landscape layout, and extended VoiceOver use.

See the README for the supported iPhone behavior and the Android-specific controls that iOS cannot reproduce.
