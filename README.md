# Bodhi Timer for iPhone

A native SwiftUI countdown timer for **iPhone with iOS 26 or later**. Set a meditation timer or a sequence of intervals, with bells, singing bowls, and the original Enso and Bodhi leaf artwork.

This is an independent iPhone fork of [Bodhi Timer by yuttadhammo and the BodhiTimer developers](https://github.com/yuttadhammo/BodhiTimer). It is maintained separately at [wgj/BodhiTimer](https://github.com/wgj/BodhiTimer).

<p>
  <img src="docs/images/timer-light.jpg" alt="Bodhi Timer with the Enso circle and light theme" width="240">
  <img src="docs/images/timer-black.jpg" alt="Bodhi Timer with the Bodhi leaf and black theme" width="240">
</p>

## Features

- Single timers, four presets, and consecutive intervals with individual sounds.
- Preparation time, pause and resume, and automatic repeat.
- Bells, gongs, singing bowls, bird song, and imported audio.
- Enso circle or fading image animation, custom images, and four color themes.
- Typed durations and optional English speech input.
- Saved settings and timer state across app launches. No accounts, ads, or analytics SDKs.

Background alerts require notification permission and follow iPhone sound, silent-mode, and Focus settings. Long or repeated sessions can outlast the queue of 60 upcoming alerts while the app stays closed. Reopen the app to refresh the queue. Imported alert audio uses its first 29 seconds. Optional speech recognition may use Apple's Speech service.

## Build and run

Open [BodhiTimer.xcodeproj](BodhiTimer.xcodeproj) in **Xcode 26 or later**. Select the **BodhiTimer** scheme and an iPhone simulator, then Run. For a physical iPhone, select your development team under Signing & Capabilities.

From the repository root:

```sh
./scripts/ios.sh build
./scripts/ios.sh run
./scripts/ios.sh test
```

The script uses Xcode at `/Applications/Xcode.app` and one available iPhone simulator. Set `DEVELOPER_DIR` to use another Xcode installation, or `BODHI_SIMULATOR_ID` to select a simulator. If XcodeGen is installed, the script regenerates the project from [project.yml](project.yml); put your `DEVELOPMENT_TEAM` and bundle identifier there to retain signing changes. The checked-in Xcode project also works without XcodeGen.

## Help and release status

Read the [support guide](docs/app-store/support.md) for timer controls and troubleshooting, or [report an issue](https://github.com/wgj/BodhiTimer/issues). See the [privacy policy](PRIVACY.md) for local storage and optional permissions.

Version **1.0.0 (1)** was submitted to App Review on **September 5, 2026**. Its status at submission was **Waiting for Review**. This does not indicate App Store approval or availability. See the [submission record](docs/app-store/README.md).

For implementation details, see the [validation notes](docs/VALIDATION.md) and [Android screen map](docs/ANDROID_SCREEN_MAP.md). The port's reference is Android 6.3.0 at commit [`bf90509d68746f8e0baebddc6189534ac69f81ef`](https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef).

## Source and licenses

The default `main` branch has an independent Git history and keeps the native iPhone project at the repository root. The preserved [`master` branch](https://github.com/wgj/BodhiTimer/tree/master) and [`ios-v1.0.0-build1` tag](https://github.com/wgj/BodhiTimer/tree/ios-v1.0.0-build1) retain the original combined source layout for the submitted release, with the iPhone project under `ios/`. See [source and release details](docs/app-store/SOURCE_RELEASE.md).

This fork is free software under **GPL-3.0-or-later**, without warranty. Original software and artwork notice: Copyright (C) 2014-2022 BodhiTimer developers. The iPhone port and asset conversions were made on September 5, 2026.

Credits include the BodhiTimer developers, Ralph Gootee's TeaTimer, Ryōnen Gensō's Enso, Adobe's Source Sans Pro, and juskiddink's singing bowl recording. The font uses SIL OFL 1.1; the low singing bowl recording and its adaptations retain CC BY-SA 3.0.

Original artwork, audio, fonts, and editable image files are preserved in [asset-sources](asset-sources/README.md), without the Android application code. Read [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), [asset credits](BodhiTimer/Resources/AssetCredits.md), and [asset provenance](BodhiTimer/Resources/AssetProvenance.json). The app also includes these notices in Preferences → About. This fork does not imply endorsement by the original authors.
