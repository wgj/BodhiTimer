// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import AVFoundation
import AudioToolbox
import Foundation

@MainActor
final class TimerAudio: NSObject, AVAudioPlayerDelegate {
    var onPlayingChanged: ((Bool) -> Void)?
    private var player: AVAudioPlayer?
    private var systemCompletion: Task<Void, Never>?
    private let speech = AVSpeechSynthesizer()

    static func url(for id: String) -> URL? {
        if let customName = customSoundName(for: id) {
            return FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
                .appendingPathComponent("Sounds").appendingPathComponent(customName)
        }
        if id == "file" || id == "file-start" {
            return FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
                .appendingPathComponent(id == "file-start" ? "Sounds/custom-start.caf" : "Sounds/custom.caf")
        }
        guard BodhiSound.choices.contains(where: { $0.id == id }) else { return nil }
        return Bundle.main.url(forResource: "\(id)_full", withExtension: "caf")
            ?? Bundle.main.url(forResource: id, withExtension: "caf")
    }

    static func customSoundName(for id: String) -> String? {
        guard id.hasPrefix("custom:") else { return nil }
        let name = String(id.dropFirst("custom:".count))
        guard name.count <= 120, !name.contains(".."),
              name.range(of: "^[A-Za-z0-9_-][A-Za-z0-9._-]*\\.caf$", options: .regularExpression) != nil else { return nil }
        return name
    }

    static func notificationSoundName(for id: String) -> String? {
        if let customName = customSoundName(for: id) { return customName }
        if id == "file" { return "custom.caf" }
        if id == "file-start" { return "custom-start.caf" }
        guard !id.isEmpty, id != "system", BodhiSound.choices.contains(where: { $0.id == id }) else { return nil }
        return "\(id).caf"
    }

    static func gain(for volume: Double) -> Float {
        guard volume.isFinite else { return 0 }
        let percent = min(100, max(0, volume))
        if percent == 100 { return 1 }
        // Match the Android media-volume curve while keeping zero silent and 100 finite.
        return Float(1 - log(100 - percent) / log(100))
    }

    func play(_ id: String, volume: Double) throws {
        stop()
        guard !id.isEmpty else { return }
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try AVAudioSession.sharedInstance().setActive(true)
        if id == "system" {
            onPlayingChanged?(true)
            AudioServicesPlaySystemSound(1005)
            systemCompletion = Task { [weak self] in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                self?.onPlayingChanged?(false)
            }
            return
        }
        guard let url = Self.url(for: id), FileManager.default.fileExists(atPath: url.path) else {
            throw AudioError.missingSound
        }
        let nextPlayer = try AVAudioPlayer(contentsOf: url)
        nextPlayer.volume = Self.gain(for: volume)
        nextPlayer.delegate = self
        player = nextPlayer
        guard nextPlayer.play() else { throw AudioError.couldNotPlay }
        onPlayingChanged?(true)
    }

    func stop() {
        systemCompletion?.cancel()
        systemCompletion = nil
        player?.stop()
        player = nil
        speech.stopSpeaking(at: .immediate)
        onPlayingChanged?(false)
    }

    func speak(_ text: String, volume: Double) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.volume = Float(min(100, max(0, volume)) / 100)
        speech.speak(utterance)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let identity = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == identity else { return }
            self.player = nil
            self.onPlayingChanged?(false)
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let identity = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == identity else { return }
            self.player = nil
            self.onPlayingChanged?(false)
        }
    }

    enum AudioError: LocalizedError {
        case missingSound, couldNotPlay
        var errorDescription: String? {
            switch self {
            case .missingSound: "The sound file is missing. Select another sound in Preferences."
            case .couldNotPlay: "The sound could not play. Select another sound in Preferences."
            }
        }
    }
}
