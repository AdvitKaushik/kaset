import AppKit
import SwiftUI

struct SubtitleStyleSettingsSection: View {
    @Bindable var settings: SettingsManager

    @State private var systemStyle = NativeCaptionStyle.current()

    private static let captionsSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?Captioning"
    )

    var body: some View {
        Section {
            Picker(String(localized: "Style"), selection: self.$settings.subtitleStyleSource) {
                ForEach(SubtitleStyleSource.allCases) { source in
                    Text(source.displayName).tag(source)
                }
            }
            .pickerStyle(.segmented)

            SubtitlePreview(style: self.previewStyle)

            if self.settings.subtitleStyleSource == .custom {
                Picker(String(localized: "Font"), selection: self.$settings.subtitleStylePreferences.font) {
                    ForEach(SubtitleStylePreferences.FontChoice.allCases) { font in
                        Text(font.displayName).tag(font)
                    }
                }

                Picker(String(localized: "Weight"), selection: self.$settings.subtitleStylePreferences.weight) {
                    ForEach(SubtitleStylePreferences.WeightChoice.allCases) { weight in
                        Text(weight.displayName).tag(weight)
                    }
                }

                LabeledContent(String(localized: "Size")) {
                    HStack {
                        Slider(
                            value: self.$settings.subtitleStylePreferences.size,
                            in: SubtitleStylePreferences.sizeRange,
                            step: 0.05
                        )
                        .labelsHidden()
                        Text(self.sizePercent)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                    }
                }

                ColorPicker(
                    String(localized: "Text Color"),
                    selection: self.colorBinding(\.textColor),
                    supportsOpacity: true
                )

                ColorPicker(
                    String(localized: "Background"),
                    selection: self.colorBinding(\.backgroundColor),
                    supportsOpacity: true
                )

                Picker(String(localized: "Text Edge"), selection: self.$settings.subtitleStylePreferences.edge) {
                    ForEach(SubtitleStylePreferences.EdgeChoice.allCases) { edge in
                        Text(edge.displayName).tag(edge)
                    }
                }

                Button(String(localized: "Reset to Default")) {
                    self.settings.subtitleStylePreferences = .default
                }
                .disabled(self.settings.subtitleStylePreferences == .default)
            } else if let url = Self.captionsSettingsURL {
                Button(String(localized: "Open Captions Settings…")) {
                    NSWorkspace.shared.open(url)
                }
            }
        } header: {
            Text(String(localized: "Subtitles"))
        } footer: {
            Text(self.footer)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onChange(of: self.settings.subtitleStyleSource) { _, _ in
            YouTubeWatchWebView.shared.reapplyCaptionStyle()
        }
        .onChange(of: self.settings.subtitleStylePreferences) { _, _ in
            YouTubeWatchWebView.shared.reapplyCaptionStyle()
        }
        .onReceive(NotificationCenter.default.publisher(for: NativeCaptionStyle.settingsChangedNotification)) { _ in
            self.systemStyle = NativeCaptionStyle.current()
        }
    }

    private var previewStyle: NativeCaptionStyle {
        switch self.settings.subtitleStyleSource {
        case .system: self.systemStyle
        case .custom: self.settings.subtitleStylePreferences.captionStyle
        }
    }

    private var sizePercent: String {
        "\(Int((self.settings.subtitleStylePreferences.clampedSize * 100).rounded()))%"
    }

    private var footer: String {
        switch self.settings.subtitleStyleSource {
        case .system:
            String(localized: "Follows the caption style in System Settings → Accessibility → Captions.")
        case .custom:
            String(localized: "Applies to YouTube videos in the window, the pop-out player and full screen.")
        }
    }

    private func colorBinding(
        _ keyPath: WritableKeyPath<SubtitleStylePreferences, NativeCaptionStyle.Color> & Sendable
    ) -> Binding<CGColor> {
        Binding(
            get: { self.settings.subtitleStylePreferences[keyPath: keyPath].cgColor },
            set: { color in
                self.settings.subtitleStylePreferences[keyPath: keyPath] = NativeCaptionStyle.color(color, opacity: 1)
            }
        )
    }
}

struct SubtitlePreview: View {
    let style: NativeCaptionStyle

    private var fontSize: CGFloat {
        min(16 * CGFloat(self.style.sizeScale), 30)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [
                    Color(red: 0.18, green: 0.24, blue: 0.34),
                    Color(red: 0.62, green: 0.5, blue: 0.38),
                    Color(red: 0.86, green: 0.82, blue: 0.74),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            self.caption
                .padding(.bottom, 14)
                .padding(.horizontal, 12)
        }
        .frame(height: 124)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var caption: some View {
        let size = self.fontSize
        let window = self.style.windowColor
        return Text(String(localized: "Subtitles look like this."))
            .font(self.style.previewFont(size: size))
            .foregroundStyle(Color(cgColor: self.style.textColor.cgColor))
            .modifier(SubtitleEdgeEffect(edge: self.style.edge, size: size))
            .padding(.horizontal, size * 0.32)
            .padding(.vertical, size * 0.06)
            .background(
                Color(cgColor: self.style.backgroundColor.cgColor),
                in: RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
            )
            .padding(window.isVisible ? size * 0.3 : 0)
            .background(
                Color(cgColor: window.cgColor),
                in: RoundedRectangle(cornerRadius: max(self.style.windowCornerRadius, 0), style: .continuous)
            )
            .multilineTextAlignment(.center)
            .lineLimit(2)
    }
}

private struct SubtitleEdgeEffect: ViewModifier {
    let edge: NativeCaptionStyle.Edge
    let size: CGFloat

    func body(content: Content) -> some View {
        let offset = max(self.size * 0.045, 0.75)
        let edgeColor = Color.black.opacity(0.9)
        switch self.edge {
        case .none:
            content
        case .dropShadow:
            content.shadow(color: edgeColor, radius: self.size * 0.1, x: 0, y: self.size * 0.06)
        case .raised:
            content.shadow(color: edgeColor, radius: 0.5, x: -offset, y: -offset)
        case .depressed:
            content.shadow(color: edgeColor, radius: 0.5, x: offset, y: offset)
        case .uniform:
            content
                .shadow(color: edgeColor, radius: 0, x: offset, y: 0)
                .shadow(color: edgeColor, radius: 0, x: -offset, y: 0)
                .shadow(color: edgeColor, radius: 0, x: 0, y: offset)
                .shadow(color: edgeColor, radius: 0, x: 0, y: -offset)
        }
    }
}
