# Bodhi Timer for iPhone

An independent iPhone fork and native SwiftUI port of [Bodhi Timer for Android by yuttadhammo and the BodhiTimer developers](https://github.com/yuttadhammo/BodhiTimer), for **iPhone with iOS 26 or later**. This fork is maintained separately at [wgj/BodhiTimer](https://github.com/wgj/BodhiTimer). The app name remains **Bodhi Timer**.

The screen reference is Android 6.3.0 at commit [`bf90509d68746f8e0baebddc6189534ac69f81ef`](https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef), the upstream HEAD inspected on September 5, 2026. The remake preserves the original brush artwork, Source Sans Pro font, sounds, screen order, and controls.

## Run

Open `BodhiTimer.xcodeproj` in Xcode 26 or later. Select the **BodhiTimer** scheme and an iPhone simulator, then Run.

Or use the included script:

```sh
./scripts/ios.sh run
./scripts/ios.sh test
```

The script uses full Xcode at `/Applications/Xcode.app`, selects one available iPhone simulator, and leaves other simulators alone. Set `DEVELOPER_DIR` for another Xcode installation. Set `BODHI_SIMULATOR_ID` to choose a specific simulator. If XcodeGen is installed, the script regenerates the project from `project.yml`. The checked-in project also works without XcodeGen.

For a physical iPhone, select your own development team in Xcode's Signing & Capabilities panel.

## Screens and controls

- **Timer:** clock top left, preferences top right, play/pause bottom left, Clear bottom right. The time sits inside the original Enso or over the fading Bodhi leaf.
- **Time picker:** horizontal Hrs/Min/Sec strips, four presets, Adv, Cancel, and OK. Tap a unit label to reset it. Hold a preset to save the selected time. Tap a saved preset to start it.
- **Advanced:** consecutive timers with individual sounds. Add and delete intervals, then Save. Hold Adv to edit the list; tap Adv to start it.
- **Preferences:** original Sound, Notification, Visual, and Misc sections. Includes start/end sounds, preparation, volume, themes, custom images, display controls, speech input, and auto-restart.
- **About:** iPhone fork notice, upstream link, original help and credits, and offline license texts.
- **Speech:** hold the clock, then tap Start Listening, or type a duration. For example, `thirty minutes again one hour`. The preference can swap tap and hold.

Clear and normal completion restore the last full timer list. Play starts it again. Settings, presets, lists, and running or paused timers survive relaunch. The timer uses saved deadlines rather than counting UI ticks.

When a simple timer is stopped, changes to its sound or preparation time update the saved timer, as on Android.

Deep links accept seconds: `bodhi://timer?times=60,120`. The alias `bodhitimer://timer?times=60,120` is useful when another app also registers `bodhi`.

## iPhone behavior

The app matches the in-app Android layouts. Safe areas, system permission prompts, photo/file selectors, and the speech surface follow iPhone requirements. The current interface and speech grammar are English.

- iOS Focus is controlled by the user. The Do not Disturb row explains this. The obsolete Android notification method is shown as unavailable.
- System Tone uses the iOS default notification sound; iOS does not expose Android's ringtone library picker.
- Background alerts require notification permission and follow iPhone sound, silent-mode, and Focus settings. Foreground volume follows Sound Volume. Background volume is set by iOS.
- The app schedules up to 60 upcoming notification boundaries and refreshes them while active or on return. Very long sequences or repeated sessions can outlast that queue while the app stays closed. The saved timer still catches up when reopened.
- Imported alert audio uses its first 29 seconds. The original bundled recordings are included, with full in-app versions of the two recordings that exceed the conservative 29-second alert limit.
- Android home-screen widgets and Android system settings screens are not reproduced as iPhone widgets.

The source contains conflicting first-launch defaults. This port uses the preference defaults consistently: Day & Night, Enso, full-screen timer, 90% volume, no preparation, Bell 1 (3 times), and no start sound. The picker starts at two minutes. Like current Android code, Start Sound plays at the end of preparation; no preparation means no start sound. Zero or invalid intervals are rejected, and clearing a preset correctly removes its stored value.

See [the complete Android screen map](docs/ANDROID_SCREEN_MAP.md) for source locations and layout details, and [validation notes](docs/VALIDATION.md) for checks and remaining device tests.

## Source and credits

This fork is provided under **GPL-3.0-or-later**, without warranty. The Swift port and asset conversions were made on September 5, 2026. Original notice: Copyright (C) 2014-2022 BodhiTimer developers. Publishing this fork under another developer's name does not transfer authorship of the upstream work. See [NOTICE.md](NOTICE.md), [LICENSE](LICENSE), [asset credits](BodhiTimer/Resources/AssetCredits.md), and the machine-readable asset provenance file.

Credits include the Bodhi Timer developers, Ralph Gootee's TeaTimer, Ryōnen Gensō's Enso, Adobe's Source Sans Pro, and juskiddink's singing bowl recording. Font and recording licenses are included under `BodhiTimer/Resources/Licenses`.

This repository supplies local source and an Xcode project. It does not include an App Store or TestFlight release.

The GPL/App Store project issue was marked **resolved at the publisher's request on September 5, 2026**. See [the release record](docs/DISTRIBUTION.md) for that decision, the review background, and the continuing source and license requirements.
