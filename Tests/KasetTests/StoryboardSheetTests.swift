import Foundation
import Testing
@testable import Kaset

@Suite(.tags(.parser))
struct StoryboardSheetTests {
    private static let validSpec =
        "https://i.ytimg.com/sb/VIDEOID/storyboard3_L$L/$N.jpg?sqp=TOKEN" +
        "|48#27#100#10#10#0#default#PLACEHOLDERSIGH" +
        "|80#45#100#10#10#5000#M$M#PLACEHOLDERSIGH2"

    @Test("Parses a valid spec into an https ytimg sheet URL")
    func parsesValidSpec() throws {
        let sheet = try #require(StoryboardSheet(spec: Self.validSpec))
        #expect(sheet.sheetURLs.count == 1)
        let url = try #require(sheet.sheetURLs.first)
        #expect(url.scheme == "https")
        #expect(url.host == "i.ytimg.com")
        #expect(url.absoluteString.contains("storyboard3_L0/default.jpg"))
        #expect(url.absoluteString.contains("sigh=PLACEHOLDERSIGH"))
        #expect(!url.absoluteString.contains("$"))
    }

    @Test("sheetCount rounds up when frameCount is not a grid multiple")
    func sheetCountRoundsUp() throws {
        let spec = "https://i.ytimg.com/sb/V/storyboard3_L$L/$N.jpg?sqp=T" +
            "|48#27#60#5#5#0#default#SIGH"
        let sheet = try #require(StoryboardSheet(spec: spec))
        #expect(sheet.sheetURLs.count == 3)
    }

    @Test("cellRects caps the last sheet to the remaining real frames")
    func cellRectsCapsLastSheet() throws {
        let spec = "https://i.ytimg.com/sb/V/storyboard3_L$L/$N.jpg?sqp=T" +
            "|48#27#60#5#5#0#default#SIGH"
        let sheet = try #require(StoryboardSheet(spec: spec))
        let firstSheet = sheet.cellRects(forSheetAt: 0, pixelWidth: 250, height: 250)
        #expect(firstSheet.count == 25)
        let lastSheet = sheet.cellRects(forSheetAt: 2, pixelWidth: 250, height: 250)
        #expect(lastSheet.count == 10)
    }

    @Test("cellRects returns nothing for a sheet index past the frame count")
    func cellRectsEmptyPastEnd() throws {
        let sheet = try #require(StoryboardSheet(spec: Self.validSpec))
        #expect(sheet.cellRects(forSheetAt: 99, pixelWidth: 100, height: 100).isEmpty)
    }

    @Test("cellRects returns nothing when the sheet is too small to subdivide")
    func cellRectsEmptyForTinySheet() throws {
        let sheet = try #require(StoryboardSheet(spec: Self.validSpec))
        #expect(sheet.cellRects(forSheetAt: 0, pixelWidth: 4, height: 4).isEmpty)
    }

    @Test(
        "Rejects specs whose base resolves to a non-ytimg or non-https host",
        arguments: [
            "http://127.0.0.1/sb/V/storyboard3_L$L/$N.jpg?sqp=T|48#27#100#10#10#0#default#SIGH",
            "https://evil.example.com/sb/V/$N.jpg?sqp=T|48#27#100#10#10#0#default#SIGH",
            "http://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#10#10#0#default#SIGH",
            "https://notytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#10#10#0#default#SIGH",
        ]
    )
    func rejectsDisallowedHosts(spec: String) {
        #expect(StoryboardSheet(spec: spec) == nil)
    }

    @Test("Accepts subdomains of ytimg.com over https")
    func acceptsYtimgSubdomain() throws {
        let spec = "https://i9.ytimg.com/sb/V/storyboard3_L$L/$N.jpg?sqp=T" +
            "|48#27#100#10#10#0#default#SIGH"
        let sheet = try #require(StoryboardSheet(spec: spec))
        #expect(sheet.sheetURLs.first?.host == "i9.ytimg.com")
    }

    @Test("Rejects an empty or single-field spec")
    func rejectsMalformedSpec() {
        #expect(StoryboardSheet(spec: "") == nil)
        #expect(StoryboardSheet(spec: "https://i.ytimg.com/sb/V/$N.jpg") == nil)
    }

    @Test("Rejects a level whose field list is too short")
    func rejectsShortFieldList() {
        let spec = "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#10#10"
        #expect(StoryboardSheet(spec: spec) == nil)
    }

    @Test(
        "Rejects non-positive or non-numeric grid/frame values",
        arguments: [
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#0#10#0#default#S",
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#10#0#0#default#S",
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#0#10#10#0#default#S",
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#abc#10#10#0#default#S",
        ]
    )
    func rejectsInvalidDimensions(spec: String) {
        #expect(StoryboardSheet(spec: spec) == nil)
    }

    @Test(
        "Rejects oversized grid/frame values that exceed the security caps",
        arguments: [
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#9999#10#0#default#S",
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#100#10#9999#0#default#S",
            "https://i.ytimg.com/sb/V/$N.jpg?sqp=T|48#27#999999999#10#10#0#default#S",
        ]
    )
    func rejectsOversizedDimensions(spec: String) {
        #expect(StoryboardSheet(spec: spec) == nil)
    }
}

@Suite(.tags(.model))
struct AmbientBackdropStyleTests {
    @Test("userSelectableCases excludes off and lists the three visible styles")
    func userSelectableExcludesOff() {
        let cases = AmbientBackdropStyle.userSelectableCases
        #expect(!cases.contains(.off))
        #expect(cases == [.soft, .glow, .live])
    }

    @Test("rawValues round-trip for every case")
    func rawValuesRoundTrip() {
        for style in AmbientBackdropStyle.allCases {
            #expect(AmbientBackdropStyle(rawValue: style.rawValue) == style)
        }
    }

    @Test("Identifiers are unique")
    func identifiersUnique() {
        let ids = AmbientBackdropStyle.allCases.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("Display names are non-empty for every case")
    func displayNamesNonEmpty() {
        for style in AmbientBackdropStyle.allCases {
            #expect(!style.displayName.isEmpty)
        }
    }

    @Test("Default ambient style favors the steady low-energy glow")
    func defaultAmbientStyleIsSteady() {
        #expect(SettingsManager.defaultAmbientBackdropStyle == .soft)
    }

    @Test("Resolved ambient style only reflects stored user preference")
    func resolvedAmbientStyleReflectsStoredPreference() {
        #expect(SettingsManager.resolveAmbientStyle(
            enabled: false,
            preferredStyle: .live
        ) == .off)
        #expect(SettingsManager.resolveAmbientStyle(
            enabled: true,
            preferredStyle: .live
        ) == .live)
        #expect(SettingsManager.resolveAmbientStyle(
            enabled: true,
            preferredStyle: .glow
        ) == .glow)
    }

    @Test("Ambient rendering downgrades live for Reduce Motion or Low Power Mode")
    func ambientRenderingDowngradesLiveForEnergyAndAccessibility() {
        #expect(AmbientVideoBackdrop.effectiveStyle(
            requestedStyle: .live,
            reduceMotion: true,
            lowPowerModeEnabled: false
        ) == .soft)
        #expect(AmbientVideoBackdrop.effectiveStyle(
            requestedStyle: .live,
            reduceMotion: false,
            lowPowerModeEnabled: true
        ) == .soft)
        #expect(AmbientVideoBackdrop.effectiveStyle(
            requestedStyle: .glow,
            reduceMotion: true,
            lowPowerModeEnabled: false
        ) == .glow)
    }

    @Test("Live glow picks the storyboard frame for the playback position")
    func liveGlowFrameIndexFollowsPlayback() {
        #expect(AmbientVideoBackdrop.frameIndex(fraction: 0, frameCount: 100) == 0)
        #expect(AmbientVideoBackdrop.frameIndex(fraction: 0.5, frameCount: 100) == 50)
        #expect(AmbientVideoBackdrop.frameIndex(fraction: 1, frameCount: 100) == 99)
        #expect(AmbientVideoBackdrop.frameIndex(fraction: nil, frameCount: 100) == 0)
        #expect(AmbientVideoBackdrop.frameIndex(fraction: 1.4, frameCount: 3) == 2)
        #expect(AmbientVideoBackdrop.frameIndex(fraction: 0.5, frameCount: 0) == nil)
    }

    @Test("Letterboxed thumbnails are cropped to 16:9 before glowing")
    func letterboxedThumbnailsAreCroppedToWidescreen() {
        #expect(AmbientVideoBackdrop.widescreenCropRect(width: 120, height: 90) == CGRect(x: 0, y: 11, width: 120, height: 67))
        #expect(AmbientVideoBackdrop.widescreenCropRect(width: 320, height: 180) == CGRect(x: 0, y: 0, width: 320, height: 180))
        #expect(AmbientVideoBackdrop.widescreenCropRect(width: 0, height: 0) == .zero)
    }

    @Test("Glow is dimmer for Soft and hidden when off")
    func glowOpacityFollowsStyle() {
        #expect(AmbientVideoBackdrop.glowOpacity(for: .off) == 0)
        #expect(AmbientVideoBackdrop.glowOpacity(for: .soft) < AmbientVideoBackdrop.glowOpacity(for: .glow))
        #expect(AmbientVideoBackdrop.glowOpacity(for: .live) == AmbientVideoBackdrop.glowOpacity(for: .glow))
    }
}
