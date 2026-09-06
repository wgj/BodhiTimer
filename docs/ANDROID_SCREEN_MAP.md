# Android screen and interaction map

Reference: [yuttadhammo/BodhiTimer](https://github.com/yuttadhammo/BodhiTimer), commit `bf90509d68746f8e0baebddc6189534ac69f81ef`, inspected on 2026-09-05. Android manifest version: 6.3.0 (98). Target for this port: iPhone, iOS 26 and later.

This document records current source behavior. It distinguishes intended behavior from source defects. It does not claim that an Android emulator was run. The four checked-in phone screenshots were opened and visually inspected. Source files take precedence when those screenshots or the README disagree.

## Screen inventory

| Surface | Presentation | Entry point |
| --- | --- | --- |
| Timer | Full window; no title bar | Launch |
| Time picker | Centered, cancelable modal over a dimmed Timer | Clock tap by default |
| Advanced editor | Full-screen activity; no visible title bar | Adv long press; Adv tap when list is empty |
| Advanced sound chooser | List dialog, app icon, Cancel | Sound button in Advanced |
| Preferences | Full-screen scrolling list with back arrow and title | Top-right brush icon |
| Timer Sound / Start Sound chooser | Single-choice list dialog with Cancel | Respective Preferences row |
| Color theme chooser | Single-choice list dialog with Cancel | Color theme row |
| About | Alert dialog with app icon, title, scrolling HTML, Close | About row |
| Voice recognition | Android system recognition surface | Clock long press by default |
| System tone, file, photo selection | Android system surfaces | Relevant sound/custom image choice |
| Notification settings / DND access | Android Settings surfaces | Relevant Preferences row |

There is no separate animation chooser screen. Tapping Animation Type cycles its value.

## Timer

Source: `res/layout/main.xml`, `TimerActivity.kt`, `Models/AlarmTaskManager.kt`, `Animation/*`.

- Background fills the entire content area with the theme `colorSurface`.
- No app name, navigation bar, toolbar, bottom tab bar, cards, or visible captions.
- Full-area central image canvas. Text is layered above it.
- Clock button: top left. Preferences button: top right. Play/pause: bottom left. Clear: bottom right.
- Each button uses its upstream brush vector at **42 × 42 dp** with **20 dp padding** on every side. Button layout is therefore 82 × 82 dp. The actual ink inside each vector is smaller than the viewport.
- Button background is transparent. Icons use `colorSurfaceInverse` tint.
- Main time is Source Sans Pro Regular, **64 sp**, old-style digits (`onum`), centered. Its XML box is 70 sp high. There is no fixed-width monospaced font.
- Preview is Source Sans Pro Regular with `onum`, Material 3 `DisplaySmall` (the standard 36 sp text size), centered below the main time.
- The main/preview stack forms a vertically packed chain centered in the content window. XML has -10 sp bottom padding on the main label and -8 dp top padding on preview. A port should use visual spacing rather than invalid negative padding values.
- Preview lists the next **two** durations, each on its own line. If more timers remain, a third line is exactly `...`.
- Display format: under one minute, `30`; minutes, `9:00`; hours, `1:02:03`. There is no leading zero before minutes or hours. Seconds are floored to whole seconds.
- Hide Time Left hides the main label only. Source does not hide the preview label.

| State | Clock | Bottom left | Clear | Preferences | Icon opacity |
| --- | --- | --- | --- | --- | --- |
| Stopped | Visible | Play | Hidden | Visible | 100% |
| Running | Hidden | Pause | Visible | Visible | Pause, Clear, Preferences: 127/255 |
| Paused | Hidden | Play | Visible | Visible | 100% |

Actions:

1. Clock tap opens the picker. Clock long press opens speech input. Switch Time Input Mode swaps these actions.
2. Stopped Play starts the last saved timer list. Running Pause pauses it. Paused Play resumes it.
3. Clear cancels the active timers and restores the full last-used sequence in stopped state. Clear does not erase presets or the Advanced list.
4. Timer finish returns to the restored stopped sequence. Auto-Restart Timer instead restarts the complete saved sequence.
5. Preferences remains available during a run. The timer continues while Preferences is open.
6. Tapping the image has no timer action. Its click listener only restores Android low-profile system bar state.

### Enso animation

- Default animation index is **1** (Circle animation).
- Uses upstream `res/drawable/enso.xml`, a 1300 × 1300 viewport, nominal 400 dp square.
- The entire vector is scaled into a centered square with side `min(contentWidth, contentHeight)`.
- Source ink is white. In light mode the bitmap is grayscale-inverted to black. Forced Dark and Black modes use white ink.
- Remaining-time wedge is painted over the Enso with the surface color. It starts at **117 degrees**, advances clockwise, and uncovers the Enso as elapsed time grows.
- The masking radius is `min(width, height) / 2 * 0.93` (capped by the source 1000 dp maximum radius).
- At a stopped/finished state, the entire Enso is visible. Source also forces full visibility when `timeLeft == duration`, so the full image can appear briefly at the first instant of a run.
- Despite many leftover variables, current `drawEnso` does not draw old second/millisecond circular rings. Do not add them.
- Text shadow is removed for this animation.

### Fade-in image

- Animation index **0** uses the Bodhi leaf PNG, or the selected custom image.
- Image is fit inside the content canvas, preserving aspect ratio. It becomes more opaque as time passes: alpha = `1 - timeLeft / duration`.
- Stopped state displays the complete image.
- The stock leaf gets an additional upward offset of **90 physical Android pixels**. This is not 90 dp. Custom images do not get this offset. Match the inspected screenshot by visual proportions on iPhone.
- Both labels are always white in this mode, with black shadow `#B1000000`, radius 7 px, dx 1 px, dy 0.8 px. The main XML and runtime preview values differ slightly; the runtime applies the same 7/1/0.8 shadow to both.

## Time picker

Source: `SlidingPickerDialog.kt`, `res/layout/sliding_picker_dialog.xml`, `res/layout/gallery_item.xml`, `res/color/gallery_item_color.xml`.

- Centered dialog, **320 dp** wide with **8 dp** content padding; wrap-content height. Dimmed Timer remains visible beneath it.
- No dialog title, toolbar, visible close icon, selection box, or wheel dividers.
- Three horizontal number strips, stacked: **Hrs**, **Min**, **Sec**.
- Every strip has values **0 through 60 inclusive**. Yes, even the minutes and seconds strips contain 60.
- Labels: 17 sp with 10 dp padding. Tap a label to reset that component to zero.
- Digits: 50 sp, 10 dp padding each, 6 dp spacing, old-style numeral feature. Selected digit uses `colorPrimary`; others use `colorSurfaceInverse`.
- Horizontal fling or scroll changes the centered value. Source Gallery centers 0 near the middle too, so at its left boundary the strip has blank space before 0.
- Initial selection is the last simple duration, not the currently elapsed time. Factory fallback is **00:02:00**.
- First bottom row: **One | Two | Three | Four | Adv**. Five equal widths, 40 dp tall, transparent background.
- Second bottom row: **Cancel | OK**. Two equal widths, 40 dp tall, transparent background.
- Horizontal separators are 1 dp `#DDDDDD`. Between buttons are centered vertical separators, 1 × 20 dp.
- Cancel closes the dialog. OK starts the selected duration immediately and closes it.
- A configured preset button shows the exact `HH:MM:SS` string. Preset tap starts it immediately and closes the picker; it does not merely load the strips.
- Long press on One/Two/Three/Four stores the current strip values in that slot and changes its button text.
- Tap on an empty preset shows `Press and hold on button to set preset`.
- Long press with zero time shows `Select time before setting preset` for an empty slot. Upstream tries to clear the visible slot but fails to remove the persisted value; do not reproduce that persistence defect.
- Adv tap starts the saved sequence immediately when it is nonempty. If it is empty, Adv tap opens Advanced.
- Adv long press always opens Advanced for editing. Saving returns to the still-open picker. A later Adv tap starts it.

`timepicker_dialog.xml` is legacy, unused by current `SlidingPickerDialog`. It contains an Android TimePicker and three visible presets. Do not use it as the current screen reference.

## Advanced editor

Source: `AdvNumberPicker.kt`, `res/layout/adv_number_picker.xml`, `res/layout/adv_list_item.xml`.

- Full-screen content; current screenshot shows no title or back toolbar.
- Upper area is a list with 15 dp padding. If empty, center the exact text **Empty** in that area.
- List row is nominally 40 dp tall. Three columns: duration, selected sound, and **x** delete button.
- First two columns have equal weight, 16 sp text, 4 dp leading padding, vertically centered. Duration is a human string such as `30 minutes` or `10 minutes, 30 seconds`.
- Delete button fills row height, uses 16 sp text and the theme's rounded filled button style.
- Bottom control block is anchored to the bottom and padded 15 dp. The list ends above it. When the numeric keyboard opens, Android resizes the editor so controls remain above the keyboard.
- A 1 dp gray line separates the list from controls.
- First 40 dp row: three equally weighted numeric text fields **hh**, **mm**, **ss**, then **Add**, then **C**. Add has 8 dp trailing margin. Fields are underlined.
- Input focus moves from hours to minutes after two typed characters, then minutes to seconds after two characters.
- Add appends the entered duration and selected sound, then clears all three fields. The selected sound remains set for the next Add.
- Source accepts all numeric values and even zero. A port should reject invalid or zero durations rather than copy a broken timer path.
- C clears the three input fields only. It does not clear the list or selected sound.
- Second 40 dp row: **Sound** label at 16 sp and an expanding sound button. Default text is **System Default**.
- Third 40 dp row: equally weighted **Cancel** and **Save**, with 8 dp spacing.
- Cancel discards this editing session. Save replaces the stored sequence and returns to the picker. Saving alone does not start a timer.
- Existing rows have delete only. There is no reorder handle, drag reorder, inline edit, interval name, repeat count, or per-row preparation type.

### Advanced sound chooser

- Dialog with app icon, no explicit text title, scrolling list, Cancel.
- First item: **System Default** (means the app's Timer Sound preference).
- Then every sound in the sound catalog below, including No Sound, System Tone, Sound File.
- Selecting a normal item sets the pending sound and closes the chooser.
- System Tone opens an Android ringtone chooser named **Select Tone**.
- Sound File opens an audio document chooser named **Select Sound File**.
- Imported/system sounds appear as **Custom** in saved list rows when no catalog label matches their URI.

## Preferences

Source: `SettingsActivity.kt`, `SettingsFragment.kt`, `res/layout/settings_activity.xml`, `res/xml/preferences.xml`.

- Back arrow and title **Preferences**.
- One continuous scrolling list. No tabs or nested category screens.
- No icons reserved to the left of preference rows (`iconSpaceReserved=false`).
- Sections are plain category labels. Switch-like settings are Android checkbox preferences; faithful rendering should use square checkmarks rather than add large iOS switch controls.
- Source uses a toolbar with `minHeight=100dp`; toolbar and content use weights 1 and 2 with wrap-content heights. No checked-in screenshot shows this actual Preferences screen, so the precise rendered vertical allocation is not established by the screenshot set.
- Changes persist as they are made. There is no Save or Apply button.

Rows in exact source order:

| Section | Title | Description / value | Control and default |
| --- | --- | --- | --- |
| Sound | Timer Sound | Selected sound replaces the initial descriptive summary | Single choice; first Preferences visit selects Bell 1 (3 times) |
| Sound | Test Sound | Play the current timer sound. | Action |
| Sound | Start Sound | Selected sound replaces the initial descriptive summary | Single choice; No Sound |
| Sound | Test Start Sound | Play the current start sound. | Action |
| Sound | Sound Volume | as percent of media volume setting | Inline slider, 0–100, displayed integer, 90 |
| Sound | Preparation time | Add a delay before the timer starts. | Inline slider, 0–120 seconds, displayed integer, 0 |
| Sound | Do not Disturb | Enter "Do Not Disturb" Mode when meditating | Checkbox, false |
| Notification | Always show a notification | Even if a tone is played | Checkbox, false |
| Notification | Use old Notification Method | If you experience crashes or unreliable alarms, try to check this. | Checkbox, false |
| Notification | Customize notifications | Notifications can be customized in Android System Settings | Action to system settings |
| Visual | Color theme | Selected theme | Single choice; Day & Night |
| Visual | Animation Type | Circle animation / Fade-in image | Tap to toggle; Circle animation |
| Visual | Use Custom Image | No summary | Checkbox; false; disabled in Circle mode |
| Visual | Full Screen | Hide the status bar when app is running. | Checkbox; XML true; runtime fallback false |
| Visual | Hide Time Left | Don't show time left. | Checkbox, false |
| Misc | Auto-Restart Timer | Restart timer automatically when finished. | Checkbox, false |
| Misc | Switch Time Input Mode | Clicking on clock opens speech input (otherwise on long-click). | Checkbox, false |
| Misc | Speak Recognized Time | Audible playback when recognizing speech | Checkbox, false |
| Misc | Stay Awake | Don't allow the phone to go to sleep. | Checkbox, false |
| Misc | About | About Bodhi Timer | Action |

Behavior:

- Sound tests become **Stop Sound**, summary **Click to stop the current playing sound.**, while audio plays. A second tap stops it. Selecting a different sound stops an active test.
- Timer Sound selection and Start Sound selection use the same catalog. Normal selection does not automatically audition the tone; Test Sound is a separate action.
- Source Start Sound is attached to the end of the preparation interval. With preparation set to 0, `createSimpleTimerList` inserts no preparation segment, so the start sound does not fire. This is a source defect relative to the row description.
- Animation Type toggles immediately. Switching to Fade-in image enables Use Custom Image; switching to Circle animation disables it.
- Checking Use Custom Image opens an image document picker. Unchecking it restores the bundled leaf. The source initially leaves this control disabled even when a saved leaf mode is loaded; that is a source defect.
- Stay Awake prevents display sleep while the app is visible. Full Screen controls Android status bar visibility. These are separate settings.
- Do not Disturb opens Android policy access settings if permission is missing. The timer applies a priority interruption filter during the run and restores the previous filter on stop.
- Android-specific notification mode and DND controls have no direct automatic iOS equivalent. An iOS port should give accurate platform behavior and text, not silently store ineffective booleans.

### Sound catalog

Exact visible order and source asset names:

| Label | Source raw asset |
| --- | --- |
| No Sound | Empty URI |
| Bell 1 (3 times) | `bell` |
| Bell 1 (2 times) | `bell_2` |
| Bell 1 (1 times) | `bell_1` |
| Bell 2 | `bell1` |
| Bell 3 | `bell2` |
| Bell 4 | `bell3` |
| Bell 5 | `bell4` |
| Gong 1 | `gong` |
| Gong 2 | `gong1` |
| Gong 3 | `gong2` |
| Singing Bowl 1 | `bowl` |
| Singing Bowl 2 | `bowl_low` |
| Singing Bowl 3 | `bowl2` |
| Bird Song 1 | `birds` |
| System Tone | Opens platform selection |
| Sound File | Opens file selection |

`sound_uris` also contains a trailing `tts` entry with no matching visible label. It is not a selectable catalog item. The `bowl1` raw asset is referenced by the runtime default but is not the same as catalog entry Singing Bowl 2 (`bowl_low`).

### Color theme chooser

Single-choice list in this exact order: **Day & Night**, **Light**, **Dark**, **Black**.

- Day & Night follows system appearance.
- Light, Dark, and Day & Night derive from Material 3 DynamicColors themes. Their exact colors can vary with Android configuration; the app does not hardcode a universal palette for them.
- Black derives from Material 3 Dark and explicitly sets surface to **#000000**, inverse surface and normal controls to **#FFFFFF**.
- Standard separators in custom layouts are **#DDDDDD**.
- Existing screenshots show the familiar Material 3 purple accent and off-white/light-charcoal surfaces. Those screenshot colors are evidence for the sample device, not a promise that every Android device uses those exact RGB values.
- The base theme applies bundled Source Sans Pro regular/light and 300 font weight. Custom buttons use 16 sp mixed-case text (`textAllCaps=false`).

## About

Source: `SettingsFragment.showAboutScreen`, `res/layout/about.xml`, `res/values/strings.xml` (`about_text`).

- Modal titled **About Bodhi Timer**, with app icon and **Close** button.
- Scrollable WebView body. No separate navigation screen.
- HTML is justified, 16 px. Links use **rgb(255,87,34)** and no underline.
- Content covers timer purpose, setting time, presets, speech, sequences separated by `again`, pause/resume and preferences, leaf/Enso/custom image, Android widgets, GPL-3.0-or-later license, source link, TeaTimer credit, Ryōnen Gensō Enso credit, and juskiddink/CC-BY-SA 3.0 singing bowl credit.
- Keep attribution and license information in the iOS version. Update platform instructions and the preset count. Do not claim Android App Drawer or Android 4.2 lock-screen features exist on iPhone.
- Upstream help links: `http://www.gnu.org/licenses/gpl.html`, `https://github.com/yuttadhammo/BodhiTimer`, `https://github.com/ralphleon/TeaTimer`, `https://freesound.org/people/juskiddink/sounds/122647/`.

## Speech and deep link behavior

- Speech prompt: **Speak the time you would like to set…**.
- Recognizer asks for up to five alternatives; source uses the first alternative it can parse.
- Recognizes hours, minutes, seconds, with numeric digits or English number words one through sixty.
- Multiple durations are separated by the exact phrase ` again `.
- Simple success message: **Recognized: %s**, where `%s` is a human duration.
- Sequence success message: **Recognized time list**.
- Failure: **Speech not recognized**.
- Successful input starts the timer. It does not populate a review form.
- There are upstream bugs in simple TTS initialization and sequence routing. Preserve intended speech interaction, not crashes or use of an old Advanced list.
- Deep links have the form `bodhi://timer?times=60,120`. Values are positive durations in seconds. Invalid or nonpositive values are skipped. A nonempty result starts in listed order with the global timer sound.

## Default and source drift notes

These details must be explicit in parity claims:

1. **Four presets, not three.** Current `SlidingPickerDialog` uses all four. README and About still say three.
2. **Two animations, not four circle styles.** Current runtime registers only BodhiLeaf and CircleAnimation. README prose still mentions four circles.
3. **Screenshot 4 is Advanced, not Preferences.** README's heading says Settings, but the image shows interval rows and hh/mm/ss/Add/C/Sound/Cancel/Save.
4. **Old sound names in screenshots.** Screenshot 4 says Singing Bowl Low. Current English string catalog says Singing Bowl 2 for `bowl_low`.
5. **Fresh timer and picker differ.** `lastSimpleTime` defaults to 120 seconds. However, fresh `timeString` and `advTimeString` are empty, so `loadLastTimers()` produces an empty list and a main timer of 0. The 2-minute value is the default picker selection, not reliably the initial main screen.
6. **Timer Sound default changes after Preferences first opens.** Runtime fallback is raw `bowl1`; `setupTonePicker` explicitly writes Bell 1 (3 times) when the list preference has no value.
7. **Full Screen default changes after Preferences first opens.** Runtime fallback is false; preference XML defaults to true. No app call to `PreferenceManager.setDefaultValues` was found to unify initialization.
8. **Preparation semantics differ by entry path.** Simple timers add the preparation segment. Direct Advanced parsing and deep links do not add one automatically. Stored `TimerList` parsing also discards serialized session type.
9. **Do not duplicate defects.** Zero-duration intervals, ineffective zero-volume handling, failure to persist preset clearing, stale disabled image controls, and speech crashes are not useful compatibility requirements.

## Visual verification targets for the port

Use current source behavior, imported upstream art, and these inspected source screenshots as the visual baseline:

- `fastlane/metadata/android/en-US/images/phoneScreenshots/1_en-US.png`: Black stopped Timer, full Enso, main 30, next 9:00; only top-left clock, top-right preferences, bottom-left play.
- `.../2_en-US.png`: Light centered picker over dimmed Timer. Hrs 0, Min 13, Sec 5; four empty presets and Adv; Cancel/OK.
- `.../3_en-US.png`: Dark stopped Timer, stock leaf, white main/preview text, same three icons.
- `.../4_en-US.png`: Light Advanced, three interval rows, large unused central space, all editing controls anchored at bottom.

The Android system navigation strip visible in screenshots is platform chrome. It is not part of the app artwork and must not be drawn on iPhone. Respect iPhone safe areas for interactive controls while retaining the four-corner composition.
