# Bodhi Timer iPhone fork and asset notices

This app is an independent iPhone fork of Bodhi Timer by yuttadhammo and the BodhiTimer developers. It is maintained separately from the upstream Android project. The original software and artwork notice is: Copyright (C) 2014-2022 BodhiTimer developers.

iPhone fork source: https://github.com/wgj/BodhiTimer
Original Android source: https://github.com/yuttadhammo/BodhiTimer

The SwiftUI port, iPhone platform services, and asset conversions were made on September 5, 2026. These changes include native timer screens, stored timer state, iOS notifications, speech input, and conversion of Android artwork and audio to iOS formats. Changes do not imply upstream endorsement or transfer ownership of the original work.

The fork is licensed under GNU GPL version 3 or later. It is distributed without any warranty, including merchantability or fitness for a particular purpose. The complete GPL, CC BY-SA, and SIL Open Font License texts can be read in the app's About dialog without a network connection.

These assets come from [yuttadhammo/BodhiTimer](https://github.com/yuttadhammo/BodhiTimer), commit [`bf90509d68746f8e0baebddc6189534ac69f81ef`](https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef). The upstream project is distributed under GNU GPL version 3 or later. Its complete license is included in `Licenses/BodhiTimer-GPL-3.0.txt`. Separate notices for the font and low singing bowl sound are retained below.

`AssetProvenance.json` records each source path, SHA-256 hash, and conversion. The helper script is `scripts/prepare-upstream-assets.py` in this iPhone port. No replacement artwork or audio was generated.

## Artwork

The `set`, `preferences`, `play`, `pause`, and `stop` images are the original hand-drawn Android vector paths. Their source files state: Copyright (C) 2014-2022 BodhiTimer developers; distributed under terms of the GNU GPLv3 license.

The `enso` image is the original Android vector artwork. The upstream README credits Ryōnen Gensō (1646-1711). Its accompanying inscription is: “When you do understand yourself fully, there is not one thing.” The port retains the original white fill. Views can tint it with SwiftUI template rendering.

The `leaf` image is a byte-for-byte copy of the original `app/src/main/res/drawable-xxhdpi/leaf.png`. It retains the complete 1024×1024 transparent canvas and original colors.

`launcher` combines the original `drawable-v24/ic_launcher_background.xml` and `drawable/ic_launcher_foreground.xml`. `AppIcon` uses the central 72×72 area of the original 108×108 Android adaptive icon canvas. The source gradient, leaf paths, and colors are retained. It is rendered as a 1024×1024 opaque PNG for iOS; system icon masking supplies the corners.

All seven PDF image assets retain vector paths, original viewports, transforms, colors, and alpha. Android's default stroke width of zero is retained. The asset catalog uses original rendering intent. A view can request `.renderingMode(.template)` when it needs the Android tint behavior.

## Source Sans Pro fonts

The two original TrueType files are unmodified:

| File | PostScript name for SwiftUI |
| --- | --- |
| `sourcesanspro_regular.ttf` | `SourceSansPro-Regular` |
| `sourcesanspro_light.ttf` | `SourceSansPro-Light` |

The copyright notice embedded in both files is:

> Copyright 2010, 2012, 2014 Adobe Systems Incorporated (http://www.adobe.com/), with Reserved Font Name ‘Source’.

Both files are licensed under the SIL Open Font License, Version 1.1. The complete license is included in `Licenses/SourceSansPro-OFL-1.1.txt`, with the copyright notice from the original font metadata. The license text was obtained from the [official SIL Open Font License site](https://openfontlicense.org/documents/OFL.txt).

Add the two font filenames to the app's `UIAppFonts` array when the build copies them to the resource bundle root.

## Sounds

All 15 original Ogg Vorbis files were decoded to signed 16-bit little-endian PCM in CAF containers. Channels are retained. Sample rates above 44,100 Hz are converted to 44,100 Hz. No gain or normalization is applied.

The notification files are named `bell.caf`, `bell_2.caf`, `bell_1.caf`, `bell1.caf`, `bell2.caf`, `bell3.caf`, `bell4.caf`, `gong.caf`, `gong1.caf`, `gong2.caf`, `bowl.caf`, `bowl_low.caf`, `bowl1.caf`, `bowl2.caf`, and `birds.caf`. Each runs for no more than 29 seconds.

`bowl_low.ogg` and `bowl1.ogg` are identical upstream files. Each runs for about 29.676 seconds. The notification copies end at 29 seconds. `bowl_low_full.caf` and `bowl1_full.caf` preserve the full decoded recordings for in-app playback. For every other sound, the notification file also contains the complete recording.

The upstream README credits the low singing bowl sound to [“Singing bowl 2.wav” by juskiddink, Freesound recording 122647](https://freesound.org/people/juskiddink/sounds/122647/), under [Creative Commons Attribution-ShareAlike 3.0](https://creativecommons.org/licenses/by-sa/3.0/). This applies to the identical `bowl_low` and `bowl1` files. The PCM conversion and 29-second notification excerpt are adaptations supplied under the same license. Its complete text is included in `Licenses/CC-BY-SA-3.0.txt` from [Creative Commons](https://creativecommons.org/licenses/by-sa/3.0/legalcode.txt). These copied upstream versions retain that inherited license notice; a later license shown on Freesound does not replace it here.

The upstream README does not give separate creator credits for the other sound recordings. This port makes no additional authorship claim for them.

## Other upstream credits

The upstream README credits some code to the free and open source TeaTimer by Ralph Gootee. This credit is retained for the port's About screen and source documentation.
