import Foundation
import Testing
@testable import Kaset

@Suite("YouTube video description", .tags(.model))
struct YouTubeVideoDescriptionTests {
    private static func links(in text: String) -> [(text: String, url: URL)] {
        let attributed = YouTubeVideoDescriptionText.attributed(text)
        return attributed.runs.compactMap { run in
            guard let url = run.link else { return nil }
            return (String(attributed[run.range].characters), url)
        }
    }

    @Test("Web addresses become links")
    func detectsLinks() throws {
        let links = Self.links(in: "Merch: https://example.com/shop and more")
        let link = try #require(links.first)
        #expect(links.count == 1)
        #expect(link.text == "https://example.com/shop")
        #expect(link.url.absoluteString == "https://example.com/shop")
    }

    @Test("Timestamps become seek links")
    func detectsTimestamps() {
        let links = Self.links(in: "0:00 Intro\n1:11 The dots\n1:02:03 Finale")
        #expect(links.map(\.text) == ["0:00", "1:11", "1:02:03"])
        #expect(links.compactMap { YouTubeVideoDescriptionText.seekSeconds(from: $0.url) } == [0, 71, 3723])
    }

    @Test("Times inside words, ratios and links are not treated as timestamps")
    func ignoresNonTimestamps() {
        #expect(Self.links(in: "Opens at 10:30am, ratio 16:9:4, v1.2:30").isEmpty)
        let links = Self.links(in: "See https://example.com/watch?t=1:30 now")
        #expect(links.count == 1)
        #expect(YouTubeVideoDescriptionText.seekSeconds(from: links[0].url) == nil)
    }

    @Test("Timestamp parsing rejects out-of-range parts")
    func parsesTimestamps() {
        #expect(YouTubeVideoDescriptionText.seconds(fromTimestamp: "4:05") == 245)
        #expect(YouTubeVideoDescriptionText.seconds(fromTimestamp: "1:00:00") == 3600)
        #expect(YouTubeVideoDescriptionText.seconds(fromTimestamp: "4:75") == nil)
        #expect(YouTubeVideoDescriptionText.seconds(fromTimestamp: "1:2:3:4") == nil)
        #expect(YouTubeVideoDescriptionText.seconds(fromTimestamp: "a:05") == nil)
    }

    @Test("Only seek links resolve to a time")
    func seekLinks() throws {
        let seek = try #require(URL(string: "playback-seek://42"))
        let web = try #require(URL(string: "https://example.com/42"))
        #expect(YouTubeVideoDescriptionText.seekSeconds(from: seek) == 42)
        #expect(YouTubeVideoDescriptionText.seekSeconds(from: web) == nil)
    }

    @Test("Long or multi-paragraph descriptions collapse")
    func collapsesLongDescriptions() {
        #expect(!YouTubeVideoDescriptionText.isLong("Short description."))
        #expect(YouTubeVideoDescriptionText.isLong(String(repeating: "word ", count: 80)))
        #expect(YouTubeVideoDescriptionText.isLong("a\nb\nc\nd"))
    }
}
