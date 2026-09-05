// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import XCTest
@testable import BodhiTimer

final class SpeechParserTests: XCTestCase {
    func testUpstreamConsecutiveTimerPhrase() throws {
        XCTAssertEqual(try SpeechTimeParser.parse("thirty minutes again one hour"), [1800, 3600])
    }

    func testNumbersWordsAndTimeFormats() throws {
        let examples: [(String, [Int])] = [
            ("1 hour 2 minutes 3 seconds", [3723]),
            ("one hour and thirty-five minutes", [5700]),
            ("Twenty-one minutes, again fifteen seconds.", [1260, 15]),
            ("2 hrs 5 mins 7 secs", [7507]),
            ("an hour", [3600]),
            ("a minute", [60]),
            ("zero hours two minutes zero seconds", [120]),
            ("one hundred and twenty seconds", [120]),
            ("one thousand seconds", [1000]),
            ("one thousand and one seconds", [1001]),
            ("1:30", [90]),
            ("01:02:03 again 00:10", [3723, 10]),
            ("60 hours 59 minutes 59 seconds", [SpeechTimeParser.maximumSeconds])
        ]
        for (text, expected) in examples {
            XCTAssertEqual(try SpeechTimeParser.parse(text), expected, text)
        }
    }

    func testRejectsIncompleteAndUnrecognizedCommands() {
        for text in ["", " ", "gibberish", "minutes", "30", "five cats minutes",
                     "one two minutes", "one minute extra", "again one minute",
                     "one minute again", "one minute again again two minutes",
                     "one minute and", "and one minute", "one hundred and seconds", "one day", "1.5 minutes",
                     "-5 seconds", "1::30", "one:30", "1:2:3:4"] {
            XCTAssertThrowsError(try SpeechTimeParser.parse(text), text)
        }
    }

    func testRejectsZeroAndOutOfRangeValuesWithoutOverflow() {
        for text in ["zero seconds", "0:00", "61 hours", "60 hours 60 minutes",
                     "0:60", "1:60:00", "999999999999999999999999 seconds",
                     "999999999999999999999999:00", "219599:00:00"] {
            XCTAssertThrowsError(try SpeechTimeParser.parse(text), text)
        }
    }

    func testInvalidSegmentRejectsWholeSequence() {
        XCTAssertThrowsError(try SpeechTimeParser.parse("one minute again zero seconds again two minutes"))
        XCTAssertThrowsError(try SpeechTimeParser.parse("one minute again something else"))
    }

    func testSequenceLimitMatchesTimerStorageLimit() throws {
        XCTAssertEqual(try SpeechTimeParser.parse(Array(repeating: "1 second", count: 100).joined(separator: " again ")).count, 100)
        XCTAssertThrowsError(try SpeechTimeParser.parse(Array(repeating: "1 second", count: 101).joined(separator: " again ")))
    }
}
