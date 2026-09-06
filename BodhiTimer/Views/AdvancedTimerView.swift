// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI
import UniformTypeIdentifiers

struct AdvancedTimerView: View {
    @Bindable var store: TimerStore
    let palette: BodhiPalette
    let onClose: () -> Void
    @State private var steps: [TimerStep]
    @State private var hours = ""
    @State private var minutes = ""
    @State private var seconds = ""
    @State private var sound = "default"
    @State private var selectingSound = false
    @State private var inputError: String?
    @State private var importingSound = false
    @State private var convertingSound = false
    @FocusState private var focused: Field?
    private enum Field { case hours, minutes, seconds }

    init(store: TimerStore, palette: BodhiPalette, onClose: @escaping () -> Void) {
        self.store = store; self.palette = palette; self.onClose = onClose
        _steps = State(initialValue: store.advancedSteps)
    }

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                if steps.isEmpty {
                    Text("Empty").frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(steps) { step in
                                HStack(spacing: 8) {
                                    Text(humanTime(step.seconds)).frame(maxWidth: .infinity, alignment: .leading)
                                    Text(BodhiSound.title(step.sound)).frame(maxWidth: .infinity, alignment: .leading)
                                    Button("x") { steps.removeAll { $0.id == step.id } }
                                        .buttonStyle(BodhiPill(palette: palette)).frame(width: 84)
                                        .accessibilityLabel("Delete \(humanTime(step.seconds))")
                                }.frame(minHeight: 40).padding(.vertical, 2)
                                BodhiRule(palette: palette)
                            }
                        }
                    }
                }
                controls
            }.padding(15)
            if selectingSound { soundDialog }
        }
        .onChange(of: hours) { _, text in if text.count >= 2 { focused = .minutes } }
        .onChange(of: minutes) { _, text in if text.count >= 2 { focused = .seconds } }
        .fileImporter(isPresented: $importingSound, allowedContentTypes: [.audio]) { result in
            switch result {
            case .success(let url): Task { await importSound(url) }
            case .failure(let error): inputError = error.localizedDescription
            }
        }
        .overlay {
            if convertingSound {
                palette.background.opacity(0.75).ignoresSafeArea()
                ProgressView("Importing…").padding(24).background(palette.surface)
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            BodhiRule(palette: palette)
            if let inputError { Text(inputError).font(.bodhi(13)).foregroundStyle(palette.accent) }
            HStack(spacing: 8) {
                numberField("hh", value: $hours, field: .hours)
                numberField("mm", value: $minutes, field: .minutes)
                numberField("ss", value: $seconds, field: .seconds)
                Button("Add", action: add).buttonStyle(BodhiPill(palette: palette)).frame(width: 84)
                    .accessibilityIdentifier("advanced.add")
                Button("C") { hours = ""; minutes = ""; seconds = ""; inputError = nil }
                    .buttonStyle(BodhiPill(palette: palette)).frame(width: 76)
                    .accessibilityLabel("Clear time fields")
            }
            HStack(spacing: 8) {
                Text("Sound")
                Button(BodhiSound.title(sound)) { focused = nil; selectingSound = true }
                    .buttonStyle(BodhiPill(palette: palette)).accessibilityIdentifier("advanced.sound")
            }
            HStack(spacing: 8) {
                Button("Cancel", action: onClose).accessibilityIdentifier("advanced.cancel")
                Button("Save") { store.saveAdvanced(steps); onClose() }.accessibilityIdentifier("advanced.save")
            }.buttonStyle(BodhiPill(palette: palette))
        }
    }

    private func numberField(_ placeholder: String, value: Binding<String>, field: Field) -> some View {
        TextField(placeholder, text: value).keyboardType(.numberPad).focused($focused, equals: field)
            .font(.bodhi(20)).frame(minWidth: 25, minHeight: 36)
            .overlay(alignment: .bottom) { Rectangle().fill(focused == field ? palette.accent : palette.secondary).frame(height: 1) }
            .accessibilityIdentifier("advanced.\(placeholder)")
    }

    private func add() {
        guard steps.count < 100 else { inputError = "Use no more than 100 consecutive timers."; return }
        guard [hours, minutes, seconds].allSatisfy({ $0.isEmpty || ($0.count <= 4 && $0.allSatisfy(\.isNumber)) }) else {
            inputError = "Enter a valid time."; return
        }
        let duration = (Int(hours) ?? 0) * 3600 + (Int(minutes) ?? 0) * 60 + (Int(seconds) ?? 0)
        guard duration > 0 && duration <= 219660 else { inputError = "Enter a time from 1 second to 61 hours."; return }
        steps.append(TimerStep(seconds: duration, sound: sound))
        hours = ""; minutes = ""; seconds = ""; focused = nil; inputError = nil
    }

    private var soundDialog: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture { selectingSound = false }
            VStack(alignment: .leading, spacing: 0) {
                Text("Sound").font(.bodhi(22)).padding(20)
                ScrollView {
                    VStack(spacing: 0) {
                        soundChoice(id: "default", title: "System Default")
                        ForEach(BodhiSound.choices, id: \.id) { choice in
                            soundChoice(id: choice.id, title: choice.title)
                        }
                    }
                }
                Button("Cancel") { selectingSound = false }.frame(maxWidth: .infinity, alignment: .trailing).padding(20)
            }.frame(maxWidth: 340, maxHeight: 580).background(palette.surface, in: RoundedRectangle(cornerRadius: 24)).padding(24)
        }
    }

    private func soundChoice(id: String, title: String) -> some View {
        Button {
            selectingSound = false
            if id == "file" { importingSound = true }
            else { sound = id }
        } label: {
            HStack(spacing: 18) {
                Image(systemName: sound == id ? "largecircle.fill.circle" : "circle").foregroundStyle(palette.accent)
                Text(title); Spacer()
            }.padding(.horizontal, 24).frame(minHeight: 48)
        }
    }

    @MainActor private func importSound(_ url: URL) async {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() }; convertingSound = false }
        convertingSound = true
        let fileName = "interval-\(UUID().uuidString).caf"
        do {
            let clipped = try await Task.detached { try CustomAudioImport.convert(url, fileName: fileName) }.value
            sound = "custom:\(fileName)"
            inputError = clipped ? "Sound imported. iPhone alerts use the first 29 seconds." : nil
        } catch { inputError = "Could not import sound: \(error.localizedDescription)" }
    }

    private func humanTime(_ seconds: Int) -> String {
        let components = [(seconds / 3600, "hour"), (seconds / 60 % 60, "minute"), (seconds % 60, "second")]
        return components.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }.joined(separator: ", ")
    }
}
