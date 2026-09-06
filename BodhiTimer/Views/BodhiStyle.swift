// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI
import CoreText

struct BodhiPalette {
    let background: Color
    let surface: Color
    let foreground: Color
    let secondary: Color
    let accent: Color
    let divider: Color

    init(theme: AppTheme, systemScheme: ColorScheme) {
        let dark = theme == .black || theme == .dark || (theme == .system && systemScheme == .dark)
        background = theme == .black ? .black : Color(hex: dark ? 0x1C1B1F : 0xFFFBFE)
        surface = Color(hex: dark ? 0x28272C : 0xFFFFFF)
        foreground = theme == .black ? .white : Color(hex: dark ? 0xE6E1E5 : 0x1C1B1F)
        secondary = Color(hex: dark ? 0xCAC4D0 : 0x49454F)
        accent = Color(hex: dark ? 0xD0BCFF : 0x6750A4)
        divider = Color(hex: dark ? 0x49454F : 0xDDDDDD)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: 1)
    }
}

extension Font {
    static func bodhi(_ size: CGFloat) -> Font { .custom("SourceSansPro-Regular", size: size) }
    static func bodhiNumerals(_ size: CGFloat) -> Font {
        let base = UIFont(name: "SourceSansPro-Regular", size: size) ?? .systemFont(ofSize: size)
        let descriptor = base.fontDescriptor.addingAttributes([
            .featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberCaseType,
                                UIFontDescriptor.FeatureKey.selector: kLowerCaseNumbersSelector]]
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }
}

struct BodhiPill: ButtonStyle {
    let palette: BodhiPalette
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.bodhi(16)).frame(maxWidth: .infinity).frame(minHeight: 36)
            .foregroundStyle(palette.background)
            .background(palette.accent.opacity(configuration.isPressed ? 0.75 : 1), in: Capsule())
    }
}

struct BodhiRule: View {
    let palette: BodhiPalette
    var body: some View { Rectangle().fill(palette.divider).frame(height: 1) }
}

/// Tap and hold are exclusive. A saved preset must never start on the same touch.
struct BodhiHoldButton<Label: View>: View {
    let action: () -> Void
    let holdAction: () -> Void
    var holdLabel = "Press and hold"
    @ViewBuilder let label: () -> Label

    var body: some View {
        label()
            .contentShape(Rectangle())
            .gesture(
                LongPressGesture(minimumDuration: 0.6)
                    .exclusively(before: TapGesture())
                    .onEnded { event in
                        switch event {
                        case .first(true): holdAction()
                        case .second: action()
                        default: break
                        }
                    }
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
            .accessibilityAction(named: Text(holdLabel)) { holdAction() }
    }
}

/// Keep the Android track and thumb while using UIKit's scroll-view touch arbitration.
struct BodhiSlider: UIViewRepresentable {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let palette: BodhiPalette

    func makeCoordinator() -> Coordinator { Coordinator(value: $value) }

    func makeUIView(context: Context) -> UISlider {
        let slider = UISlider()
        slider.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        return slider
    }

    func updateUIView(_ slider: UISlider, context: Context) {
        context.coordinator.value = $value
        slider.minimumValue = Float(range.lowerBound)
        slider.maximumValue = Float(range.upperBound)
        slider.value = Float(value)
        slider.minimumTrackTintColor = UIColor(palette.accent)
        slider.maximumTrackTintColor = UIColor(palette.divider)
        let color = UIColor(palette.accent)
        let thumb = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { renderer in
            color.setFill()
            renderer.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        slider.setThumbImage(thumb, for: .normal)
        slider.setThumbImage(thumb, for: .highlighted)
        slider.accessibilityValue = "\(Int(value))"
    }

    @MainActor final class Coordinator: NSObject {
        var value: Binding<Double>
        init(value: Binding<Double>) { self.value = value }
        @objc func changed(_ sender: UISlider) {
            value.wrappedValue = Double(sender.value).rounded()
            sender.accessibilityValue = "\(Int(value.wrappedValue))"
        }
    }
}
