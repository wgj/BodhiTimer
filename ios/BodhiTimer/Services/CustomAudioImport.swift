// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import AVFAudio
import Foundation

enum CustomAudioImport {
    /// Convert a selected recording to Library/Sounds/fileName. The caller must
    /// retain security-scoped access to sourceURL until this method returns.
    /// Returns true if the recording was shortened to 29 seconds so it can also
    /// play as an iOS notification sound. Existing files change only on success.
    nonisolated static func convert(_ sourceURL: URL, fileName: String) throws -> Bool {
        guard fileName == URL(fileURLWithPath: fileName).lastPathComponent,
              fileName.lowercased().hasSuffix(".caf") else {
            throw ImportError.invalidDestination
        }
        let source = try AVAudioFile(forReading: sourceURL)
        let format = source.processingFormat
        let frameLimit = AVAudioFramePosition(format.sampleRate * 29)
        let framesToCopy = min(source.length, frameLimit)
        guard framesToCopy > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8_192) else {
            throw ImportError.unreadableAudio
        }
        let library = try FileManager.default.url(for: .libraryDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let sounds = library.appendingPathComponent("Sounds", isDirectory: true)
        try FileManager.default.createDirectory(at: sounds, withIntermediateDirectories: true)
        let destination = sounds.appendingPathComponent(fileName)
        let temporary = sounds.appendingPathComponent("\(UUID().uuidString).caf")
        defer { try? FileManager.default.removeItem(at: temporary) }
        var output: AVAudioFile? = try AVAudioFile(forWriting: temporary, settings: format.settings, commonFormat: format.commonFormat, interleaved: format.isInterleaved)
        var remaining = framesToCopy
        while remaining > 0 {
            let count = AVAudioFrameCount(min(remaining, AVAudioFramePosition(buffer.frameCapacity)))
            try source.read(into: buffer, frameCount: count)
            guard buffer.frameLength > 0 else { throw ImportError.unreadableAudio }
            try output?.write(from: buffer)
            remaining -= AVAudioFramePosition(buffer.frameLength)
        }
        output = nil
        if FileManager.default.fileExists(atPath: destination.path) {
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: temporary)
        } else {
            try FileManager.default.moveItem(at: temporary, to: destination)
        }
        return source.length > frameLimit
    }

    private enum ImportError: LocalizedError {
        case unreadableAudio, invalidDestination
        var errorDescription: String? {
            switch self {
            case .unreadableAudio: "This audio file could not be opened. Choose a different sound."
            case .invalidDestination: "The sound could not be saved. Choose the file again."
            }
        }
    }
}
