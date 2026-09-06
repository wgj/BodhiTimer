// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import Foundation
import Observation
import UIKit
import Combine

/// Coordinates the two foreground delivery paths without replaying background catch-up.
/// A paused timer can reuse an alarm ID at a new date, so both values must match.
struct TimerAlarmDelivery {
    private var alarms: [String: TimerEngine.Alarm] = [:]
    private var lastBoundary: TimerEngine.Alarm?
    private var playedIDs: Set<String> = []

    mutating func reset() { self = TimerAlarmDelivery() }

    mutating func updateForecast(_ forecast: [TimerEngine.Alarm]) {
        alarms = Dictionary(forecast.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
        if let lastBoundary { alarms[lastBoundary.id] = lastBoundary }
        playedIDs.formIntersection(alarms.keys)
    }

    mutating func crossedBoundary(_ alarm: TimerEngine.Alarm, activeSince: Date?, now: Date) -> TimerEngine.Alarm? {
        lastBoundary = alarm
        alarms[alarm.id] = alarm
        guard let activeSince, alarm.date >= activeSince, now.timeIntervalSince(alarm.date) <= 5 else { return nil }
        return foregroundNotification(id: alarm.id, scheduledAt: alarm.date)
    }

    mutating func foregroundNotification(id: String, scheduledAt: Date) -> TimerEngine.Alarm? {
        // Foundation's Unix-date bridge can round a sub-microsecond fraction.
        guard let alarm = alarms[id], abs(alarm.date.timeIntervalSince(scheduledAt)) < 0.001,
              playedIDs.insert(id).inserted else { return nil }
        return alarm
    }
}

@MainActor @Observable
final class TimerStore {
    var preferences = AppPreferences() {
        didSet {
            guard !isRestoring else { return }
            engine.autoRestart = preferences.autoRestart
            if engine.status == .stopped, lastWasSimple,
               oldValue.timerSound != preferences.timerSound || oldValue.startSound != preferences.startSound ||
                oldValue.preparationSeconds != preferences.preparationSeconds {
                // Android rebuilds a stopped simple list when its sound or preparation changes.
                lastStages = simpleStages(seconds: lastSimpleSeconds)
                alarmDelivery.reset()
                updateRemaining(at: clock())
            }
            updateIdleTimer()
            persist()
            scheduleNotifications()
        }
    }
    var presets: [Int?] = [nil, nil, nil, nil]
    var advancedSteps: [TimerStep] = []
    var lastSimpleSeconds = 120
    var remainingSeconds = 0
    var remainingFraction = 1.0
    var message: String?
    var isPlayingSound = false

    var status: TimerStatus { engine.status }
    var currentDuration: Int { engine.status == .stopped ? (lastStages.first?.seconds ?? 0) : engine.currentDuration }
    var upcomingSteps: [TimerStep] {
        let stages = engine.status == .stopped ? lastStages.dropFirst() : engine.stages.dropFirst(engine.index + 1)
        return stages.map { TimerStep(id: $0.id, seconds: $0.seconds, sound: $0.sound) }
    }

    private var engine = TimerEngine()
    private var lastStages: [TimerEngine.Stage] = []
    private var lastWasSimple = false
    @ObservationIgnored private let audio = TimerAudio()
    @ObservationIgnored private let notifications = TimerNotifications()
    @ObservationIgnored private let storageURL: URL
    @ObservationIgnored private let notificationsEnabled: Bool
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private let applicationIsActive: @MainActor () -> Bool
    @ObservationIgnored private let alarmPlayer: ((String) -> Void)?
    @ObservationIgnored private var alarmDelivery = TimerAlarmDelivery()
    @ObservationIgnored private var activeSince: Date?
    @ObservationIgnored private var isRestoring = true
    @ObservationIgnored private var lastTickWasActive = false
    @ObservationIgnored private var lifecycleObservers: [AnyCancellable] = []
    @ObservationIgnored private var persistenceDisabled = false

    private struct SavedState: Codable {
        var version = 1
        var preferences: AppPreferences
        var presets: [Int?]
        var advancedSteps: [TimerStep]
        var lastSimpleSeconds: Int
        var engine: TimerEngine
        var lastStages: [TimerEngine.Stage]?
        var lastWasSimple: Bool?
    }

    init(storageURL: URL? = nil, notificationsEnabled: Bool = true, now: @escaping () -> Date = { Date() },
         applicationIsActive: @escaping @MainActor () -> Bool = { UIApplication.shared.applicationState == .active },
         alarmPlayer: ((String) -> Void)? = nil) {
        self.storageURL = storageURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BodhiTimer/state.json")
        self.notificationsEnabled = notificationsEnabled
        self.clock = now
        self.applicationIsActive = applicationIsActive
        self.alarmPlayer = alarmPlayer
        self.activeSince = applicationIsActive() ? now() : nil
        audio.onPlayingChanged = { [weak self] playing in self?.isPlayingSound = playing }
        notifications.onError = { [weak self] text in self?.message = text }
        notifications.onForegroundAlarm = { [weak self] id, date in self?.handleForegroundAlarm(id: id, scheduledAt: date) }
        lifecycleObservers = [
            NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
                .sink { [weak self] _ in
                    // UIKit posts its application lifecycle notifications on the main thread.
                    MainActor.assumeIsolated { self?.handleApplicationActivity(false) }
                },
            NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
                .sink { [weak self] _ in
                    MainActor.assumeIsolated { self?.handleApplicationActivity(true) }
                }
        ]
        restore()
    }

    func restore() {
        isRestoring = true
        if FileManager.default.fileExists(atPath: storageURL.path) {
            do {
                let state = try JSONDecoder().decode(SavedState.self, from: Data(contentsOf: storageURL))
                guard state.version == 1, state.engine.isValid,
                      state.presets.count == 4, state.presets.allSatisfy({ $0 == nil || Self.isValidSeconds($0!) }),
                      state.advancedSteps.count <= 100, state.advancedSteps.allSatisfy({ Self.isValidSeconds($0.seconds) }),
                      (state.lastStages?.count ?? 0) <= 100, state.lastStages?.allSatisfy({ Self.isValidSeconds($0.seconds) }) != false,
                      Self.isValidSeconds(state.lastSimpleSeconds),
                      state.preferences.volume.isFinite, state.preferences.preparationSeconds.isFinite else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                preferences = state.preferences
                presets = state.presets
                advancedSteps = state.advancedSteps
                lastSimpleSeconds = state.lastSimpleSeconds
                engine = state.engine
                lastStages = state.lastStages ?? state.engine.stages
                lastWasSimple = state.lastWasSimple ?? false
            } catch {
                // Keep a copy for recovery instead of overwriting a damaged session without evidence.
                let backup = storageURL.deletingPathExtension().appendingPathExtension("corrupt-\(Int(clock().timeIntervalSince1970)).json")
                do {
                    try FileManager.default.copyItem(at: storageURL, to: backup)
                    message = "Saved timer data could not be read. A recovery copy was kept."
                } catch {
                    persistenceDisabled = true
                    message = "Saved timer data could not be read. The original file has been kept for recovery. New timers cannot be saved."
                }
            }
        }
        // Catch up silently. The system may already have played the background notification.
        alarmDelivery.reset()
        alarmDelivery.updateForecast(engine.alarms())
        if let event = engine.advance(to: clock()) {
            _ = alarmDelivery.crossedBoundary(event, activeSince: nil, now: clock())
        }
        if engine.status == .finished { engine.clear() }
        updateRemaining(at: clock())
        lastTickWasActive = false
        isRestoring = false
        updateIdleTimer()
        persist()
        scheduleNotifications()
    }

    func start(seconds: Int) {
        guard Self.isValidSeconds(seconds) else {
            message = "Set a time from 1 second to 99 hours, 59 minutes, 59 seconds."
            return
        }
        lastSimpleSeconds = seconds
        lastWasSimple = true
        begin(simpleStages(seconds: seconds))
    }

    private func simpleStages(seconds: Int) -> [TimerEngine.Stage] {
        var stages: [TimerEngine.Stage] = []
        let preparation = Int(min(359999, max(0, preferences.preparationSeconds.isFinite ? preferences.preparationSeconds : 0)))
        if preparation > 0 {
            stages.append(.init(seconds: preparation, sound: resolvedSound(preferences.startSound), isPreparation: true))
        }
        stages.append(.init(seconds: seconds, sound: resolvedSound(preferences.timerSound)))
        return stages
    }

    func start(steps: [TimerStep]) {
        guard !steps.isEmpty, steps.count <= 100, steps.allSatisfy({ Self.isValidSeconds($0.seconds) }) else {
            message = "Add at least one timer. Each time must be from 1 second to 99 hours, 59 minutes, 59 seconds."
            return
        }
        // Android's advanced list defines its complete sequence; preparation is added only to simple timers.
        lastWasSimple = false
        begin(steps.map { .init(seconds: $0.seconds, sound: resolvedSound($0.sound)) })
    }

    private func begin(_ stages: [TimerEngine.Stage]) {
        stopSound()
        message = nil
        let now = clock()
        lastStages = stages
        alarmDelivery.reset()
        engine.start(stages: stages, autoRestart: preferences.autoRestart, at: now)
        updateRemaining(at: now)
        lastTickWasActive = applicationIsActive()
        if lastTickWasActive && activeSince == nil { activeSince = now }
        updateIdleTimer()
        persist()
        scheduleNotifications()
    }

    func togglePause() {
        let now = clock()
        if engine.status == .stopped || engine.status == .finished {
            if !lastStages.isEmpty { begin(lastStages) }
            return
        }
        if engine.status == .paused { engine.resume(at: now) }
        else if engine.isActive { engine.pause(at: now); stopSound() }
        else { return }
        alarmDelivery.reset()
        if engine.status == .finished { engine.clear() }
        updateRemaining(at: now)
        lastTickWasActive = applicationIsActive()
        if lastTickWasActive && activeSince == nil { activeSince = now }
        updateIdleTimer()
        persist()
        scheduleNotifications()
    }

    func clear() {
        engine.clear()
        alarmDelivery.reset()
        updateRemaining(at: clock())
        stopSound()
        updateIdleTimer()
        persist()
        scheduleNotifications()
    }

    func tick() {
        let now = clock()
        let active = applicationIsActive()
        if !active { activeSince = nil }
        else if activeSince == nil { activeSince = now }
        let event = engine.advance(to: now)
        if engine.status == .finished { engine.clear() }
        updateRemaining(at: now)
        if let event {
            if let alarm = alarmDelivery.crossedBoundary(event, activeSince: active ? activeSince : nil, now: now) {
                playAlarm(alarm)
            }
            updateIdleTimer()
            persist()
            scheduleNotifications()
        } else if active && !lastTickWasActive {
            // Refill the finite system queue after returning from the background.
            updateIdleTimer()
            scheduleNotifications()
        }
        lastTickWasActive = active
    }

    func savePreset(index: Int, seconds: Int) {
        guard (0..<4).contains(index), seconds == 0 || Self.isValidSeconds(seconds) else { return }
        presets[index] = seconds == 0 ? nil : seconds
        persist()
    }

    func saveAdvanced(_ steps: [TimerStep]) {
        guard steps.count <= 100, steps.allSatisfy({ Self.isValidSeconds($0.seconds) }) else { return }
        advancedSteps = steps
        persist()
    }

    func playSound(_ id: String) {
        do { try audio.play(resolvedSound(id), volume: preferences.volume) }
        catch { message = error.localizedDescription }
    }

    func stopSound() { audio.stop() }

    func handleApplicationActivity(_ active: Bool) {
        if active { activeSince = clock() }
        else { activeSince = nil; lastTickWasActive = false }
        updateIdleTimer()
    }

    func handleForegroundAlarm(id: String, scheduledAt: Date) {
        guard let alarm = alarmDelivery.foregroundNotification(id: id, scheduledAt: scheduledAt) else { return }
        playAlarm(alarm)
    }

    private func playAlarm(_ alarm: TimerEngine.Alarm) {
        if let alarmPlayer { alarmPlayer(alarm.sound) }
        else { playSound(alarm.sound) }
    }

    func handleURL(_ url: URL) {
        guard ["bodhi", "bodhitimer"].contains(url.scheme?.lowercased() ?? ""),
              url.host == "timer", let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let value = components.queryItems?.first(where: { $0.name == "times" })?.value else { return }
        let steps = value.split(separator: ",").compactMap { token -> TimerStep? in
            guard let seconds = Int(token.trimmingCharacters(in: .whitespaces)), Self.isValidSeconds(seconds) else { return nil }
            return TimerStep(seconds: seconds)
        }
        guard !steps.isEmpty else { message = "The link has no valid timer times."; return }
        start(steps: Array(steps.prefix(100)))
    }

    private func resolvedSound(_ id: String) -> String { id == "default" ? preferences.timerSound : id }

    private static func isValidSeconds(_ seconds: Int) -> Bool { (1...359999).contains(seconds) }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = preferences.stayAwake && applicationIsActive()
    }

    private func updateRemaining(at now: Date) {
        remainingSeconds = engine.status == .stopped ? (lastStages.first?.seconds ?? 0) : engine.remaining(at: now)
        remainingFraction = engine.status == .stopped || currentDuration == 0 ? 1 :
            min(1, max(0, engine.remainingTime(at: now) / Double(currentDuration)))
    }

    private func scheduleNotifications() {
        alarmDelivery.updateForecast(engine.alarms())
        guard notificationsEnabled else { return }
        notifications.schedule(engine.alarms(), alwaysNotify: preferences.alwaysNotify)
    }

    private func persist() {
        guard !isRestoring && !persistenceDisabled else { return }
        do {
            try FileManager.default.createDirectory(at: storageURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let state = SavedState(preferences: preferences, presets: presets, advancedSteps: advancedSteps,
                                   lastSimpleSeconds: lastSimpleSeconds, engine: engine, lastStages: lastStages,
                                   lastWasSimple: lastWasSimple)
            try JSONEncoder().encode(state).write(to: storageURL, options: .atomic)
        } catch { message = "The timer could not be saved: \(error.localizedDescription)" }
    }
}
