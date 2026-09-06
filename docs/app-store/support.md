# Bodhi Timer for iPhone: support

This page supports the independent iPhone fork maintained at [wgj/BodhiTimer](https://github.com/wgj/BodhiTimer). It is separate from the original Android project.

## Set a timer

Tap the clock at the top left. Scroll the **Hrs**, **Min**, and **Sec** strips to choose a duration, then tap **OK**. Tap a unit label to reset it to zero.

Use the bottom-left control to pause or resume. Tap **Clear** at the bottom right to stop the session and restore its full duration. Play starts that session again.

To save a preset, choose a duration and press and hold one of the four preset buttons. Tap a saved preset to start it.

To create consecutive timers, open the clock and press and hold **Adv**. Enter a duration, select its sound, and tap **Add**. Add more intervals, then tap **Save**. Tap **Adv** in the clock screen to start the saved list.

## If a timer is silent

- Open Preferences from the top-right control. Check **Timer Sound**, **Sound Volume**, and **Test Sound**.
- For a locked phone or an app in the background, allow notifications and sounds in iPhone Settings. Check silent mode, volume, and Focus settings.
- The app's foreground sound volume and iOS background notification volume are controlled separately.
- A **Start Sound** plays after preparation time. With no preparation time, there is no start sound.
- Imported alert audio uses only the first 29 seconds.

The app schedules up to 60 upcoming notification boundaries. If a long or repeated session remains closed beyond that queue, later alerts may not be delivered. Reopen the app to refresh the queue. The saved timer still catches up when the app reopens.

## Speech and typed input

Press and hold the clock, then tap **Start Listening**, or type a duration. For example, enter `thirty minutes again one hour` to create two consecutive timers. Tap **Use Time** to start.

Speech commands are in English. Speech input requires microphone and speech permission. Apple Speech may need an internet connection when on-device recognition is unavailable. Typed input works without those permissions.

The **Switch Time Input Mode** preference swaps the clock's tap and hold actions.

## Images and sounds

In Preferences, choose **Fade-in image** under **Animation Type** to enable **Use Custom Image**. Select one image from Photos or Files. To use custom audio, choose **Sound File** from a sound list and select an audio file.

If an import fails, try a different image or audio file. The app stores a local copy of the selected media.

## Report a problem

[Open an issue for this iPhone fork](https://github.com/wgj/BodhiTimer/issues). A GitHub account is needed to submit an issue. Include the app version, iPhone model, iOS version, what you expected, and the steps that caused the problem. For alert issues, say whether the app was open, the phone was locked, and a Focus mode was active.

Issues are public. Do not include personal information, private recordings, or account credentials. Privacy questions can also be raised there without sharing personal details. Read the [privacy policy](../../PRIVACY.md) for information about app data and permissions.

## Source and credits

The iPhone fork is available under GPL-3.0-or-later at [wgj/BodhiTimer](https://github.com/wgj/BodhiTimer). The original Android app is by [yuttadhammo and the BodhiTimer developers](https://github.com/yuttadhammo/BodhiTimer). Preferences → About contains fork details, asset credits, and the bundled license texts.
