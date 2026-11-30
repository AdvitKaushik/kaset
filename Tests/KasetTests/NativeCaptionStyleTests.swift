import AppKit
import Foundation
import MediaAccessibility
import Testing
@testable import Kaset

@Suite("Native caption style", .tags(.model))
struct NativeCaptionStyleTests {
    @Test("Colors become clamped CSS rgba values")
    func colorCSS() {
        let color = NativeCaptionStyle.Color(red: 1.2, green: 0.5, blue: -0.1, alpha: 0.756)
        #expect(color.css == "rgba(255, 128, 0, 0.76)")
        #expect(!NativeCaptionStyle.Color.clear.isVisible)
        #expect(NativeCaptionStyle.Color.white.isVisible)
    }

    @Test("System colors convert to sRGB with the caption opacity")
    func cgColorConversion() {
        let color = NativeCaptionStyle.color(NSColor.white.cgColor, opacity: 0.5)
        #expect(color.css == "rgba(255, 255, 255, 0.5)")
    }

    @Test("System font names fall back to the system font stack")
    func systemFontFamily() {
        #expect(NativeCaptionStyle.cssFontFamily(".AppleSystemUIFont") == nil)
        #expect(NativeCaptionStyle.cssFontFamily("  ") == nil)
        #expect(NativeCaptionStyle.cssFontFamily("Menlo") == "Menlo")
        #expect(NativeCaptionStyle.standard.fontFamilyCSS.hasPrefix("-apple-system"))
    }

    @Test("Custom font families are quoted and escaped")
    func customFontFamily() {
        var style = NativeCaptionStyle.standard
        style.fontFamily = .named(#"My "Odd" Font\"#)
        #expect(style.fontFamilyCSS.hasPrefix(#""My \"Odd\" Font\\", -apple-system"#))
        style.fontFamily = .generic("ui-rounded")
        #expect(style.fontFamilyCSS.hasPrefix("ui-rounded, -apple-system"))
    }

    @Test("Font weight traits map to CSS weights")
    func fontWeights() {
        #expect(NativeCaptionStyle.cssFontWeight(trait: 0, isSystemFont: true) == 500)
        #expect(NativeCaptionStyle.cssFontWeight(trait: 0, isSystemFont: false) == 400)
        #expect(NativeCaptionStyle.cssFontWeight(trait: 0.23, isSystemFont: false) == 600)
        #expect(NativeCaptionStyle.cssFontWeight(trait: 0.4, isSystemFont: false) == 700)
        #expect(NativeCaptionStyle.cssFontWeight(trait: -0.4, isSystemFont: false) == 300)
    }

    @Test("Edge styles map from MediaAccessibility")
    func edgeMapping() {
        #expect(NativeCaptionStyle.edge(.none) == .none)
        #expect(NativeCaptionStyle.edge(.undefined) == .none)
        #expect(NativeCaptionStyle.edge(.raised) == .raised)
        #expect(NativeCaptionStyle.edge(.depressed) == .depressed)
        #expect(NativeCaptionStyle.edge(.uniform) == .uniform)
        #expect(NativeCaptionStyle.edge(.dropShadow) == .dropShadow)
    }

    @Test("Edge styles become text shadows")
    func textShadows() {
        var style = NativeCaptionStyle.standard
        #expect(style.textShadowCSS == "none")
        style.edge = .dropShadow
        #expect(style.textShadowCSS.contains("0.14em"))
        style.edge = .uniform
        #expect(style.textShadowCSS.components(separatedBy: "rgba").count - 1 == 8)
    }

    @Test("Relative size is clamped to a usable range")
    func sizeScale() {
        var style = NativeCaptionStyle.standard
        style.relativeSize = 1.25
        #expect(style.sizeScale == 1.25)
        style.relativeSize = 10
        #expect(style.sizeScale == 3)
        style.relativeSize = 0
        #expect(style.sizeScale == 1)
        style.relativeSize = .nan
        #expect(style.sizeScale == 1)
    }

    @Test("CSS overrides YouTube's caption segment styling")
    func cssContents() {
        var style = NativeCaptionStyle.standard
        style.windowColor = NativeCaptionStyle.Color(red: 0, green: 0, blue: 0, alpha: 0.5)
        style.windowCornerRadius = 6
        let css = style.css
        #expect(css.contains("#movie_player .ytp-caption-segment"))
        #expect(css.contains("color: rgba(255, 255, 255, 1.0) !important"))
        #expect(css.contains("background: rgba(0, 0, 0, 0.75) !important"))
        #expect(css.contains("border-radius: 6px !important"))
        #expect(css.contains("padding: 0.2em 0.45em !important"))
        #expect(css.contains("* 1.0)"))
        #expect(!css.contains("bottom:"))
    }

    @Test("Hidden caption windows get no padding or corner radius")
    func transparentWindow() {
        let css = NativeCaptionStyle.standard.css
        #expect(css.contains("border-radius: 0px !important"))
        #expect(css.contains("padding: 0 !important"))
    }

    @Test("Injection script embeds the CSS as a JavaScript string")
    func injectionScript() {
        let script = NativeCaptionStyle.standard.injectionScript
        #expect(script.contains("'\(NativeCaptionStyle.styleElementID)'"))
        #expect(script.contains("style.textContent = \""))
        #expect(script.contains(#"\n"#))
    }

    @Test("Custom preferences map onto the caption style")
    func customPreferences() {
        var preferences = SubtitleStylePreferences.default
        preferences.font = .serif
        preferences.weight = .bold
        preferences.edge = .outline
        preferences.size = 5
        preferences.textColor = NativeCaptionStyle.Color(red: 1, green: 1, blue: 0, alpha: 1)
        let style = preferences.captionStyle
        #expect(style.fontFamily == .generic("ui-serif"))
        #expect(style.fontWeight == 700)
        #expect(style.edge == .uniform)
        #expect(style.sizeScale == SubtitleStylePreferences.sizeRange.upperBound)
        #expect(!style.windowColor.isVisible)
        #expect(style.css.contains("color: rgba(255, 255, 0, 1.0) !important"))
    }

    @Test("Saved preferences round-trip and fall back field by field")
    func preferencesCoding() throws {
        var preferences = SubtitleStylePreferences.default
        preferences.font = .monospaced
        preferences.backgroundColor = NativeCaptionStyle.Color(red: 0.2, green: 0.3, blue: 0.4, alpha: 0.5)
        #expect(SubtitleStylePreferences.decode(preferences.encoded()) == preferences)

        let partial = try #require(#"{"font":"rounded","edge":"sparkles"}"#.data(using: .utf8))
        let decoded = SubtitleStylePreferences.decode(partial)
        #expect(decoded.font == .rounded)
        #expect(decoded.edge == SubtitleStylePreferences.default.edge)
        #expect(decoded.weight == SubtitleStylePreferences.default.weight)
        #expect(SubtitleStylePreferences.decode(Data("nonsense".utf8)) == .default)
        #expect(SubtitleStylePreferences.decode(nil) == .default)
    }

    @Test("Preview fonts follow the caption font family")
    func previewFontDesign() {
        #expect(NativeCaptionStyle.design(forGeneric: "ui-rounded") == .rounded)
        #expect(NativeCaptionStyle.design(forGeneric: "ui-serif") == .serif)
        #expect(NativeCaptionStyle.design(forGeneric: "ui-monospace") == .monospaced)
        var style = NativeCaptionStyle.standard
        style.fontWeight = 700
        #expect(style.previewWeight == .bold)
    }

    @Test("Current system style has usable values")
    func currentStyle() {
        let style = NativeCaptionStyle.current()
        #expect(style.sizeScale >= 0.5)
        #expect(style.sizeScale <= 3)
        #expect(style.textColor.isVisible)
        #expect((300 ... 800).contains(style.fontWeight))
    }
}
