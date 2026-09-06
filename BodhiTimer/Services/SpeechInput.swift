// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import Foundation
import Observation
@preconcurrency import AVFoundation
@preconcurrency import Speech

/// Strict duration grammar shared by voice input and its editable text fallback.
struct SpeechTimeParser {
    enum ParseError: LocalizedError, Equatable {
        case unrecognized, outOfRange, tooManyTimers

        var errorDescription: String? {
            switch self {
            case .unrecognized: "Enter a time such as thirty minutes, 1:30, or two minutes again ten seconds."
            case .outOfRange: "Each timer must be longer than zero and no longer than 60 hours, 59 minutes, 59 seconds."
            case .tooManyTimers: "Use no more than 100 consecutive timers."
            }
        }
    }

    static let maximumSeconds = 60 * 3600 + 59 * 60 + 59

    static func parse(_ text: String) throws -> [Int] {
        let normalized = text.lowercased()
            .replacingOccurrences(of: "(?<=[a-z])[-‐‑–](?=[a-z])", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "[,.!?]", with: " ", options: .regularExpression)
        let words = normalized.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { throw ParseError.unrecognized }
        var groups: [[String]] = [[]]
        for word in words {
            if word == "again" {
                guard !groups[groups.count - 1].isEmpty else { throw ParseError.unrecognized }
                groups.append([])
            } else {
                groups[groups.count - 1].append(word)
            }
        }
        guard groups.count <= 100 else { throw ParseError.tooManyTimers }
        return try groups.map(duration)
    }

    private static func duration(_ words: [String]) throws -> Int {
        guard !words.isEmpty else { throw ParseError.unrecognized }
        if words.count == 1, words[0].contains(":") {
            let parts = words[0].split(separator: ":", omittingEmptySubsequences: false)
            guard (2...3).contains(parts.count),
                  parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }) else {
                throw ParseError.unrecognized
            }
            let values = parts.compactMap { Int($0) }
            guard values.count == parts.count, values.dropFirst().allSatisfy({ $0 < 60 }),
                  values.allSatisfy({ $0 <= maximumSeconds }) else { throw ParseError.outOfRange }
            let total = values.reduce(0) { $0 * 60 + $1 }
            return try checked(total)
        }

        let units = ["hour": 3600, "hours": 3600, "hr": 3600, "hrs": 3600,
                     "minute": 60, "minutes": 60, "min": 60, "mins": 60,
                     "second": 1, "seconds": 1, "sec": 1, "secs": 1]
        var total = 0
        var numberWords: [String] = []
        var hasComponent = false
        var needsComponent = false
        for word in words {
            if let multiplier = units[word] {
                guard let value = number(numberWords), value <= maximumSeconds else {
                    throw ParseError.unrecognized
                }
                guard value <= maximumSeconds / multiplier else { throw ParseError.outOfRange }
                total += value * multiplier
                guard total <= maximumSeconds else { throw ParseError.outOfRange }
                numberWords.removeAll()
                hasComponent = true
                needsComponent = false
            } else if word == "and", numberWords.isEmpty, hasComponent, !needsComponent {
                needsComponent = true
            } else {
                numberWords.append(word)
            }
        }
        guard hasComponent, numberWords.isEmpty, !needsComponent else { throw ParseError.unrecognized }
        return try checked(total)
    }

    private static func checked(_ seconds: Int) throws -> Int {
        guard (1...maximumSeconds).contains(seconds) else { throw ParseError.outOfRange }
        return seconds
    }

    private static let small = ["zero": 0, "one": 1, "two": 2, "three": 3, "four": 4,
                                "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
                                "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
                                "fourteen": 14, "fifteen": 15, "sixteen": 16,
                                "seventeen": 17, "eighteen": 18, "nineteen": 19,
                                "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50,
                                "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90]

    private static func number(_ words: [String]) -> Int? {
        guard !words.isEmpty else { return nil }
        if words.count == 1 {
            if words[0] == "a" || words[0] == "an" { return 1 }
            if words[0].allSatisfy(\.isNumber) { return Int(words[0]) }
        }
        if let index = words.firstIndex(of: "thousand") {
            guard let leading = underThousand(Array(words[..<index])), leading > 0 else { return nil }
            var tail = Array(words.dropFirst(index + 1))
            if tail.first == "and" {
                tail.removeFirst()
                guard !tail.isEmpty else { return nil }
            }
            guard tail.isEmpty || underThousand(tail) != nil else { return nil }
            return leading * 1000 + (underThousand(tail) ?? 0)
        }
        return underThousand(words)
    }

    private static func underThousand(_ words: [String]) -> Int? {
        if let index = words.firstIndex(of: "hundred") {
            guard index == 1, let leading = small[words[0]], (1...9).contains(leading) else { return nil }
            var tail = Array(words.dropFirst(2))
            if tail.first == "and" {
                tail.removeFirst()
                guard !tail.isEmpty else { return nil }
            }
            guard tail.isEmpty || underHundred(tail) != nil else { return nil }
            return leading * 100 + (underHundred(tail) ?? 0)
        }
        return underHundred(words)
    }

    private static func underHundred(_ words: [String]) -> Int? {
        if words.count == 1 { return small[words[0]] }
        guard words.count == 2, let tens = small[words[0]], let ones = small[words[1]],
              tens >= 20, tens % 10 == 0, (1...9).contains(ones) else { return nil }
        return tens + ones
    }
}

/// Captures only after an explicit microphone action. Text input needs no permissions.
@MainActor @Observable
final class SpeechInput {
    var transcript = ""
    private(set) var isListening = false
    private(set) var isRequestingPermission = false
    private(set) var errorMessage: String?

    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var audioSink: SpeechAudioSink?
    @ObservationIgnored private var recognition: SFSpeechRecognitionTask?
    @ObservationIgnored private var recognizer: SFSpeechRecognizer?
    @ObservationIgnored private var hasTap = false
    @ObservationIgnored private var sessionID = UUID()
    @ObservationIgnored private var previousAudio: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?
    private static let speaker = AVSpeechSynthesizer()

    func start() async {
        guard !Task.isCancelled else { return }
        stop()
        Self.speaker.stopSpeaking(at: .immediate)
        errorMessage = nil
        isRequestingPermission = true
        let id = sessionID

        let speechGranted = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard sessionID == id, !Task.isCancelled else { return }
        guard speechGranted else {
            isRequestingPermission = false
            errorMessage = "Speech access is off. You can enable it in Settings or type the time below."
            return
        }
        let microphoneGranted = await AVAudioApplication.requestRecordPermission()
        guard sessionID == id, !Task.isCancelled else { return }
        isRequestingPermission = false
        guard microphoneGranted else {
            errorMessage = "Microphone access is off. You can enable it in Settings or type the time below."
            return
        }

        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")), recognizer.isAvailable else {
            errorMessage = "Speech input is unavailable. Type the time below."
            return
        }

        do {
            let audio = AVAudioSession.sharedInstance()
            previousAudio = (audio.category, audio.mode, audio.categoryOptions)
            try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audio.setActive(true, options: .notifyOthersOnDeactivation)
            let engine = AVAudioEngine()
            self.engine = engine
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                throw CaptureError.noMicrophone
            }
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
            request.contextualStrings = ["hours", "minutes", "seconds", "again"]
            self.request = request
            self.recognizer = recognizer
            let sink = SpeechAudioSink(request: request)
            audioSink = sink
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable buffer, _ in
                sink.append(buffer)
            }
            hasTap = true
            recognition = recognizer.recognitionTask(with: request) { @Sendable [weak self] result, error in
                // Copy values before crossing to the UI actor. Speech callbacks are not actor-isolated.
                let text = result?.bestTranscription.formattedString
                let final = result?.isFinal ?? false
                let failure = error?.localizedDescription
                Task { @MainActor [weak self] in
                    guard let self, self.sessionID == id else { return }
                    if let text { self.transcript = text }
                    if final || failure != nil {
                        self.stop()
                        if let failure, !final {
                            self.errorMessage = "Speech input stopped: \(failure) You can edit the time below."
                        }
                    }
                }
            }
            engine.prepare()
            try engine.start()
            transcript = ""
            isListening = true
        } catch {
            stop()
            errorMessage = "Could not start the microphone. Type the time below."
        }
    }

    /// Invalidates pending permission callbacks as well as active capture callbacks.
    func stop() {
        sessionID = UUID()
        isRequestingPermission = false
        isListening = false
        engine?.stop()
        if hasTap { engine?.inputNode.removeTap(onBus: 0) }
        hasTap = false
        audioSink?.end()
        audioSink = nil
        recognition?.cancel()
        recognition = nil
        request = nil
        recognizer = nil
        engine = nil
        if let previousAudio {
            let audio = AVAudioSession.sharedInstance()
            try? audio.setActive(false, options: .notifyOthersOnDeactivation)
            try? audio.setCategory(previousAudio.0, mode: previousAudio.1, options: previousAudio.2)
            self.previousAudio = nil
        }
    }

    static func speakConfirmation(_ seconds: [Int]) {
        speaker.stopSpeaking(at: .immediate)
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .full
        let durations = seconds.compactMap { formatter.string(from: TimeInterval($0)) }.joined(separator: ", then ")
        let utterance = AVSpeechUtterance(string: "Recognized: \(durations)")
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        speaker.speak(utterance)
    }

    private enum CaptureError: Error { case noMicrophone }
}

/// The real-time audio callback must not inherit MainActor isolation. The lock
/// also ensures that ending a request cannot race an in-flight buffer append.
private final class SpeechAudioSink: @unchecked Sendable {
    private let request: SFSpeechAudioBufferRecognitionRequest
    private let lock = NSLock()
    private var ended = false

    init(request: SFSpeechAudioBufferRecognitionRequest) { self.request = request }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        if !ended { request.append(buffer) }
    }

    func end() {
        lock.lock()
        defer { lock.unlock() }
        guard !ended else { return }
        ended = true
        request.endAudio()
    }
}
