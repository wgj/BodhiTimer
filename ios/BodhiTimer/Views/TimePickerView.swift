// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI

struct TimePickerView: View {
    @Bindable var store: TimerStore
    let palette: BodhiPalette
    let onClose: () -> Void
    let onAdvanced: () -> Void
    @State private var hours: Int
    @State private var minutes: Int
    @State private var seconds: Int
    @State private var hint: String?
    private let presetNames = ["One", "Two", "Three", "Four"]

    init(store: TimerStore, palette: BodhiPalette, onClose: @escaping () -> Void, onAdvanced: @escaping () -> Void) {
        self.store = store; self.palette = palette; self.onClose = onClose; self.onAdvanced = onAdvanced
        _hours = State(initialValue: min(60, store.lastSimpleSeconds / 3600))
        _minutes = State(initialValue: store.lastSimpleSeconds / 60 % 60)
        _seconds = State(initialValue: store.lastSimpleSeconds % 60)
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(rowHeight: 80)
            ScrollView { content(rowHeight: 60) }.frame(maxHeight: 300)
        }
        .frame(maxWidth: 320)
        .padding(.horizontal, 24)
    }

    private func content(rowHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            NumberStrip(title: "Hrs", value: $hours, palette: palette).frame(height: rowHeight)
            NumberStrip(title: "Min", value: $minutes, palette: palette).frame(height: rowHeight)
            NumberStrip(title: "Sec", value: $seconds, palette: palette).frame(height: rowHeight)
            BodhiRule(palette: palette)
            HStack(spacing: 0) {
                ForEach(0..<4) { index in
                    BodhiHoldButton(action: { usePreset(index) }, holdAction: {
                        store.savePreset(index: index, seconds: duration)
                        hint = duration > 0 ? "Preset saved" : "Preset cleared"
                    }, holdLabel: "Save selected time") {
                        Text(store.presets[index].map(TimeText.preset) ?? presetNames[index])
                            .font(.bodhi(16))
                            .lineLimit(1).minimumScaleFactor(0.65).frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .accessibilityIdentifier("picker.preset.\(index)")
                    .accessibilityHint("Hold to save the selected time")
                    verticalRule
                }
                BodhiHoldButton(action: {
                    if store.advancedSteps.isEmpty { onAdvanced() }
                    else { store.start(steps: store.advancedSteps); onClose() }
                }, holdAction: onAdvanced, holdLabel: "Edit timer list") {
                    Text("Adv").frame(maxWidth: .infinity, minHeight: 40)
                }
                .accessibilityIdentifier("picker.advanced")
                .accessibilityHint("Hold to edit the saved timer list")
            }
            BodhiRule(palette: palette)
            HStack(spacing: 0) {
                Button("Cancel", action: onClose).frame(maxWidth: .infinity, minHeight: 40)
                    .accessibilityIdentifier("picker.cancel")
                verticalRule
                Button("OK") {
                    guard duration > 0 else { hint = "Select time before starting"; return }
                    store.start(seconds: duration); onClose()
                }.frame(maxWidth: .infinity, minHeight: 40).accessibilityIdentifier("picker.ok")
            }
            if let hint {
                Text(hint).font(.bodhi(13)).foregroundStyle(palette.secondary).padding(.vertical, 4)
                    .accessibilityIdentifier("picker.hint")
            }
        }
        .padding(8)
        .background {
            RoundedRectangle(cornerRadius: 2).fill(palette.surface)
                .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
        }
    }

    private var duration: Int { hours * 3600 + minutes * 60 + seconds }
    private var verticalRule: some View { Rectangle().fill(palette.divider).frame(width: 1, height: 20) }
    private func usePreset(_ index: Int) {
        if let duration = store.presets[index], duration > 0 { store.start(seconds: duration); onClose() }
        else { hint = "Press and hold on button to set preset" }
    }
}

private struct NumberStrip: View {
    let title: String
    @Binding var value: Int
    let palette: BodhiPalette
    @State private var scrollPosition: Int?

    var body: some View {
        HStack(spacing: 0) {
            Button(title) { withAnimation { value = 0; scrollPosition = 0 } }
                .font(.bodhi(17)).frame(width: 48, height: 44)
                .accessibilityLabel("Reset \(title)")
            GeometryReader { geometry in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 6) {
                        ForEach(0...60, id: \.self) { number in
                            Text("\(number)").font(.bodhiNumerals(50))
                                .foregroundStyle(value == number ? palette.accent : palette.secondary)
                                .padding(.horizontal, 10).fixedSize(horizontal: true, vertical: false)
                                .frame(height: geometry.size.height)
                                .contentShape(Rectangle())
                                .onTapGesture { withAnimation { scrollPosition = number; value = number } }
                                .id(number)
                        }
                    }.scrollTargetLayout()
                }
                .contentMargins(.horizontal, geometry.size.width / 2, for: .scrollContent)
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $scrollPosition, anchor: .center)
                .onAppear { scrollPosition = value }
                .onChange(of: scrollPosition) { _, selected in if let selected { value = selected } }
                .onChange(of: value) { _, selected in if scrollPosition != selected { scrollPosition = selected } }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title).accessibilityValue("\(value)")
            .accessibilityIdentifier("picker.\(title)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: value = min(60, value + 1)
                case .decrement: value = max(0, value - 1)
                @unknown default: break
                }
            }
        }
    }
}
