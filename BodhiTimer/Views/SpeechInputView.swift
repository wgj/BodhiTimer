// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI

struct SpeechInputView: View {
    let store: TimerStore
    let onClose: () -> Void
    @State private var input = SpeechInput()
    @State private var parseError: String?
    @State private var captureTask: Task<Void, Never>?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var isEditing: Bool

    private var palette: BodhiPalette {
        BodhiPalette(theme: store.preferences.theme, systemScheme: colorScheme)
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Set Time").font(.bodhi(24))
                Spacer()
                Button("Cancel", action: close).font(.bodhi(18))
                    .accessibilityIdentifier("speech.cancel")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Speak the time you would like to set…")
                        .font(.bodhi(22))

                    Button {
                        isEditing = false
                        parseError = nil
                        if input.isListening || input.isRequestingPermission {
                            stopCapture()
                        } else {
                            captureTask = Task { await input.start() }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: input.isListening ? "stop.fill" : "mic.fill")
                            Text(input.isListening ? "Stop Listening" : input.isRequestingPermission ? "Cancel Request" : "Start Listening")
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(BodhiPill(palette: palette))
                    .accessibilityIdentifier("speech.microphone")

                    if input.isListening {
                        Text("Listening…").font(.bodhi(18)).accessibilityAddTraits(.updatesFrequently)
                    }

                    Text("Or type a time. For consecutive timers, separate each time with “again”.")
                        .font(.bodhi(17)).foregroundStyle(palette.secondary)

                    TextField("thirty minutes again one hour", text: $input.transcript, axis: .vertical)
                        .font(.bodhi(22))
                        .lineLimit(3...6)
                        .padding(12)
                        .background(palette.surface)
                        .overlay(Rectangle().stroke(palette.divider, lineWidth: 1))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($isEditing)
                        .accessibilityLabel("Time command")
                        .accessibilityIdentifier("speech.command")

                    if let message = parseError ?? input.errorMessage {
                        Text(message).font(.bodhi(17)).foregroundStyle(palette.secondary)
                            .accessibilityIdentifier("speech.error")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            BodhiRule(palette: palette)
            Button("Use Time", action: useTime)
                .buttonStyle(BodhiPill(palette: palette))
                .disabled(input.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(input.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
                .accessibilityIdentifier("speech.useTime")
        }
        .padding(24)
        .foregroundStyle(palette.foreground)
        .tint(palette.accent)
        .background(palette.background.ignoresSafeArea())
        .onChange(of: isEditing) { _, editing in if editing { stopCapture() } }
        .onChange(of: input.transcript) { _, _ in parseError = nil }
        .onChange(of: scenePhase) { _, phase in if phase == .background { stopCapture() } }
        .onDisappear { stopCapture() }
    }

    private func close() {
        stopCapture()
        onClose()
    }

    private func useTime() {
        stopCapture()
        do {
            let durations = try SpeechTimeParser.parse(input.transcript)
            if durations.count == 1, let seconds = durations.first {
                store.start(seconds: seconds)
            } else {
                store.start(steps: durations.map { TimerStep(seconds: $0) })
            }
            if store.preferences.speakTime { SpeechInput.speakConfirmation(durations) }
            onClose()
        } catch {
            parseError = error.localizedDescription
        }
    }

    private func stopCapture() {
        captureTask?.cancel()
        captureTask = nil
        input.stop()
    }
}
