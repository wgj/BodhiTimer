// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI

@main
struct BodhiTimerApp: App {
    @State private var store: TimerStore
    init() {
        if CommandLine.arguments.contains("--ui-testing") {
            let url = URL.applicationSupportDirectory.appending(path: "BodhiTimerUITest/state.json")
            if CommandLine.arguments.contains("--reset-state") { try? FileManager.default.removeItem(at: url) }
            let testStore = TimerStore(storageURL: url, notificationsEnabled: false)
            testStore.preferences.timerSound = ""
            _store = State(initialValue: testStore)
        } else { _store = State(initialValue: TimerStore()) }
    }
    var body: some Scene {
        WindowGroup {
            TimerScreen(store: store)
                .preferredColorScheme(preferredScheme)
                .onOpenURL { store.handleURL($0) }
        }
    }
    private var preferredScheme: ColorScheme? {
        switch store.preferences.theme {
        case .system: nil
        case .light: .light
        case .dark, .black: .dark
        }
    }
}
