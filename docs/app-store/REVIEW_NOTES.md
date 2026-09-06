# App Review notes — version 1.0.0

Bodhi Timer is an independent iPhone fork of the open-source Android Bodhi Timer. The app includes fork notices, credits, license texts, and links to both source repositories in Preferences → About. The iPhone source repository is https://github.com/wgj/BodhiTimer.

No account, sign-in, subscription, purchase, server setup, or special hardware is required. No demo credentials are needed. The app supports iPhone with iOS 26 or later. The interface and speech commands are in English.

## Short timer test

1. Open the app. Tap the clock in the top-left corner.
2. Tap **Hrs** and **Min** to reset those values to zero. Scroll the **Sec** strip to **10**.
3. Tap **OK**. The countdown starts. Allow notifications when prompted to test background alerts.
4. Keep the app open for the first test. The selected sound plays at completion unless **No Sound** is selected or volume is zero.
5. Tap the play control in the bottom-left corner to repeat the timer. Lock the phone to test its local notification.

Background notification sound follows iPhone sound, silent-mode, and Focus settings. The app does not bypass those settings. The foreground sound volume is set in Preferences.

## Other features

- **Presets:** Open the clock, choose a duration, then press and hold one of the four preset buttons. Tap a saved preset to start it.
- **Consecutive timers:** Open the clock. Press and hold **Adv**. Enter a duration in **hh**, **mm**, and **ss**, choose its sound, and tap **Add**. Add another interval, then tap **Save**. Open the clock and tap **Adv** to start the saved list.
- **Typed input:** Press and hold the clock. Enter `ten seconds again ten seconds`, then tap **Use Time**. This does not require microphone or speech permission.
- **Optional speech:** Press and hold the clock, then tap **Start Listening**. The app requests microphone and speech permission at that point. It requests on-device recognition where supported; otherwise Apple Speech may process the audio remotely. Typed input remains available if permission is denied.
- **Custom media:** Preferences supports a selected image and selected audio files. The system photo and file selectors limit access to the chosen items. Imported audio is limited to its first 29 seconds for notification use.
- **Credits:** Open Preferences from the top-right control, scroll down, and tap **About**. The GPL and asset notices can be read without an internet connection.

## Platform behavior

The app schedules up to 60 upcoming notification boundaries. Very long or repeated sequences can outlast that queue while the app remains closed. The timer catches up and refreshes the queue when reopened.

The **Do not Disturb** preference explains the use of iPhone Focus. **Use old Notification Method** is a disabled Android compatibility row. The Android home-screen widget is not included in this iPhone app.
