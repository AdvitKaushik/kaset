import AppKit
import Testing
@testable import Kaset

@Suite("Brand accent", .tags(.model))
struct BrandAccentTests {
    @MainActor
    @Test("Accent is white in dark mode and black in light mode")
    func accentIsMonochrome() {
        #expect(Self.matches(PackageResourceLookup.brandAccentNSColor, in: .darkAqua, white: 1))
        #expect(Self.matches(PackageResourceLookup.brandAccentNSColor, in: .aqua, white: 0))
    }

    @MainActor
    @Test("Text on the accent uses the opposite color")
    func accentForegroundContrasts() {
        #expect(Self.matches(PackageResourceLookup.brandAccentForegroundNSColor, in: .darkAqua, white: 0))
        #expect(Self.matches(PackageResourceLookup.brandAccentForegroundNSColor, in: .aqua, white: 1))
    }

    @MainActor
    private static func matches(_ color: NSColor, in appearanceName: NSAppearance.Name, white: CGFloat) -> Bool {
        var components: [CGFloat] = []
        NSAppearance(named: appearanceName)?.performAsCurrentDrawingAppearance {
            guard let rgb = color.usingColorSpace(.sRGB) else { return }
            components = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent]
        }
        return components.count == 3 && components.allSatisfy { abs($0 - white) < 0.01 }
    }
}
