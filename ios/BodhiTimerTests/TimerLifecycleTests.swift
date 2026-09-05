// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import XCTest
import UIKit
@testable import BodhiTimer

final class TimerLifecycleTests: XCTestCase {
    private struct StoredSession: Decodable { var engine: TimerEngine }

    @MainActor
    private final class TestClock {
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        var active = false
    }

    private func firstAlarm(at url: URL) throws -> TimerEngine.Alarm {
        let state = try JSONDecoder().decode(StoredSession.self, from: Data(contentsOf: url))
        return try XCTUnwrap(state.engine.alarms().first)
    }

    func testNotificationTimestampBridgePreservesAlarmIdentity() throws {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 10, sound: "bell")], autoRestart: false,
                     at: Date(timeIntervalSinceReferenceDate: 807_692_800.1234567))
        let alarm = try XCTUnwrap(engine.alarms().first)
        var delivery = TimerAlarmDelivery()
        delivery.updateForecast(engine.alarms())
        let data = try JSONSerialization.data(withJSONObject: ["scheduledAt": alarm.date.timeIntervalSince1970])
        let decoded = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Double])
        let bridged = Date(timeIntervalSince1970: try XCTUnwrap(decoded["scheduledAt"]))
        XCTAssertNotNil(delivery.foregroundNotification(id: alarm.id, scheduledAt: bridged))
        XCTAssertNil(delivery.foregroundNotification(id: alarm.id, scheduledAt: bridged))
    }

    @MainActor
    func testForegroundNotificationBeforeFirstTickAfterActivationPlaysOnce() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { clock.active }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        let alarm = try firstAlarm(at: url)
        clock.now = clock.now.addingTimeInterval(9)
        clock.active = true
        store.handleApplicationActivity(true)
        clock.now = clock.now.addingTimeInterval(1)
        store.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        store.tick()
        XCTAssertEqual(sounds, ["bell"])
        XCTAssertEqual(store.status, .stopped)
    }

    @MainActor
    func testFirstForegroundTickBeforeNotificationPlaysOnce() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { clock.active }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "gong")])
        let alarm = try firstAlarm(at: url)
        clock.now = clock.now.addingTimeInterval(9)
        clock.active = true
        store.handleApplicationActivity(true)
        clock.now = clock.now.addingTimeInterval(1)
        store.tick()
        store.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        XCTAssertEqual(sounds, ["gong"])
    }

    @MainActor
    func testBackgroundCatchUpDoesNotReplayAnAlarmWithoutForegroundDelivery() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        clock.active = true
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { clock.active }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        clock.active = false
        store.handleApplicationActivity(false)
        clock.now = clock.now.addingTimeInterval(10.2)
        clock.active = true
        store.handleApplicationActivity(true)
        store.tick()
        store.tick()
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertEqual(store.status, .stopped)
    }

    @MainActor
    func testActualForegroundDeliveryAfterSilentCatchUpStillPlaysOnce() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { clock.active }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        let alarm = try firstAlarm(at: url)
        clock.now = clock.now.addingTimeInterval(10.2)
        clock.active = true
        store.handleApplicationActivity(true)
        store.tick()
        XCTAssertTrue(sounds.isEmpty)
        store.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        store.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        XCTAssertEqual(sounds, ["bell"])
    }

    @MainActor
    func testColdRestoreRetainsElapsedBoundaryForActualForegroundDelivery() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now }, applicationIsActive: { false })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        let alarm = try firstAlarm(at: url)
        clock.now = clock.now.addingTimeInterval(10.2)
        var sounds: [String] = []
        let restored = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                                  applicationIsActive: { true }, alarmPlayer: { sounds.append($0) })
        XCTAssertEqual(restored.status, .stopped)
        XCTAssertTrue(sounds.isEmpty)
        restored.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        restored.tick()
        restored.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        XCTAssertEqual(sounds, ["bell"])
        restored.clear()
        restored.handleForegroundAlarm(id: alarm.id, scheduledAt: alarm.date)
        XCTAssertEqual(sounds, ["bell"])
    }

    @MainActor
    func testClearAndNewStartRejectCanceledNotifications() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { true }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        let canceled = try firstAlarm(at: url)
        store.clear()
        store.handleForegroundAlarm(id: canceled.id, scheduledAt: canceled.date)
        XCTAssertTrue(sounds.isEmpty)
        store.start(steps: [.init(seconds: 20, sound: "gong")])
        let replacement = try firstAlarm(at: url)
        store.handleForegroundAlarm(id: canceled.id, scheduledAt: canceled.date)
        XCTAssertTrue(sounds.isEmpty)
        clock.now = clock.now.addingTimeInterval(20)
        store.handleForegroundAlarm(id: replacement.id, scheduledAt: replacement.date)
        store.tick()
        XCTAssertEqual(sounds, ["gong"])
    }

    @MainActor
    func testResumeRejectsOldDeadlineForTheSameAlarmID() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        var sounds: [String] = []
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { clock.now },
                               applicationIsActive: { true }, alarmPlayer: { sounds.append($0) })
        store.start(steps: [.init(seconds: 10, sound: "bell")])
        let old = try firstAlarm(at: url)
        clock.now = clock.now.addingTimeInterval(2)
        store.togglePause()
        store.handleForegroundAlarm(id: old.id, scheduledAt: old.date)
        XCTAssertTrue(sounds.isEmpty)
        clock.now = clock.now.addingTimeInterval(10)
        store.togglePause()
        let resumed = try firstAlarm(at: url)
        XCTAssertEqual(old.id, resumed.id)
        XCTAssertNotEqual(old.date, resumed.date)
        store.handleForegroundAlarm(id: old.id, scheduledAt: old.date)
        XCTAssertTrue(sounds.isEmpty)
        clock.now = resumed.date
        store.handleForegroundAlarm(id: resumed.id, scheduledAt: resumed.date)
        store.tick()
        XCTAssertEqual(sounds, ["bell"])
    }

    @MainActor
    func testSavedStayAwakeIsAppliedByTheFirstActiveTick() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let originalIdleSetting = UIApplication.shared.isIdleTimerDisabled
        defer {
            UIApplication.shared.isIdleTimerDisabled = originalIdleSetting
            try? FileManager.default.removeItem(at: directory)
        }
        let url = directory.appendingPathComponent("state.json")
        let clock = TestClock()
        let store = TimerStore(storageURL: url, notificationsEnabled: false, applicationIsActive: { clock.active })
        store.preferences.stayAwake = true
        let restored = TimerStore(storageURL: url, notificationsEnabled: false, applicationIsActive: { clock.active })
        XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)
        clock.active = true
        restored.tick()
        XCTAssertTrue(UIApplication.shared.isIdleTimerDisabled)
    }

    @MainActor
    func testStoppedSimpleSettingsRefreshSurvivesRelaunch() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let store = TimerStore(storageURL: url, notificationsEnabled: false)
        store.start(seconds: 120)
        store.clear()
        let restored = TimerStore(storageURL: url, notificationsEnabled: false)
        restored.preferences.timerSound = "gong"
        restored.preferences.preparationSeconds = 5
        restored.preferences.startSound = "bell"
        XCTAssertEqual(restored.status, .stopped)
        XCTAssertEqual(restored.remainingSeconds, 5)
        XCTAssertEqual(restored.upcomingSteps.map(\.seconds), [120])
        restored.togglePause()
        let state = try JSONDecoder().decode(StoredSession.self, from: Data(contentsOf: url))
        XCTAssertEqual(state.engine.alarms().map(\.sound), ["bell", "gong"])
        XCTAssertEqual(restored.status, .preparing)
    }

    @MainActor
    func testAdvancedAndDeepLinkSequencesDoNotRefreshFromSimpleSettings() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = TimerStore(storageURL: directory.appendingPathComponent("state.json"), notificationsEnabled: false)
        store.start(seconds: 120)
        store.start(steps: [.init(seconds: 30, sound: "bell"), .init(seconds: 60, sound: "gong")])
        store.clear()
        store.preferences.preparationSeconds = 10
        store.preferences.timerSound = "birds"
        XCTAssertEqual(store.remainingSeconds, 30)
        XCTAssertEqual(store.upcomingSteps.map(\.seconds), [60])
        store.handleURL(try XCTUnwrap(URL(string: "bodhi://timer?times=15,45")))
        store.clear()
        store.preferences.preparationSeconds = 20
        XCTAssertEqual(store.remainingSeconds, 15)
        XCTAssertEqual(store.upcomingSteps.map(\.seconds), [45])
    }

    @MainActor
    func testOlderSavedStateWithoutLastWasSimpleStillLoads() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let store = TimerStore(storageURL: url, notificationsEnabled: false)
        store.start(seconds: 120)
        store.clear()
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        object.removeValue(forKey: "lastWasSimple")
        try JSONSerialization.data(withJSONObject: object).write(to: url)
        let restored = TimerStore(storageURL: url, notificationsEnabled: false)
        XCTAssertEqual(restored.status, .stopped)
        XCTAssertEqual(restored.remainingSeconds, 120)
        XCTAssertNil(restored.message)
    }
}
