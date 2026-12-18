# Bodhi Timer for Android 17

Bodhi Timer is a meditation timer with bells, singing bowls, presets, and consecutive intervals. This is an independent Android build of [yuttadhammo/BodhiTimer](https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef). The [iPhone project](https://github.com/wgj/BodhiTimer/tree/main) remains on the main branch.

## Install

[Download Bodhi Timer 6.4.0 for Android (signed APK)](https://github.com/wgj/BodhiTimer/releases/download/android-v6.4.0/BodhiTimer-6.4.0.apk) · [Release notes and checksum](https://github.com/wgj/BodhiTimer/releases/tag/android-v6.4.0)

1. Open the APK on your phone. If prompted, allow the browser or file manager to install this app. You can revoke that permission afterward.
2. Open Bodhi Timer. Allow notifications to see the countdown and silent timer alerts.
3. Set the phone’s **Alarm volume**, then try a short timer with the screen off. Use **Preferences → Test Sound** to check the selected bell.

This build uses `io.github.wgj.bodhitimer` and has its own signing key. It installs alongside the original app and keeps separate settings. Future updates from this fork must use the same key. The timer and included sounds work offline without Google Play services. Voice input requires a compatible speech recognizer.

## Changes in 6.4.0

Updated December 17, 2026 by wgj, based on upstream 6.3.0. This release targets Android 17 (API 37) and retains Android 6.0 (API 23) as the minimum.

- Android schedules the next exact alarm, even when the screen is off. A foreground service plays each bell on the alarm audio stream and exits after playback.
- The timer restores its current interval after Android reclaims the app process. A reboot or a force-stop cancels scheduled alarms. Start a new timer afterward.
- The controls account for system bars, display cutouts, and the keyboard. Pickers use Android’s file access controls for custom sounds and images.
- The app requests notification access. You can decline and still use audible timers. Review [privacy and permissions](PRIVACY.md).

## Build and test

Use JDK 17, Android SDK Platform 37.2, Build Tools 37.0.0 and Android SDK Platform Tools. Set `ANDROID_HOME` to the SDK directory or supply `sdk.dir` in `local.properties`. The checked-in wrapper uses Gradle 9.6.1 and Android Gradle Plugin 9.4.1.

```sh
./gradlew testDebugUnitTest lintDebug assembleDebug assembleRelease
# With an Android 17 emulator or test device connected
./gradlew connectedDebugAndroidTest
```

The debug package has a `.debug` suffix. The release build produces `app/build/outputs/apk/release/app-release-unsigned.apk`. To sign your own build, point `KEYSTORE` and `KEY_ALIAS` at your own key and enter its password when prompted.

```sh
tools="$ANDROID_HOME/build-tools/37.0.0"
"$tools/apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
  --out BodhiTimer.apk app/build/outputs/apk/release/app-release-unsigned.apk
"$tools/apksigner" verify --verbose --print-certs BodhiTimer.apk
"$tools/zipalign" -c -P 16 4 BodhiTimer.apk
```

## Upstream screenshots

| Timer&nbsp; &nbsp; &nbsp;  | Setting up timer | Customization | Settings |
| :--: | :--: | :--: | :--: |
| ![Timer](/fastlane/metadata/android/en-US/images/phoneScreenshots/1_en-US.png) | ![Setting up timer](/fastlane/metadata/android/en-US/images/phoneScreenshots/2_en-US.png) | ![Customization](/fastlane/metadata/android/en-US/images/phoneScreenshots/3_en-US.png) | ![Settings](/fastlane/metadata/android/en-US/images/phoneScreenshots/4_en-US.png) | 

## How to use

Tap the clock in the top left and scroll to the duration you want. Hold one of the four preset buttons to save that time. Tap **Adv** to use an interval sequence, or hold it to edit the sequence.

Pause / resume via the button in the bottom left, and stop the timer via the button in the bottom right.  The top right button is the preference button.

Choose the Bodhi leaf, a custom image, or the Enso circle in Preferences.

If you enable Do Not Disturb during a session, check that your selected mode allows alarms.

## Features

- minimalist full screen UI, no clutter
- uses scroll and fling gestures to set the time
- set up to four presets on the time chooser

- choose a fading image (the Bodhi leaf by default) or the animated Enso brush circle
- option to use custom image for fade in

- option for timer auto-restarting
- option to set multiple consecutive timers via the "adv" button
- speech recognition via long-press on clock button (set multiple timers separated by the word "again")

- includes different meditation timer sounds (Burmese bell, Tibetan bell, Tibetan singing bowls, Zen gong, and bird song)
- option to use any ring tone as timer sound
- option to use custom sound file as timer sound
- other apps can start an alarm using a deep link like `bodhi://timer?times=60,120`

- licensed under the [GPL 3+](https://www.gnu.org/licenses/gpl.html)

## Credits

Copyright © 2014–2022 BodhiTimer developers. Distributed under [GPL-3.0-or-later](LICENSE), without warranty.

Some code is based on the free and open source [TeaTimer by Ralph Gootee](https://play.google.com/store/apps/details?id=goo.TeaTimer).

The Enso image was drawn by Ryōnen Gensō (1646-1711).
Next to the Enso she has written:
"When you do understand yourself fully,
there is not one thing."

Singing Bowl Low sound
[Recorded by juskiddink](https://freesound.org/people/juskiddink/sounds/122647/)
Licensed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).


<!-- Regenerate: pandoc -f gfm -t html -o fastlane/metadata/android/en-US/full_description.txt README.md -->
