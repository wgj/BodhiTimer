// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import XCTest
@testable import BodhiTimer

final class TimerEngineTests: XCTestCase {
    private let origin = Date(timeIntervalSince1970: 1_800_000_000)

    func testEmptyTimerIsStoppedAndHasNoAlarms() {
        let engine = TimerEngine()
        XCTAssertEqual(engine.status, .stopped)
        XCTAssertEqual(engine.remaining(at: origin), 0)
        XCTAssertTrue(engine.alarms().isEmpty)
        XCTAssertTrue(engine.isValid)
    }

    func testDeadlineDoesNotDriftWhenTicksAreSparse() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 120, sound: "bell")], autoRestart: false, at: origin)
        engine.advance(to: origin.addingTimeInterval(37.25))
        XCTAssertEqual(engine.remaining(at: origin.addingTimeInterval(37.25)), 83)
        XCTAssertEqual(engine.deadline, origin.addingTimeInterval(120))
        engine.advance(to: origin.addingTimeInterval(119.99))
        XCTAssertEqual(engine.remaining(at: origin.addingTimeInterval(119.99)), 1)
        XCTAssertEqual(engine.status, .running)
    }

    func testExactDeadlineFinishesOnce() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 10, sound: "bell")], autoRestart: false, at: origin)
        let event = engine.advance(to: origin.addingTimeInterval(10))
        XCTAssertEqual(event?.date, origin.addingTimeInterval(10))
        XCTAssertEqual(event?.sound, "bell")
        XCTAssertEqual(event?.isFinal, true)
        XCTAssertEqual(engine.status, .finished)
        XCTAssertEqual(engine.remaining(at: origin.addingTimeInterval(10)), 0)
        XCTAssertNil(engine.advance(to: origin.addingTimeInterval(11)))
        XCTAssertTrue(engine.alarms().isEmpty)
    }

    func testPausePreservesFractionalTimeAndResumeShiftsDeadline() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 10, sound: "bell")], autoRestart: false, at: origin)
        engine.pause(at: origin.addingTimeInterval(2.25))
        XCTAssertEqual(engine.status, .paused)
        XCTAssertEqual(engine.pausedRemaining, 7.75)
        XCTAssertEqual(engine.remaining(at: origin.addingTimeInterval(500)), 8)
        XCTAssertTrue(engine.alarms().isEmpty)
        engine.resume(at: origin.addingTimeInterval(502.25))
        XCTAssertEqual(engine.deadline, origin.addingTimeInterval(510))
        XCTAssertEqual(engine.status, .running)
    }

    func testPauseAtFinishDoesNotCreateAnEmptyPausedTimer() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 2, sound: "")], autoRestart: false, at: origin)
        XCTAssertNotNil(engine.pause(at: origin.addingTimeInterval(2)))
        XCTAssertEqual(engine.status, .finished)
        engine.resume(at: origin.addingTimeInterval(10))
        XCTAssertEqual(engine.status, .finished)
    }

    func testPreparationTransitionsToFirstMeditationStage() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 5, sound: "gong", isPreparation: true),
                              .init(seconds: 60, sound: "bell")], autoRestart: false, at: origin)
        XCTAssertEqual(engine.status, .preparing)
        let event = engine.advance(to: origin.addingTimeInterval(5))
        XCTAssertEqual(event?.sound, "gong")
        XCTAssertEqual(event?.isPreparation, true)
        XCTAssertEqual(engine.status, .running)
        XCTAssertEqual(engine.currentDuration, 60)
        XCTAssertEqual(engine.deadline, origin.addingTimeInterval(65))
    }

    func testPauseAndResumeDuringPreparationRetainsPreparationStatus() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 5, sound: "", isPreparation: true),
                              .init(seconds: 60, sound: "bell")], autoRestart: false, at: origin)
        engine.pause(at: origin.addingTimeInterval(2))
        engine.resume(at: origin.addingTimeInterval(100))
        XCTAssertEqual(engine.status, .preparing)
        XCTAssertEqual(engine.deadline, origin.addingTimeInterval(103))
        XCTAssertEqual(engine.alarms().map(\.date), [origin.addingTimeInterval(103), origin.addingTimeInterval(163)])
    }

    func testSparseTickAdvancesAcrossMultipleStagesWithoutAlarmBurst() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 10, sound: "bell"), .init(seconds: 20, sound: "gong"),
                              .init(seconds: 30, sound: "bowl")], autoRestart: false, at: origin)
        let event = engine.advance(to: origin.addingTimeInterval(35))
        XCTAssertEqual(event?.sound, "gong")
        XCTAssertEqual(event?.date, origin.addingTimeInterval(30))
        XCTAssertEqual(engine.index, 2)
        XCTAssertEqual(engine.remaining(at: origin.addingTimeInterval(35)), 25)
    }

    func testRunningSessionRoundTripsAndCatchesUpAfterRelaunch() throws {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 10, sound: "bell"), .init(seconds: 20, sound: "gong")],
                     autoRestart: false, at: origin)
        let data = try JSONEncoder().encode(engine)
        var restored = try JSONDecoder().decode(TimerEngine.self, from: data)
        XCTAssertEqual(restored, engine)
        XCTAssertTrue(restored.isValid)
        restored.advance(to: origin.addingTimeInterval(15))
        XCTAssertEqual(restored.index, 1)
        XCTAssertEqual(restored.remaining(at: origin.addingTimeInterval(15)), 15)
        XCTAssertEqual(restored.sessionID, engine.sessionID)
    }

    func testPausedSessionRoundTripsWithoutConsumingBackgroundTime() throws {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 60, sound: "bell")], autoRestart: false, at: origin)
        engine.pause(at: origin.addingTimeInterval(20))
        let restored = try JSONDecoder().decode(TimerEngine.self, from: JSONEncoder().encode(engine))
        XCTAssertEqual(restored.status, .paused)
        XCTAssertEqual(restored.remaining(at: origin.addingTimeInterval(9999)), 40)
        XCTAssertTrue(restored.isValid)
    }

    func testAutoRestartIncludesPreparationAndPreservesCycleAlignment() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 5, sound: "", isPreparation: true),
                              .init(seconds: 10, sound: "bell")], autoRestart: true, at: origin)
        let event = engine.advance(to: origin.addingTimeInterval(15))
        XCTAssertEqual(event?.sound, "bell")
        XCTAssertEqual(engine.status, .preparing)
        XCTAssertEqual(engine.cycle, 1)
        XCTAssertEqual(engine.deadline, origin.addingTimeInterval(20))
    }

    func testAutoRestartSkipsYearsWithoutIteratingEveryCycle() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 1, sound: "bell"), .init(seconds: 2, sound: "gong")],
                     autoRestart: true, at: origin)
        let now = origin.addingTimeInterval(315_360_000)
        let event = engine.advance(to: now)
        XCTAssertEqual(engine.cycle, 105_120_000)
        XCTAssertEqual(engine.index, 0)
        XCTAssertEqual(engine.remaining(at: now), 1)
        XCTAssertEqual(event?.date, now)
        XCTAssertEqual(event?.sound, "gong")
    }

    func testAutoRestartForecastIsBoundedAndHasStableUniqueIDs() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 2, sound: "bell")], autoRestart: true, at: origin)
        let alarms = engine.alarms(limit: 999)
        XCTAssertEqual(alarms.count, 60)
        XCTAssertEqual(Set(alarms.map(\.id)).count, 60)
        XCTAssertEqual(alarms.last?.date, origin.addingTimeInterval(120))
        engine.advance(to: origin.addingTimeInterval(2))
        XCTAssertEqual(engine.alarms().first?.id, alarms[1].id)
    }

    func testClearRemovesDeadlinesAndForecasts() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 20, sound: "bell")], autoRestart: true, at: origin)
        engine.clear()
        XCTAssertEqual(engine.status, .stopped)
        XCTAssertNil(engine.deadline)
        XCTAssertTrue(engine.stages.isEmpty)
        XCTAssertTrue(engine.alarms().isEmpty)
        XCTAssertNil(engine.advance(to: origin.addingTimeInterval(100)))
    }

    func testInvalidDurationsCannotCreateAnEndlessTransitionLoop() {
        var engine = TimerEngine()
        engine.start(stages: [.init(seconds: 0, sound: "bell"), .init(seconds: -1, sound: "bell")],
                     autoRestart: true, at: origin)
        XCTAssertEqual(engine.status, .stopped)
        XCTAssertTrue(engine.isValid)
        XCTAssertTrue(engine.alarms().isEmpty)
    }
}

final class TimerStoreTests: XCTestCase {
    @MainActor
    func testClearAndPlayRestoreTheFullSavedSequence() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let store = TimerStore(storageURL: directory.appendingPathComponent("state.json"), notificationsEnabled: false, now: { now })
        XCTAssertEqual(store.remainingSeconds, 0)
        store.start(steps: [.init(seconds: 10, sound: ""), .init(seconds: 20, sound: "")])
        now = now.addingTimeInterval(12)
        store.tick()
        XCTAssertEqual(store.remainingSeconds, 18)
        store.clear()
        XCTAssertEqual(store.status, .stopped)
        XCTAssertEqual(store.remainingSeconds, 10)
        XCTAssertEqual(store.upcomingSteps.map(\.seconds), [20])
        XCTAssertEqual(store.remainingFraction, 1)
        store.togglePause()
        XCTAssertEqual(store.status, .running)
        XCTAssertEqual(store.remainingSeconds, 10)
    }

    @MainActor
    func testNaturalCompletionReturnsToSavedStoppedListAfterRelaunch() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { now })
        store.start(steps: [.init(seconds: 10, sound: ""), .init(seconds: 20, sound: "")])
        now = now.addingTimeInterval(60)
        let restored = TimerStore(storageURL: url, notificationsEnabled: false, now: { now })
        XCTAssertEqual(restored.status, .stopped)
        XCTAssertEqual(restored.remainingSeconds, 10)
        XCTAssertEqual(restored.upcomingSteps.map(\.seconds), [20])
        restored.togglePause()
        XCTAssertEqual(restored.status, .running)
    }

    @MainActor
    func testPresetZeroClearsAndPersists() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        let store = TimerStore(storageURL: url, notificationsEnabled: false)
        store.savePreset(index: 2, seconds: 600)
        XCTAssertEqual(store.presets[2], 600)
        store.savePreset(index: 2, seconds: 0)
        XCTAssertNil(store.presets[2])
        let restored = TimerStore(storageURL: url, notificationsEnabled: false)
        XCTAssertEqual(restored.presets.count, 4)
        XCTAssertNil(restored.presets[2])
    }

    @MainActor
    func testPreparationAppliesOnlyToSimpleTimers() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = TimerStore(storageURL: directory.appendingPathComponent("state.json"), notificationsEnabled: false)
        store.preferences.preparationSeconds = 5
        store.preferences.timerSound = ""
        store.start(seconds: 120)
        XCTAssertEqual(store.status, .preparing)
        XCTAssertEqual(store.remainingSeconds, 5)
        XCTAssertEqual(store.upcomingSteps.map(\.seconds), [120])
        store.start(steps: [.init(seconds: 60, sound: "")])
        XCTAssertEqual(store.status, .running)
        XCTAssertEqual(store.remainingSeconds, 60)
    }

    @MainActor
    func testCorruptStateIsPreservedBeforeReset() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("state.json")
        let corrupt = Data("incomplete timer state".utf8)
        try corrupt.write(to: url)
        let store = TimerStore(storageURL: url, notificationsEnabled: false)
        XCTAssertEqual(store.status, .stopped)
        XCTAssertNotNil(store.message)
        let backup = try XCTUnwrap(FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .first { $0.lastPathComponent.contains("corrupt-") })
        XCTAssertEqual(try Data(contentsOf: backup), corrupt)
        XCTAssertNotEqual(try Data(contentsOf: url), corrupt)
    }

    @MainActor
    func testBackgroundRelaunchRetainsPausedFractionalRemainingTime() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("state.json")
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let store = TimerStore(storageURL: url, notificationsEnabled: false, now: { now })
        store.start(steps: [.init(seconds: 10, sound: "")])
        now = now.addingTimeInterval(2.5)
        store.togglePause()
        now = now.addingTimeInterval(1000)
        let restored = TimerStore(storageURL: url, notificationsEnabled: false, now: { now })
        XCTAssertEqual(restored.status, .paused)
        XCTAssertEqual(restored.remainingSeconds, 8)
        XCTAssertEqual(restored.remainingFraction, 0.75, accuracy: 0.001)
    }

    @MainActor
    func testDeepLinkUsesSecondsAndRejectsInvalidEntries() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = TimerStore(storageURL: directory.appendingPathComponent("state.json"), notificationsEnabled: false)
        store.handleURL(try XCTUnwrap(URL(string: "bodhi://timer?times=60,-1,nope,120")))
        XCTAssertEqual(store.remainingSeconds, 60)
        XCTAssertEqual(store.upcomingSteps.map(\.seconds), [120])
    }

    @MainActor
    func testCustomSoundNamesCannotEscapeTheSoundsDirectory() async {
        XCTAssertEqual(TimerAudio.customSoundName(for: "custom:interval-ABC_123.caf"), "interval-ABC_123.caf")
        XCTAssertNil(TimerAudio.customSoundName(for: "custom:../private.caf"))
        XCTAssertNil(TimerAudio.customSoundName(for: "custom:folder/file.caf"))
        XCTAssertNil(TimerAudio.customSoundName(for: "custom:interval.mp3"))
        XCTAssertNil(TimerAudio.notificationSoundName(for: "custom:../../private.caf"))
        XCTAssertEqual(TimerAudio.notificationSoundName(for: "file-start"), "custom-start.caf")
    }

    @MainActor
    func testVolumeMatchesAndroidCurveWithoutInvalidEndpoints() async {
        XCTAssertEqual(TimerAudio.gain(for: 0), 0)
        XCTAssertEqual(TimerAudio.gain(for: 90), 0.5, accuracy: 0.0001)
        XCTAssertEqual(TimerAudio.gain(for: 100), 1)
        XCTAssertEqual(TimerAudio.gain(for: .infinity), 0)
    }
}
