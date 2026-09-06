// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import Foundation
import UserNotifications

@MainActor
final class TimerNotifications: NSObject, UNUserNotificationCenterDelegate {
    var onError: ((String) -> Void)?
    var onForegroundAlarm: ((String, Date) -> Void)?
    private let center = UNUserNotificationCenter.current()
    private var work: Task<Void, Never>?
    private var revision = 0
    override init() {
        super.init()
        center.delegate = self
    }

    func schedule(_ alarms: [TimerEngine.Alarm], alwaysNotify: Bool) {
        revision += 1
        if alarms.isEmpty {
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
        let expectedRevision = revision
        let previous = work
        work = Task { [weak self] in
            // Serialize changes so an old asynchronous add cannot survive a newer pause or clear.
            await previous?.value
            guard let self, expectedRevision == self.revision else { return }
            self.center.removeAllPendingNotificationRequests()
            guard !alarms.isEmpty else {
                self.center.removeAllDeliveredNotifications()
                return
            }
            do {
                let settings = await self.center.notificationSettings()
                var permitted = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
                if settings.authorizationStatus == .notDetermined {
                    permitted = try await self.center.requestAuthorization(options: [.alert, .sound])
                }
                guard expectedRevision == self.revision else { return }
                guard permitted else {
                    self.onError?("Notifications are off. The timer can sound while this app is open. Enable notifications in iPhone Settings for alerts when it is closed.")
                    return
                }
                for alarm in alarms.prefix(60) {
                    guard expectedRevision == self.revision else { return }
                    let interval = alarm.date.timeIntervalSinceNow
                    guard interval > 0 else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = "Bodhi Timer"
                    content.body = alarm.isPreparation ? "Preparation finished." : (alarm.isFinal ? "Meditation finished." : "The next timer has started.")
                    content.userInfo = ["showInForeground": alwaysNotify, "scheduledAt": alarm.date.timeIntervalSince1970]
                    if alarm.sound == "system" { content.sound = .default }
                    else if let name = TimerAudio.notificationSoundName(for: alarm.sound) {
                        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: name))
                    }
                    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, interval), repeats: false)
                    try await self.center.add(UNNotificationRequest(identifier: alarm.id, content: content, trigger: trigger))
                }
            } catch {
                guard expectedRevision == self.revision else { return }
                self.onError?("The timer alert could not be scheduled: \(error.localizedDescription)")
            }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                           willPresent notification: UNNotification,
                                           withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let show = notification.request.content.userInfo["showInForeground"] as? Bool == true
        let id = notification.request.identifier
        if let timestamp = notification.request.content.userInfo["scheduledAt"] as? Double {
            let date = Date(timeIntervalSince1970: timestamp)
            Task { @MainActor [weak self] in self?.onForegroundAlarm?(id, date) }
        }
        // TimerStore owns audio and deduplicates this delivery against its deadline tick.
        completionHandler(show ? [.banner, .list] : [])
    }
}
