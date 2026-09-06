// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct PreferencesView: View {
    @Bindable var store: TimerStore
    var onClose: () -> Void

    @Environment(\.colorScheme) private var systemScheme
    @State private var dialog: PreferenceDialog?
    @State private var showsAbout = false
    @State private var audition: SoundTarget?
    @State private var showsImageSource = false
    @State private var showsPhotos = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showsFileImporter = false
    @State private var importKind: ImportKind = .image
    @State private var isImporting = false
    @State private var importError: String?

    private var palette: BodhiPalette {
        BodhiPalette(theme: store.preferences.theme, systemScheme: systemScheme)
    }

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 0) {
                        soundPreferences
                        notificationPreferences
                        visualPreferences
                        miscellaneousPreferences
                    }
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)
            }
            .accessibilityHidden(dialog != nil || showsAbout)

            if let dialog {
                selectionDialog(dialog)
                    .zIndex(1)
            }
            if showsAbout {
                AboutView(theme: store.preferences.theme) { showsAbout = false }
                    .zIndex(2)
            }
            if isImporting {
                palette.background.opacity(0.7).ignoresSafeArea()
                ProgressView("Importing…")
                    .tint(palette.accent)
                    .foregroundStyle(palette.foreground)
                    .padding(24)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .font(.custom("SourceSansPro-Regular", size: 16))
        .foregroundStyle(palette.foreground)
        .statusBarHidden(false)
        .confirmationDialog("Use Custom Image", isPresented: $showsImageSource, titleVisibility: .visible) {
            Button("Photo Library") { showsPhotos = true }
            Button("Choose File") {
                importKind = .image
                showsFileImporter = true
            }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $showsPhotos, selection: $selectedPhoto, matching: .images)
        .onChange(of: selectedPhoto) { _, photo in
            guard let photo else { return }
            Task { await importPhoto(photo) }
        }
        .fileImporter(isPresented: $showsFileImporter, allowedContentTypes: importKind.contentTypes) { result in
            switch result {
            case .success(let url):
                Task { await importFile(url, kind: importKind) }
            case .failure(let error):
                importError = error.localizedDescription
            }
        }
        .alert("Could not import file", isPresented: Binding(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("Close", role: .cancel) { importError = nil }
        } message: {
            Text(importError ?? "Choose another file and try again.")
        }
        .onDisappear {
            if audition != nil { store.stopSound() }
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            Button(action: onClose) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 20, weight: .regular))
                    .frame(width: 44, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close Preferences")
            .accessibilityIdentifier("prefs.close")
            Text("Preferences")
                .font(.custom("SourceSansPro-Regular", size: 22))
                .accessibilityAddTraits(.isHeader)
            Spacer()
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 100)
        .background(palette.surface)
    }

    private var soundPreferences: some View {
        VStack(spacing: 0) {
            sectionTitle("Sound")
            row("Timer Sound", summary: BodhiSound.title(store.preferences.timerSound), id: "prefs.timerSound") {
                dialog = .sound(.timer)
            }
            row(testTitle(for: .timer), summary: testSummary(for: .timer), id: "prefs.testSound") {
                testSound(.timer)
            }
            row("Start Sound", summary: BodhiSound.title(store.preferences.startSound), id: "prefs.startSound") {
                dialog = .sound(.start)
            }
            row(testTitle(for: .start), summary: testSummary(for: .start), id: "prefs.testStartSound") {
                testSound(.start)
            }
            sliderRow("Sound Volume", summary: "as percent of media volume setting", value: doubleBinding(\.volume), range: 0...100, id: "prefs.volume")
            sliderRow("Preparation time", summary: "Add a delay before the timer starts.", value: doubleBinding(\.preparationSeconds), range: 0...120, id: "prefs.preparation")
            row("Do not Disturb", summary: "Use iPhone Focus to silence interruptions.", id: "prefs.focus") {
                dialog = .focus
            }
        }
    }

    private var notificationPreferences: some View {
        VStack(spacing: 0) {
            sectionTitle("Notification")
            checkRow("Always show a notification", summary: "Even if a tone is played", value: boolBinding(\.alwaysNotify), id: "prefs.alwaysNotify")
            row("Use old Notification Method", summary: "Android only. iPhone timers use iOS notifications.", enabled: false, id: "prefs.oldNotification") {}
            row("Customize notifications", summary: "Notifications can be customized in iPhone Settings", id: "prefs.notificationSettings") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
        }
    }

    private var visualPreferences: some View {
        VStack(spacing: 0) {
            sectionTitle("Visual")
            row("Color theme", summary: store.preferences.theme.title, id: "prefs.theme") {
                dialog = .theme
            }
            row("Animation Type", summary: store.preferences.animation == 0 ? "Fade-in image" : "Circle animation", id: "prefs.animation") {
                store.preferences.animation = store.preferences.animation == 0 ? 1 : 0
            }
            checkRow("Use Custom Image", value: Binding(
                get: { store.preferences.customImage },
                set: { enabled in
                    if enabled { showsImageSource = true }
                    else { store.preferences.customImage = false }
                }
            ), enabled: store.preferences.animation == 0, id: "prefs.customImage")
            checkRow("Full Screen", summary: "Hide the status bar when app is running.", value: boolBinding(\.fullScreen), id: "prefs.fullScreen")
            checkRow("Hide Time Left", summary: "Don't show time left.", value: boolBinding(\.hideTime), id: "prefs.hideTime")
        }
    }

    private var miscellaneousPreferences: some View {
        VStack(spacing: 0) {
            sectionTitle("Misc")
            checkRow("Auto-Restart Timer", summary: "Restart timer automatically when finished.", value: boolBinding(\.autoRestart), id: "prefs.autoRestart")
            checkRow("Switch Time Input Mode", summary: "Clicking on clock opens speech input (otherwise on long-click).", value: boolBinding(\.switchTimeInput), id: "prefs.switchTimeInput")
            checkRow("Speak Recognized Time", summary: "Audible playback when recognizing speech", value: boolBinding(\.speakTime), id: "prefs.speakTime")
            checkRow("Stay Awake", summary: "Don't allow the phone to go to sleep.", value: boolBinding(\.stayAwake), id: "prefs.stayAwake")
            row("About", summary: "About Bodhi Timer", id: "prefs.about") { showsAbout = true }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.custom("SourceSansPro-Regular", size: 14))
            .foregroundStyle(palette.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 9)
            .accessibilityAddTraits(.isHeader)
    }

    private func row(_ title: String, summary: String? = nil, enabled: Bool = true, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabels(title, summary: summary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: summary == nil ? 52 : 68)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityIdentifier(id)
    }

    private func rowLabels(_ title: String, summary: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.custom("SourceSansPro-Regular", size: 17))
                .foregroundStyle(palette.foreground)
            if let summary {
                Text(summary)
                    .font(.custom("SourceSansPro-Regular", size: 14))
                    .foregroundStyle(palette.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
    }

    private func checkRow(_ title: String, summary: String? = nil, value: Binding<Bool>, enabled: Bool = true, id: String) -> some View {
        Button {
            value.wrappedValue.toggle()
        } label: {
            HStack(spacing: 20) {
                rowLabels(title, summary: summary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: value.wrappedValue ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(value.wrappedValue ? palette.accent : palette.secondary)
                    .frame(width: 24)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: summary == nil ? 52 : 68)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityLabel(title)
        .accessibilityValue(value.wrappedValue ? "On" : "Off")
        .accessibilityHint(summary ?? "")
        .accessibilityIdentifier(id)
    }

    private func sliderRow(_ title: String, summary: String, value: Binding<Double>, range: ClosedRange<Double>, id: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            rowLabels(title, summary: summary)
            HStack(spacing: 18) {
                BodhiSlider(value: value, range: range, palette: palette)
                    .frame(height: 32)
                    .accessibilityLabel(title)
                    .accessibilityIdentifier(id)
                Text("\(Int(value.wrappedValue))")
                    .foregroundStyle(palette.secondary)
                    .monospacedDigit()
                    .frame(width: 29, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func selectionDialog(_ selection: PreferenceDialog) -> some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture { dialog = nil }
                VStack(alignment: .leading, spacing: 0) {
                    Text(selection.title)
                        .font(.custom("SourceSansPro-Regular", size: 22))
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 16)
                        .accessibilityAddTraits(.isHeader)
                    switch selection {
                    case .sound(let target):
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(BodhiSound.choices, id: \.id) { choice in
                                    radioRow(choice.title, selected: selectedSound(target) == choice.id || (choice.id == "file" && selectedSound(target) == "file-start")) {
                                        selectSound(choice.id, for: target)
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: max(180, geometry.size.height * 0.6))
                    case .theme:
                        VStack(spacing: 0) {
                            ForEach(AppTheme.allCases, id: \.self) { theme in
                                radioRow(theme.title, selected: store.preferences.theme == theme) {
                                    store.preferences.theme = theme
                                    dialog = nil
                                }
                            }
                        }
                    case .focus:
                        Text("To turn on Do Not Disturb, open Control Center, tap Focus, then tap Do Not Disturb. You can also set a schedule in Settings → Focus. iPhone apps cannot change this setting for you.")
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 16)
                    }
                    HStack {
                        Spacer()
                        Button(selection == .focus ? "Close" : "Cancel") { dialog = nil }
                            .buttonStyle(.plain)
                            .foregroundStyle(palette.accent)
                            .frame(minWidth: 64, minHeight: 44)
                            .accessibilityIdentifier("prefs.dialog.close")
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .frame(width: min(geometry.size.width - 48, 460))
                .background {
                    RoundedRectangle(cornerRadius: 4).fill(palette.surface)
                        .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
                }
                .accessibilityAddTraits(.isModal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func radioRow(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 24) {
                ZStack {
                    Circle().stroke(selected ? palette.accent : palette.secondary, lineWidth: 2)
                    if selected { Circle().fill(palette.accent).padding(5) }
                }
                .frame(width: 20, height: 20)
                Text(title)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 24)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func boolBinding(_ keyPath: WritableKeyPath<AppPreferences, Bool>) -> Binding<Bool> {
        Binding(get: { store.preferences[keyPath: keyPath] }, set: { store.preferences[keyPath: keyPath] = $0 })
    }

    private func doubleBinding(_ keyPath: WritableKeyPath<AppPreferences, Double>) -> Binding<Double> {
        Binding(get: { store.preferences[keyPath: keyPath] }, set: { store.preferences[keyPath: keyPath] = $0 })
    }

    private func selectedSound(_ target: SoundTarget) -> String {
        target == .timer ? store.preferences.timerSound : store.preferences.startSound
    }

    private func selectSound(_ sound: String, for target: SoundTarget) {
        store.stopSound()
        audition = nil
        dialog = nil
        if sound == "file" {
            importKind = .sound(target)
            showsFileImporter = true
        } else if target == .timer {
            store.preferences.timerSound = sound
        } else {
            store.preferences.startSound = sound
        }
    }

    private func testSound(_ target: SoundTarget) {
        if store.isPlayingSound {
            store.stopSound()
            audition = nil
        } else {
            audition = target
            store.playSound(selectedSound(target))
        }
    }

    private func testTitle(for target: SoundTarget) -> String {
        if store.isPlayingSound && audition == target { return "Stop Sound" }
        return target == .timer ? "Test Sound" : "Test Start Sound"
    }

    private func testSummary(for target: SoundTarget) -> String {
        if store.isPlayingSound && audition == target { return "Click to stop the current playing sound." }
        return target == .timer ? "Play the current timer sound." : "Play the current start sound."
    }

    @MainActor private func importPhoto(_ photo: PhotosPickerItem) async {
        isImporting = true
        defer { isImporting = false; selectedPhoto = nil }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else { throw PreferenceImportError.unreadableImage }
            try saveImage(data)
            store.preferences.customImage = true
        } catch { importError = error.localizedDescription }
    }

    @MainActor private func importFile(_ url: URL, kind: ImportKind) async {
        isImporting = true
        defer { isImporting = false }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            switch kind {
            case .image:
                try saveImage(Data(contentsOf: url))
                store.preferences.customImage = true
            case .sound(let target):
                let fileName = target == .timer ? "custom.caf" : "custom-start.caf"
                let clipped = try await Task.detached(priority: .userInitiated) {
                    try CustomAudioImport.convert(url, fileName: fileName)
                }.value
                if target == .timer { store.preferences.timerSound = "file" }
                else { store.preferences.startSound = "file-start" }
                if clipped { store.message = "Sound imported. The first 29 seconds will play." }
            }
        } catch { importError = error.localizedDescription }
    }

    private func saveImage(_ data: Data) throws {
        guard let image = UIImage(data: data) else { throw PreferenceImportError.unreadableImage }
        let scale = min(1, 2_048 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let normalized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let png = normalized.pngData() else { throw PreferenceImportError.unreadableImage }
        let documents = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        try png.write(to: documents.appendingPathComponent("custom-image.png"), options: .atomic)
    }
}

private enum SoundTarget: Equatable, Sendable { case timer, start }

private enum PreferenceDialog: Equatable {
    case sound(SoundTarget), theme, focus
    var title: String {
        switch self {
        case .sound(.timer): "Timer Sound"
        case .sound(.start): "Start Sound"
        case .theme: "Color theme"
        case .focus: "Do not Disturb"
        }
    }
}

private enum ImportKind {
    case image, sound(SoundTarget)
    var contentTypes: [UTType] {
        switch self {
        case .image: [.image]
        case .sound: [.audio]
        }
    }
}

private enum PreferenceImportError: LocalizedError {
    case unreadableImage
    var errorDescription: String? {
        switch self {
        case .unreadableImage: "This image could not be opened. Choose a different image."
        }
    }
}
