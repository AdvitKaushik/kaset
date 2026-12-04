import Foundation
import SwiftUI

enum YouTubeVideoDescriptionText {
    static let seekScheme = "playback-seek"

    private static let timestampPattern = try? NSRegularExpression(
        pattern: #"(?<![\w:.])(?:\d{1,2}:)?\d{1,2}:\d{2}(?![\w:])"#
    )

    static func attributed(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        let fullRange = NSRange(text.startIndex..., in: text)
        var linkedRanges: [Range<String.Index>] = []

        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            for match in detector.matches(in: text, range: fullRange) {
                guard let url = match.url,
                      let range = Range(match.range, in: text),
                      let attributedRange = Range(range, in: result)
                else { continue }
                result[attributedRange].link = url
                linkedRanges.append(range)
            }
        }

        for match in self.timestampPattern?.matches(in: text, range: fullRange) ?? [] {
            guard let range = Range(match.range, in: text),
                  !linkedRanges.contains(where: { $0.overlaps(range) }),
                  let seconds = self.seconds(fromTimestamp: String(text[range])),
                  let url = URL(string: "\(self.seekScheme)://\(seconds)"),
                  let attributedRange = Range(range, in: result)
            else { continue }
            result[attributedRange].link = url
        }
        return result
    }

    static func seconds(fromTimestamp text: String) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard (2 ... 3).contains(parts.count) else { return nil }
        let values = parts.compactMap { Int($0) }
        guard values.count == parts.count else { return nil }
        for value in values.dropFirst() where value >= 60 {
            return nil
        }
        return values.reduce(0) { $0 * 60 + $1 }
    }

    static func seekSeconds(from url: URL) -> Int? {
        guard url.scheme == self.seekScheme, let host = url.host else { return nil }
        return Int(host)
    }

    static func isLong(_ text: String) -> Bool {
        text.count > 260 || text.filter(\.isNewline).count >= 3
    }
}

struct YouTubeVideoDescriptionView: View {
    let text: String
    let onSeek: (Int) -> Void

    @State private var isExpanded = false
    @State private var attributed = AttributedString()

    private static let linkColor = Color(red: 0.24, green: 0.65, blue: 1.0)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(self.attributed)
                .font(.system(size: 13))
                .lineSpacing(2)
                .lineLimit(self.isExpanded ? nil : 3)
                .textSelection(.enabled)
                .tint(Self.linkColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.openURL, OpenURLAction { url in
                    if let seconds = YouTubeVideoDescriptionText.seekSeconds(from: url) {
                        self.onSeek(seconds)
                        return .handled
                    }
                    return .systemAction
                })

            if YouTubeVideoDescriptionText.isLong(self.text) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.isExpanded.toggle()
                    }
                } label: {
                    Text(self.isExpanded ? String(localized: "Show less") : String(localized: "Show more"))
                        .font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onChange(of: self.text, initial: true) { _, text in
            self.attributed = YouTubeVideoDescriptionText.attributed(text)
            self.isExpanded = false
        }
    }
}
