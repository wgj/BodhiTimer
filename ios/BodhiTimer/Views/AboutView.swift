// iPhone port of Bodhi Timer. Modified 2026-09-05. GPL-3.0-or-later.
import SwiftUI
import WebKit

struct AboutView: View {
    var theme: AppTheme = .system
    var onClose: () -> Void
    @Environment(\.colorScheme) private var systemScheme

    private var palette: BodhiPalette {
        BodhiPalette(theme: theme, systemScheme: systemScheme)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture(perform: onClose)
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Image("launcher")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32, height: 32)
                            .accessibilityHidden(true)
                        Text("About Bodhi Timer")
                            .font(.custom("SourceSansPro-Regular", size: 22))
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 12)
                    AboutHelpWebView(foreground: palette.foreground, background: palette.surface, systemScheme: systemScheme)
                        .padding(.horizontal, 16)
                    HStack {
                        Spacer()
                        Button("Close", action: onClose)
                            .font(.custom("SourceSansPro-Regular", size: 16))
                            .buttonStyle(.plain)
                            .foregroundStyle(palette.accent)
                            .frame(minWidth: 64, minHeight: 44)
                            .accessibilityIdentifier("about.close")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .foregroundStyle(palette.foreground)
                .frame(width: min(geometry.size.width - 40, 560), height: geometry.size.height * 0.85)
                .background {
                    RoundedRectangle(cornerRadius: 4).fill(palette.surface)
                        .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
                }
                .accessibilityAddTraits(.isModal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Preserve the Android help and credits, with a clear iPhone fork notice and
/// offline access to the licenses included with the app.
private struct AboutHelpWebView: UIViewRepresentable {
    let foreground: Color
    let background: Color
    let systemScheme: ColorScheme

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView(frame: .zero)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.navigationDelegate = context.coordinator
        view.scrollView.showsHorizontalScrollIndicator = false
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let textColor = cssColor(foreground)
        let backgroundColor = cssColor(background)
        let colors = textColor + backgroundColor
        guard context.coordinator.colors != colors else { return }
        context.coordinator.colors = colors
        let html = """
        <!doctype html>
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
          body { margin: 8px; color: \(textColor); background: \(backgroundColor); text-align: justify; font-size: 16px; line-height: 1.3; -webkit-text-size-adjust: 100%; }
          a { color: rgb(255,87,34); text-decoration: none; }
          pre { white-space: pre-wrap; overflow-wrap: anywhere; text-align: left; font-size: 14px; }
          p:first-child { margin-top: 0; }
        </style></head><body>
          <p><a href="bodhi-notices://privacy">Privacy Policy</a> · <a href="https://github.com/wgj/BodhiTimer/issues">Support</a></p>
          <p><b>An independent iPhone fork</b><br>This app is a modified iPhone port of <a href="https://github.com/yuttadhammo/BodhiTimer">Bodhi Timer by yuttadhammo and the BodhiTimer developers</a>. This fork is maintained separately at <a href="https://github.com/wgj/BodhiTimer">wgj/BodhiTimer</a>.</p>
          <p>The iPhone port and asset conversions were made on September 5, 2026. Original software and artwork notices: Copyright (C) 2014-2022 BodhiTimer developers.</p>
          <p>This software is licensed under GNU GPL version 3 or later. It comes <b>without any warranty</b>, including merchantability or fitness for a particular purpose. You may use, modify, and redistribute it under that license.</p>
          <p><a href="https://github.com/wgj/BodhiTimer">iPhone source code</a> · <a href="bodhi-notices://gpl">GNU GPL license</a> · <a href="bodhi-notices://credits">Fork and asset notices</a></p>
          <p><b>Bodhi Timer</b> is an elegant, minimalist countdown timer. It was designed mainly for use as a meditation timer but can easily be used for any similar purpose.</p>
          <p><b>Set the time</b> via the clock button in the top left corner. You may <b>set presets</b> by choosing a time then holding down on one of the four preset buttons.</p>
          <p>You may alternatively <b>use speech to set the time</b> by long-pressing the clock button. These behaviours can be swapped via the preference screen.</p>
          <p><b>To set multiple consecutive timers</b>, long-click on the "adv" button in the time set screen, then create a list of times, or simply use the speech recognition, separating each time with the word "again". For example, say "<b>thirty minutes again one hour</b>" to set two consecutive timers, first for thirty minutes then for one hour.</p>
          <p><b>Pause/resume</b> via the buttons in the bottom left corner and stop the timer via the button in the bottom right. <b>Change preferences</b> via the top-right button.</p>
          <p>Animation may be toggled between a fade-in Bodhi Leaf or an animated Enso brush drawing, chosen from the preferences screen. The Bodhi leaf may also be substituted for a custom image via the preferences screen.</p>
          <p>The Android app also offers a timer widget. That Android widget is not available in this iPhone port.</p>
          <p>Original Android source: <b><a href="https://github.com/yuttadhammo/BodhiTimer">yuttadhammo/BodhiTimer on GitHub</a></b>. This port is based on Android 6.3.0, commit <a href="https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef">bf90509d6874</a>.</p>
          <h4>Credits</h4>
          <p>The original Android Bodhi Timer project credits code from the open source TeaTimer app by Ralph Gootee, which is also available <b><a href="https://github.com/ralphleon/TeaTimer">on GitHub</a></b>.</p>
          <p>The Enso image was drawn by Ryōnen Gensō (1646-1711). Next to the Enso she has written:<br>
          "When you do understand yourself fully,<br>
          there is not one thing."<br><br>
          Singing Bowl Low sound: <a href="https://freesound.org/people/juskiddink/sounds/122647/">“Singing bowl 2.wav” by juskiddink</a>, supplied by the upstream project under <a href="bodhi-notices://cc-by-sa">CC BY-SA 3.0</a>. Converted to CAF for this port; notification copies are shortened to 29 seconds. These adaptations use the same license.</p>
          <p>Source Sans Pro: Copyright 2010, 2012, 2014 Adobe Systems Incorporated, with Reserved Font Name ‘Source’. The unmodified fonts are licensed under the <a href="bodhi-notices://ofl">SIL Open Font License 1.1</a>.</p>
        </body></html>
        """
        context.coordinator.aboutHTML = html
        context.coordinator.textColor = textColor
        context.coordinator.backgroundColor = backgroundColor
        uiView.loadHTMLString(html, baseURL: nil)
    }

    private func cssColor(_ color: Color) -> String {
        let traits = UITraitCollection(userInterfaceStyle: systemScheme == .dark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return "rgb(\(Int(red * 255)),\(Int(green * 255)),\(Int(blue * 255)))"
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var colors: String?
        var aboutHTML = ""
        var textColor = ""
        var backgroundColor = ""

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else { return .allow }
            if url.scheme == "bodhi-notices" {
                showNotice(url.host ?? "", in: webView)
                return .cancel
            }
            if ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                await UIApplication.shared.open(url)
                return .cancel
            }
            return .cancel
        }

        private func showNotice(_ identifier: String, in webView: WKWebView) {
            if identifier == "about" {
                webView.loadHTMLString(aboutHTML, baseURL: nil)
                return
            }
            let document: (title: String, name: String, ext: String)
            switch identifier {
            case "gpl": document = ("GNU General Public License", "BodhiTimer-GPL-3.0", "txt")
            case "cc-by-sa": document = ("Creative Commons Attribution-ShareAlike 3.0", "CC-BY-SA-3.0", "txt")
            case "ofl": document = ("SIL Open Font License 1.1", "SourceSansPro-OFL-1.1", "txt")
            case "credits": document = ("Fork and asset notices", "AssetCredits", "md")
            case "privacy": document = ("Privacy Policy", "PrivacyPolicy", "md")
            default: return
            }
            let text = Bundle.main.url(forResource: document.name, withExtension: document.ext)
                .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
                ?? "This notice could not be loaded. Please reinstall the app to restore its bundled notices."
            let escapedText = text.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
            let policyLinks = identifier == "privacy"
                ? "<p><a href=\"https://github.com/wgj/BodhiTimer/blob/master/ios/PRIVACY.md\">View current policy online</a> · <a href=\"https://github.com/wgj/BodhiTimer/issues\">Support</a></p>"
                : ""
            webView.loadHTMLString("""
            <!doctype html>
            <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
            <style>
              body { margin: 8px; color: \(textColor); background: \(backgroundColor); font-size: 16px; line-height: 1.3; -webkit-text-size-adjust: 100%; }
              a { color: rgb(255,87,34); text-decoration: none; }
              pre { white-space: pre-wrap; overflow-wrap: anywhere; font-size: 14px; }
            </style></head><body>
              <p><a href="bodhi-notices://about">Back to About</a></p>
              <h3>\(document.title)</h3>\(policyLinks)<pre>\(escapedText)</pre>
              <p><a href="bodhi-notices://about">Back to About</a></p>
            </body></html>
            """, baseURL: nil)
        }
    }
}
