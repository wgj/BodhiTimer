// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import Foundation

struct TimerStep: Codable, Identifiable, Equatable {
    var id = UUID()
    var seconds: Int
    var sound: String = "default"
}

enum AppTheme: String, Codable, CaseIterable {
    case system, light, dark, black
    var title: String {
        switch self {
        case .system: "Day & Night"
        case .light: "Light"
        case .dark: "Dark"
        case .black: "Black"
        }
    }
}

struct AppPreferences: Codable, Equatable {
    var timerSound = "bell"
    var startSound = ""
    var volume = 90.0
    var preparationSeconds = 0.0
    var alwaysNotify = false
    var theme: AppTheme = .system
    var animation = 1
    var customImage = false
    var fullScreen = true
    var hideTime = false
    var autoRestart = false
    var switchTimeInput = false
    var speakTime = false
    var stayAwake = false
}

enum TimerStatus: String, Codable { case stopped, preparing, running, paused, finished }

enum BodhiSound {
    static let choices: [(id: String, title: String)] = [
        ("", "No Sound"), ("bell", "Bell 1 (3 times)"),
        ("bell_2", "Bell 1 (2 times)"), ("bell_1", "Bell 1 (1 times)"),
        ("bell1", "Bell 2"), ("bell2", "Bell 3"), ("bell3", "Bell 4"), ("bell4", "Bell 5"),
        ("gong", "Gong 1"), ("gong1", "Gong 2"), ("gong2", "Gong 3"),
        ("bowl", "Singing Bowl 1"), ("bowl_low", "Singing Bowl 2"),
        ("bowl2", "Singing Bowl 3"), ("birds", "Bird Song 1"),
        ("system", "System Tone"), ("file", "Sound File")
    ]
    static func title(_ id: String) -> String {
        id == "default" ? "System Default" : choices.first { $0.id == id }?.title ?? "Custom"
    }
}

enum TimeText {
    static func clock(_ seconds: Int) -> String {
        let value = max(0, seconds)
        if value >= 3600 { return String(format: "%d:%02d:%02d", value / 3600, value / 60 % 60, value % 60) }
        if value >= 60 { return String(format: "%d:%02d", value / 60, value % 60) }
        return String(value)
    }
    static func preset(_ seconds: Int) -> String {
        String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
}
