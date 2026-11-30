import Foundation
import Testing
@testable import Kaset

@Suite("YouTube inline controls visibility", .tags(.model))
struct YouTubeInlineControlsVisibilityTests {
    @Test("Controls hide during idle playback")
    func hideDuringIdlePlayback() {
        #expect(!Self.shouldShow())
    }

    @Test("Controls stay visible while paused")
    func visibleWhilePaused() {
        #expect(Self.shouldShow(isPlaying: false))
    }

    @Test("Recent pointer activity or an open control popup keeps the controls visible during playback")
    func interactionsKeepControlsVisible() {
        #expect(Self.shouldShow(isRecentlyActive: true))
        #expect(Self.shouldShow(isControlPopupOpen: true))
    }

    @Test("Controls hide after five seconds without pointer movement")
    func idleDelayIsFiveSeconds() {
        #expect(YouTubeInlineControlsVisibility.idleDelay == .seconds(5))
    }

    @Test("VoiceOver or Tabbing with Keyboard Navigation keeps the controls reachable during playback")
    func assistiveNavigationKeepsControlsVisible() {
        #expect(Self.shouldShow(isAssistiveNavigationActive: true))
    }

    @Test("Captions lift clear of the on-video controls only while they show")
    func captionLiftFollowsControls() {
        #expect(YouTubeInlineControlsVisibility.captionLift(controlsVisible: false) == 0)
        #expect(YouTubeInlineControlsVisibility.captionLift(controlsVisible: true) == YouTubeInlineControlsVisibility.captionLift)
        #expect(YouTubeInlineControlsVisibility.captionLift > 52 + 8)
    }

    @Test("Caption lift script sets the page variable in whole pixels")
    func captionLiftScriptSetsVariable() {
        #expect(YouTubeWatchWebView.captionLiftScript(points: 68).contains("'--kaset-caption-lift', '68px'"))
        #expect(YouTubeWatchWebView.captionLiftScript(points: -10).contains("'0px'"))
        #expect(YouTubeWatchWebView.captionLiftScript(points: .nan).contains("'0px'"))
        #expect(YouTubeWatchWebView.captionLiftScript(points: 67.6).contains("'68px'"))
    }

    @MainActor
    @Test("Bottom captions use the lift variable and animate with the controls")
    func extractionCaptionsUseLift() {
        let script = YouTubeWatchWebView.extractionScript
        #expect(script.contains("bottom: max(4%, var(--kaset-caption-lift, 0px)) !important;"))
        #expect(script.contains("transition: bottom 0.18s ease-in-out !important;"))
    }

    private static func shouldShow(
        isPlaying: Bool = true,
        isRecentlyActive: Bool = false,
        isControlPopupOpen: Bool = false,
        isAssistiveNavigationActive: Bool = false
    ) -> Bool {
        YouTubeInlineControlsVisibility.shouldShow(
            isPlaying: isPlaying,
            isRecentlyActive: isRecentlyActive,
            isControlPopupOpen: isControlPopupOpen,
            isAssistiveNavigationActive: isAssistiveNavigationActive
        )
    }
}
