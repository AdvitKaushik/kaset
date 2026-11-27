import AppKit
import Foundation
import Testing
@testable import Kaset

@Suite("YouTube watch layout", .tags(.model))
struct YouTubeWatchLayoutTests {
    @Test("Narrow windows stack related videos under the player")
    func narrowWindowUsesSingleColumn() {
        let layout = YouTubeWatchLayout.resolve(viewport: CGSize(width: 880, height: 708))

        #expect(!layout.isTwoColumn)
        #expect(layout.relatedWidth == 0)
        #expect(layout.playerWidth == 832)
    }

    @Test("Wide windows put related videos beside the player")
    func wideWindowUsesTwoColumns() {
        let layout = YouTubeWatchLayout.resolve(viewport: CGSize(width: 1700, height: 1200))

        #expect(layout.isTwoColumn)
        #expect(layout.relatedWidth == YouTubeWatchLayout.maximumRelatedWidth)
        let expectedWidth: CGFloat = 1700 - 48 - 24 - 402
        #expect(layout.playerWidth == expectedWidth)
    }

    @Test("The player shrinks so it fits the window height with room for the title")
    func playerFitsViewportHeight() {
        let viewport = CGSize(width: 1920, height: 930)
        let layout = YouTubeWatchLayout.resolve(viewport: viewport)

        #expect(layout.isTwoColumn)
        #expect(layout.playerHeight <= viewport.height - YouTubeWatchLayout.topPadding - YouTubeWatchLayout.spaceBelowPlayer)
        let unconstrainedWidth: CGFloat = 1920 - 48 - 24 - 402
        #expect(layout.playerWidth < unconstrainedWidth)
    }

    @Test("Very short windows keep a usable minimum player width")
    func shortWindowKeepsMinimumWidth() {
        let layout = YouTubeWatchLayout.resolve(viewport: CGSize(width: 900, height: 200))

        #expect(layout.playerWidth == YouTubeWatchLayout.minimumPlayerWidth)
    }

    @Test("The minimum width never overflows a narrow column")
    func minimumWidthNeverOverflows() {
        let layout = YouTubeWatchLayout.resolve(viewport: CGSize(width: 400, height: 200))

        let expectedWidth: CGFloat = 400 - 48
        #expect(layout.playerWidth == expectedWidth)
    }

    @Test("The player keeps a 16:9 shape")
    func playerKeepsAspectRatio() {
        let layout = YouTubeWatchLayout.resolve(viewport: CGSize(width: 1280, height: 900))

        #expect(abs(layout.playerWidth / layout.playerHeight - 16 / 9) < 0.01)
    }

    @Test("Content is centered on whole points", arguments: [
        CGSize(width: 1921, height: 931),
        CGSize(width: 1700, height: 1200),
        CGSize(width: 881, height: 708),
        CGSize(width: 1003, height: 515),
    ])
    func contentIsCenteredOnWholePoints(viewport: CGSize) {
        let layout = YouTubeWatchLayout.resolve(viewport: viewport)
        let trailingInset = viewport.width - layout.leadingInset - layout.contentWidth

        #expect(layout.leadingInset == layout.leadingInset.rounded())
        #expect(layout.leadingInset >= YouTubeWatchLayout.horizontalPadding)
        #expect(trailingInset >= YouTubeWatchLayout.horizontalPadding)
        #expect(abs(layout.leadingInset - trailingInset) <= 1)
    }
}

@MainActor
@Suite("YouTube watch surface pixel alignment", .tags(.model))
struct YouTubeWatchSurfaceAlignmentTests {
    @Test("Without a window the web view frame is still on whole points")
    func detachedFrameIsIntegral() {
        let container = YouTubeWatchContainerView(frame: NSRect(x: 0, y: 0, width: 640, height: 360))

        #expect(container.pixelAlignedSurfaceFrame == NSRect(x: -2, y: -2, width: 644, height: 364))
    }

    @Test("In a window the web view frame lands on whole backing pixels", arguments: [
        NSPoint(x: 0, y: 0),
        NSPoint(x: 10.5, y: 20.25),
        NSPoint(x: 220.5, y: 52),
    ])
    func windowFrameIsBackingAligned(origin: NSPoint) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
            styleMask: [.titled],
            backing: .buffered,
            defer: true
        )
        window.isReleasedWhenClosed = false
        let container = YouTubeWatchContainerView(frame: NSRect(origin: origin, size: NSSize(width: 832, height: 468)))
        window.contentView?.addSubview(container)

        let frameInWindow = container.convert(container.pixelAlignedSurfaceFrame, to: nil)
        let scale = window.backingScaleFactor
        for edge in [frameInWindow.minX, frameInWindow.minY, frameInWindow.maxX, frameInWindow.maxY] {
            #expect(abs(edge * scale - (edge * scale).rounded()) < 0.001)
        }
        #expect(container.pixelAlignedSurfaceFrame.contains(container.bounds))
    }
}
