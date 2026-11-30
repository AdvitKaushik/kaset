import AppKit
import CoreText
import MediaAccessibility

struct NativeCaptionStyle: Equatable {
    enum Edge: Equatable {
        case none
        case raised
        case depressed
        case uniform
        case dropShadow
    }

    enum FontFamily: Equatable {
        case system
        case named(String)
        case generic(String)
    }

    struct Color: Codable, Equatable {
        var red: Double
        var green: Double
        var blue: Double
        var alpha: Double

        static let white = Color(red: 1, green: 1, blue: 1, alpha: 1)
        static let clear = Color(red: 0, green: 0, blue: 0, alpha: 0)

        var cgColor: CGColor {
            CGColor(srgbRed: self.red, green: self.green, blue: self.blue, alpha: self.alpha)
        }

        var css: String {
            let channel = { (value: Double) in Int((min(max(value, 0), 1) * 255).rounded()) }
            let opacity = (min(max(self.alpha, 0), 1) * 100).rounded() / 100
            return "rgba(\(channel(self.red)), \(channel(self.green)), \(channel(self.blue)), \(opacity))"
        }

        var isVisible: Bool {
            self.alpha > 0.01
        }
    }

    static let styleElementID = "kaset-native-captions"
    static let settingsChangedNotification = Notification.Name(kMACaptionAppearanceSettingsChangedNotification as String)

    var fontFamily: FontFamily
    var fontWeight: Int
    var textColor: Color
    var backgroundColor: Color
    var windowColor: Color
    var windowCornerRadius: Double
    var relativeSize: Double
    var edge: Edge

    static let standard = NativeCaptionStyle(
        fontFamily: .system,
        fontWeight: 500,
        textColor: .white,
        backgroundColor: Color(red: 0, green: 0, blue: 0, alpha: 0.75),
        windowColor: .clear,
        windowCornerRadius: 0,
        relativeSize: 1,
        edge: .none
    )

    static func current() -> NativeCaptionStyle {
        let domain = MACaptionAppearanceDomain.user
        let descriptor = MACaptionAppearanceCopyFontDescriptorForStyle(domain, nil, .default).takeRetainedValue()
        let font = CTFontCreateWithFontDescriptor(descriptor, 0, nil)
        let familyName = Self.cssFontFamily(CTFontCopyFamilyName(font) as String)
        let traits = CTFontCopyTraits(font) as? [CFString: Any]
        let weightTrait = (traits?[kCTFontWeightTrait] as? NSNumber)?.doubleValue ?? 0

        return NativeCaptionStyle(
            fontFamily: familyName.map(FontFamily.named) ?? .system,
            fontWeight: Self.cssFontWeight(trait: weightTrait, isSystemFont: familyName == nil),
            textColor: Self.color(
                MACaptionAppearanceCopyForegroundColor(domain, nil).takeRetainedValue(),
                opacity: MACaptionAppearanceGetForegroundOpacity(domain, nil)
            ),
            backgroundColor: Self.color(
                MACaptionAppearanceCopyBackgroundColor(domain, nil).takeRetainedValue(),
                opacity: MACaptionAppearanceGetBackgroundOpacity(domain, nil)
            ),
            windowColor: Self.color(
                MACaptionAppearanceCopyWindowColor(domain, nil).takeRetainedValue(),
                opacity: MACaptionAppearanceGetWindowOpacity(domain, nil)
            ),
            windowCornerRadius: Double(MACaptionAppearanceGetWindowRoundedCornerRadius(domain, nil)),
            relativeSize: Double(MACaptionAppearanceGetRelativeCharacterSize(domain, nil)),
            edge: Self.edge(MACaptionAppearanceGetTextEdgeStyle(domain, nil))
        )
    }

    static func color(_ color: CGColor, opacity: CGFloat) -> Color {
        guard let rgb = NSColor(cgColor: color)?.usingColorSpace(.sRGB) else {
            return Color(red: 1, green: 1, blue: 1, alpha: Double(opacity))
        }
        return Color(
            red: Double(rgb.redComponent),
            green: Double(rgb.greenComponent),
            blue: Double(rgb.blueComponent),
            alpha: Double(rgb.alphaComponent * opacity)
        )
    }

    static func edge(_ style: MACaptionAppearanceTextEdgeStyle) -> Edge {
        switch style {
        case .raised: .raised
        case .depressed: .depressed
        case .uniform: .uniform
        case .dropShadow: .dropShadow
        default: .none
        }
    }

    static func cssFontFamily(_ family: String) -> String? {
        let trimmed = family.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed.hasPrefix(".") || trimmed == "System Font" {
            return nil
        }
        return trimmed
    }

    static func cssFontWeight(trait: Double, isSystemFont: Bool) -> Int {
        switch trait {
        case 0.5...: 800
        case 0.35...: 700
        case 0.2...: 600
        case 0.05...: 500
        case ..<(-0.3): 300
        default: isSystemFont ? 500 : 400
        }
    }

    var fontFamilyCSS: String {
        let fallback = "-apple-system, BlinkMacSystemFont, \"Helvetica Neue\", sans-serif"
        switch self.fontFamily {
        case .system:
            return fallback
        case let .generic(family):
            return "\(family), \(fallback)"
        case let .named(family):
            let escaped = family
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(escaped)\", \(fallback)"
        }
    }

    var textShadowCSS: String {
        let edgeColor = "rgba(0, 0, 0, 0.9)"
        switch self.edge {
        case .none:
            return "none"
        case .raised:
            return "-0.04em -0.04em 0.06em \(edgeColor)"
        case .depressed:
            return "0.04em 0.04em 0.06em \(edgeColor)"
        case .uniform:
            return [
                "-0.045em 0 0 \(edgeColor)",
                "0.045em 0 0 \(edgeColor)",
                "0 -0.045em 0 \(edgeColor)",
                "0 0.045em 0 \(edgeColor)",
                "-0.03em -0.03em 0 \(edgeColor)",
                "0.03em 0.03em 0 \(edgeColor)",
                "-0.03em 0.03em 0 \(edgeColor)",
                "0.03em -0.03em 0 \(edgeColor)",
            ].joined(separator: ", ")
        case .dropShadow:
            return "0 0.06em 0.14em \(edgeColor)"
        }
    }

    var sizeScale: Double {
        let scale = self.relativeSize.isFinite && self.relativeSize > 0 ? self.relativeSize : 1
        return (min(max(scale, 0.5), 3) * 100).rounded() / 100
    }

    var css: String {
        let windowPadding = self.windowColor.isVisible ? "0.2em 0.45em" : "0"
        let windowRadius = self.windowColor.isVisible ? max(self.windowCornerRadius, 0) : 0
        return """
        #movie_player {
            --kaset-caption-size: calc(clamp(12px, min(4.4vh, 2.5vw), 72px) * \(self.sizeScale));
        }
        #movie_player .caption-window.ytp-caption-window-bottom,
        #movie_player .caption-window.ytp-caption-window-top {
            left: 50% !important;
            right: auto !important;
            margin-left: 0 !important;
            width: max-content !important;
            max-width: 86% !important;
            height: auto !important;
            transform: translateX(-50%) !important;
            text-align: center !important;
        }
        #movie_player .caption-window {
            overflow: visible !important;
            box-sizing: border-box !important;
            background: \(self.windowColor.css) !important;
            border-radius: \(Int(windowRadius.rounded()))px !important;
            padding: \(windowPadding) !important;
            font-size: var(--kaset-caption-size) !important;
        }
        #movie_player .caption-window.ytp-caption-window-rollup {
            overflow: hidden !important;
            max-height: calc(var(--kaset-caption-size) * 2.9) !important;
            display: flex !important;
            flex-direction: column !important;
            justify-content: flex-end !important;
        }
        #movie_player .captions-text {
            line-height: 1.32 !important;
        }
        #movie_player .ytp-caption-segment {
            font-family: \(self.fontFamilyCSS) !important;
            font-size: var(--kaset-caption-size) !important;
            font-weight: \(self.fontWeight) !important;
            font-style: normal !important;
            letter-spacing: 0 !important;
            color: \(self.textColor.css) !important;
            fill: \(self.textColor.css) !important;
            background: \(self.backgroundColor.css) !important;
            text-shadow: \(self.textShadowCSS) !important;
            padding: 0.06em 0.32em !important;
            border-radius: 0.14em !important;
            -webkit-box-decoration-break: clone !important;
            box-decoration-break: clone !important;
            -webkit-font-smoothing: antialiased !important;
        }
        """
    }

    var injectionScript: String {
        let literal = WebPlaybackDocumentGeneration.javaScriptStringLiteral(self.css)
        return """
        (function() {
            const id = '\(Self.styleElementID)';
            let style = document.getElementById(id);
            if (!style) {
                style = document.createElement('style');
                style.id = id;
            }
            style.textContent = \(literal);
            const parent = document.head || document.documentElement;
            if (parent && style.parentNode !== parent) { parent.appendChild(style); }
        })();
        """
    }
}
