// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import XCTest

final class BodhiTimerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPresetHoldPauseClearAndReplay() {
        let app = launchFresh()
        attach(app, name: "Timer - stopped")
        tap(app, "timer.set")
        assertExists(app, "picker.ok")
        assertValue(app, "picker.Hrs", equals: "0")
        assertValue(app, "picker.Min", equals: "2")
        assertValue(app, "picker.Sec", equals: "0")
        attach(app, name: "Time picker - default duration")

        let preset = element(app, "picker.preset.0")
        preset.press(forDuration: 1.1)
        assertLabelContains(preset, "00:02:00")
        XCTAssertTrue(element(app, "picker.ok").exists, "Holding a preset must save without starting.")
        attach(app, name: "Time picker - saved preset")

        preset.tap()
        assertExists(app, "timer.clear")
        assertLabel(element(app, "timer.playPause"), equals: "Pause")
        XCTAssertFalse(element(app, "timer.set").exists)
        tap(app, "timer.playPause")
        assertLabel(element(app, "timer.playPause"), equals: "Play")

        let remaining = element(app, "timer.remaining")
        let frozen = remaining.value as? String
        XCTAssertNotNil(frozen)
        let changedWhilePaused = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value != %@", frozen ?? ""), object: remaining)
        changedWhilePaused.isInverted = true
        wait(for: [changedWhilePaused], timeout: 1.5)
        attach(app, name: "Timer - paused")

        tap(app, "timer.clear")
        assertExists(app, "timer.set")
        assertValue(app, "timer.remaining", equals: "2:00")
        XCTAssertFalse(element(app, "timer.clear").exists)
        tap(app, "timer.playPause")
        assertLabel(element(app, "timer.playPause"), equals: "Pause")
        assertExists(app, "timer.clear")
        attach(app, name: "Timer - replaying preset")
    }

    @MainActor
    func testAdvancedEditorSaveEditAndStartSequence() {
        let app = launchFresh()
        tap(app, "timer.set")
        tap(app, "picker.advanced")
        assertExists(app, "advanced.add")
        XCTAssertTrue(app.staticTexts["Empty"].exists)
        attach(app, name: "Advanced - empty")

        enter(app, "advanced.mm", text: "1")
        enter(app, "advanced.ss", text: "3")
        tap(app, "advanced.add")
        XCTAssertTrue(app.staticTexts["1 minute, 3 seconds"].waitForExistence(timeout: 3))
        enter(app, "advanced.ss", text: "2")
        tap(app, "advanced.add")
        XCTAssertTrue(app.staticTexts["2 seconds"].waitForExistence(timeout: 3))
        attach(app, name: "Advanced - two intervals")

        tap(app, "advanced.save")
        assertExists(app, "picker.advanced")
        element(app, "picker.advanced").press(forDuration: 1.1)
        assertExists(app, "advanced.save")
        XCTAssertTrue(app.staticTexts["1 minute, 3 seconds"].exists)
        XCTAssertTrue(app.staticTexts["2 seconds"].exists)
        XCTAssertFalse(element(app, "timer.clear").exists, "Holding Adv must edit without starting.")
        tap(app, "advanced.cancel")

        tap(app, "picker.advanced")
        assertExists(app, "timer.clear")
        assertLabel(element(app, "timer.playPause"), equals: "Pause")
        assertLabel(element(app, "timer.preview"), equals: "2")
        attach(app, name: "Timer - advanced sequence")
        tap(app, "timer.clear")
        assertExists(app, "timer.set")
        assertValue(app, "timer.remaining", equals: "1:03")
        assertLabel(element(app, "timer.preview"), equals: "2")
    }

    @MainActor
    func testPreferencesThemeAnimationAndAbout() {
        let app = launchFresh()
        tap(app, "timer.preferences")
        assertExists(app, "prefs.close")
        assertValue(app, "prefs.volume", equals: "90")
        let volume = app.sliders["prefs.volume"]
        volume.adjust(toNormalizedSliderPosition: 0.5)
        let changedVolume = volume.value as? String ?? ""
        XCTAssertTrue((40...60).contains(Int(changedVolume) ?? -1), "Dragging the slider must change its value to near the midpoint.")
        tap(app, "prefs.close")
        tap(app, "timer.preferences")
        assertValue(app, "prefs.volume", equals: changedVolume)
        attach(app, name: "Preferences - sound")

        reveal(app, "prefs.theme")
        tap(app, "prefs.theme")
        let black = app.buttons["Black"]
        XCTAssertTrue(black.waitForExistence(timeout: 3))
        attach(app, name: "Color theme dialog")
        black.tap()
        assertExists(app, "prefs.theme")
        tap(app, "prefs.theme")
        XCTAssertTrue(black.waitForExistence(timeout: 3))
        XCTAssertTrue(black.isSelected, "The selected Black theme must persist when its dialog reopens.")
        tap(app, "prefs.dialog.close")

        reveal(app, "prefs.animation")
        reveal(app, "prefs.customImage")
        let customImage = element(app, "prefs.customImage")
        XCTAssertTrue(customImage.exists)
        XCTAssertFalse(customImage.isEnabled, "Circle animation must disable custom images.")
        tap(app, "prefs.animation")
        assertLabelContains(element(app, "prefs.animation"), "Fade-in image")
        XCTAssertTrue(customImage.isEnabled, "Fade-in animation must enable custom image selection.")
        attach(app, name: "Preferences - Black theme and fade-in image")

        reveal(app, "prefs.about")
        tap(app, "prefs.about")
        assertExists(app, "about.close")
        XCTAssertTrue(app.staticTexts["About Bodhi Timer"].exists)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 5))
        attach(app, name: "About Bodhi Timer")
        tap(app, "about.close")
        XCTAssertFalse(element(app, "about.close").exists)
        tap(app, "prefs.close")
        assertExists(app, "timer.set")
        attach(app, name: "Timer - Black theme and leaf")
    }

    @MainActor
    func testSpeechTextSequenceFinishesAndSurvivesRelaunch() {
        let app = launchFresh()
        element(app, "timer.set").press(forDuration: 1.1)
        assertExists(app, "speech.command")
        XCTAssertFalse(element(app, "picker.ok").exists, "Holding the clock must open speech input only.")
        enter(app, "speech.command", text: "two seconds again three seconds")
        attach(app, name: "Speech - typed consecutive times")
        tap(app, "speech.useTime")
        assertLabel(element(app, "timer.playPause"), equals: "Pause", timeout: 3)
        assertExists(app, "timer.clear")

        // Wait for both short intervals to finish. Avoid assertions on an intermediate second.
        assertExists(app, "timer.set", timeout: 12)
        assertValue(app, "timer.remaining", equals: "2")
        assertLabel(element(app, "timer.preview"), equals: "3")
        assertLabel(element(app, "timer.playPause"), equals: "Play")
        attach(app, name: "Timer - completed sequence restored")

        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        assertExists(app, "timer.set", timeout: 10)
        assertValue(app, "timer.remaining", equals: "2")
        assertLabel(element(app, "timer.preview"), equals: "3")
        attach(app, name: "Timer - sequence preserved after relaunch")
    }

    @MainActor
    private func launchFresh() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-state"]
        app.launch()
        assertExists(app, "timer.set", timeout: 10)
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        // Several custom drawing and number-strip controls are accessibility elements
        // rather than native UIKit buttons. The stable identifier is their contract.
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func assertExists(_ app: XCUIApplication, _ id: String, timeout: TimeInterval = 5,
                              file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(app, id).waitForExistence(timeout: timeout), "Expected \(id)", file: file, line: line)
    }

    @MainActor
    private func tap(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        assertExists(app, id, file: file, line: line)
        let target = element(app, id)
        XCTAssertTrue(target.isHittable, "Expected \(id) to be tappable", file: file, line: line)
        target.tap()
    }

    @MainActor
    private func enter(_ app: XCUIApplication, _ id: String, text: String,
                       file: StaticString = #filePath, line: UInt = #line) {
        tap(app, id, file: file, line: line)
        element(app, id).typeText(text)
    }

    @MainActor
    private func assertValue(_ app: XCUIApplication, _ id: String, equals value: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element(app, id))
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed,
                       "Expected \(id) value \(value)", file: file, line: line)
    }

    @MainActor
    private func assertLabel(_ target: XCUIElement, equals value: String, timeout: TimeInterval = 5,
                             file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label == %@", value), object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: timeout), .completed,
                       "Expected label \(value)", file: file, line: line)
    }

    @MainActor
    private func assertLabelContains(_ target: XCUIElement, _ value: String,
                                     file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label CONTAINS %@", value), object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed,
                       "Expected label to contain \(value)", file: file, line: line)
    }

    @MainActor
    private func reveal(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<9 {
            let target = element(app, id)
            if target.exists && target.isHittable { return }
            app.swipeUp()
        }
        XCTFail("Could not reveal \(id)", file: file, line: line)
    }

    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
