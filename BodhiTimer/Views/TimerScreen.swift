// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI
import Combine

struct TimerScreen: View {
    @Bindable var store: TimerStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @State private var destination: Destination?
    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private enum Destination { case picker, advanced, preferences, speech }
    private var palette: BodhiPalette { .init(theme: store.preferences.theme, systemScheme: scheme) }
    private var active: Bool { store.status == .running || store.status == .preparing }
    private var idle: Bool { store.status == .stopped || store.status == .finished }

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            mainTimer
                .accessibilityHidden(destination != nil)
            if let destination {
                switch destination {
                case .picker:
                    Color.black.opacity(0.55).ignoresSafeArea()
                        .onTapGesture { self.destination = nil }
                    TimePickerView(store: store, palette: palette, onClose: { self.destination = nil },
                                   onAdvanced: { self.destination = .advanced })
                case .advanced:
                    AdvancedTimerView(store: store, palette: palette, onClose: { self.destination = .picker })
                case .preferences:
                    PreferencesView(store: store, onClose: { self.destination = nil })
                case .speech:
                    SpeechInputView(store: store, onClose: { self.destination = nil })
                }
            }
        }
        .font(.bodhi(16))
        .foregroundStyle(palette.foreground)
        .buttonStyle(.plain)
        .statusBarHidden(store.preferences.fullScreen && (destination == nil || destination == .picker))
        .persistentSystemOverlays(store.preferences.fullScreen && destination == nil ? .hidden : .automatic)
        .onReceive(clock) { _ in if scenePhase == .active { store.tick() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.tick() }
            UIApplication.shared.isIdleTimerDisabled = phase == .active && store.preferences.stayAwake
        }
        .onChange(of: store.preferences.stayAwake) { _, enabled in
            UIApplication.shared.isIdleTimerDisabled = enabled && scenePhase == .active
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = store.preferences.stayAwake }
        .alert("Bodhi Timer", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
    }

    private var mainTimer: some View {
        GeometryReader { geometry in
            ZStack {
                TimerDrawing(store: store, palette: palette)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                VStack(spacing: -3) {
                    if !store.preferences.hideTime {
                        Text(TimeText.clock(store.remainingSeconds))
                            .font(.bodhiNumerals(64)).lineLimit(1).minimumScaleFactor(0.5)
                            .accessibilityIdentifier("timer.remaining")
                            .accessibilityLabel("Time left")
                            .accessibilityValue(TimeText.clock(store.remainingSeconds))
                    }
                    if !store.upcomingSteps.isEmpty {
                        Text(previewText).font(.bodhiNumerals(36)).multilineTextAlignment(.center)
                            .accessibilityIdentifier("timer.preview")
                    }
                }
                .padding(.horizontal, 55)
                .foregroundStyle(store.preferences.animation == 0 ? .white : palette.foreground)
                .shadow(color: store.preferences.animation == 0 ? .black.opacity(0.7) : .clear, radius: 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                VStack {
                    HStack(alignment: .top) {
                        if idle {
                            BodhiHoldButton(action: {
                                destination = store.preferences.switchTimeInput ? .speech : .picker
                            }, holdAction: {
                                destination = store.preferences.switchTimeInput ? .picker : .speech
                            }, holdLabel: "Other time input") {
                                Image("set").renderingMode(.template).resizable().scaledToFit()
                                    .frame(width: 42, height: 42).padding(20)
                            }
                            .accessibilityLabel("Set").accessibilityIdentifier("timer.set")
                            .accessibilityHint("Hold to use the other time input mode")
                        }
                        Spacer()
                        icon("preferences", label: "Preferences", id: "timer.preferences") { destination = .preferences }
                            .opacity(active ? 0.5 : 1)
                    }
                    Spacer()
                    HStack {
                        icon(active ? "pause" : "play", label: active ? "Pause" : "Play", id: "timer.playPause") {
                            if idle && store.remainingSeconds == 0 {
                                destination = .picker
                            } else { store.togglePause() }
                        }.opacity(active ? 0.5 : 1)
                        Spacer()
                        if !idle {
                            icon("stop", label: "Clear", id: "timer.clear") { store.clear() }
                                .opacity(active ? 0.5 : 1)
                        }
                    }
                }
            }
        }
    }

    private var previewText: String {
        let values = store.upcomingSteps.prefix(2).map { TimeText.clock($0.seconds) }
        return (values + (store.upcomingSteps.count > 2 ? ["..."] : [])).joined(separator: "\n")
    }

    private func icon(_ name: String, label: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(name).renderingMode(.template).resizable().scaledToFit()
                .frame(width: 42, height: 42).padding(20)
                .contentShape(Rectangle())
        }.accessibilityLabel(label).accessibilityIdentifier(id)
    }
}

private struct TimerDrawing: View {
    let store: TimerStore
    let palette: BodhiPalette
    private var progress: Double {
        guard store.currentDuration > 0, store.status != .stopped, store.status != .finished else { return 1 }
        return min(1, max(0, 1 - store.remainingFraction))
    }

    var body: some View {
        if store.preferences.animation == 1 {
            Image("enso").renderingMode(.template).resizable().scaledToFit()
                .foregroundStyle(palette.foreground)
                .overlay {
                    if progress < 1 {
                        RemainingSector(progress: progress).fill(palette.background)
                            .padding(0)
                    }
                }.accessibilityHidden(true)
        } else {
            Group {
                if store.preferences.customImage, let image = customImage {
                    Image(uiImage: image).resizable().scaledToFit()
                } else { Image("leaf").resizable().scaledToFit().offset(y: -30) }
            }
            .opacity(max(0.03, progress))
            .accessibilityHidden(true)
        }
    }

    private var customImage: UIImage? {
        let url = URL.documentsDirectory.appending(path: "custom-image.png")
        return UIImage(contentsOfFile: url.path)
    }
}

private struct RemainingSector: Shape {
    let progress: Double
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.move(to: center)
        path.addArc(center: center, radius: min(rect.width, rect.height) * 0.465,
                    startAngle: .degrees(117 + 360 * progress), endAngle: .degrees(477), clockwise: false)
        path.closeSubpath()
        return path
    }
}
