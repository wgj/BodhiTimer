# Privacy and permissions

The Android build distributed by [wgj/BodhiTimer](https://github.com/wgj/BodhiTimer/tree/android-17) has no analytics or advertising SDKs and requests no Internet permission. The app saves timers, settings, and references to chosen files in local preferences. Device backups may include preferences according to your system settings.

- Exact alarms let Android wake the timer at the next interval. A media playback foreground service and a wake lock keep the bell playing with the screen off.
- Notifications can display the running countdown and completed timers. You can decline notifications and still hear a selected sound. Silent timers need notifications enabled for a visible alert.
- Vibration is available for notifications. You control channels in Android settings.
- If you enable Do Not Disturb during sessions, Android may prompt for notification policy access.
- Custom images and sounds use Android’s system pickers. The app can retain access to the files you choose. It does not request access to your entire library.
- Optional voice input and spoken confirmations use the speech services installed on your device. Those services and any cloud file providers you select have their own privacy policies.

For issues with this fork, use [GitHub Issues](https://github.com/wgj/BodhiTimer/issues). Reports are public. Leave out personal information.
