import Foundation
import PlaybackCoreFFI

enum LRCParser {
    static func parse(_ raw: String) -> SyncedLyrics? {
        PlaybackCore.call({ playback_lrc_parse($0, $1) }, with: raw, decode: Self.decode)
    }

    private static func decode(_ reader: inout PlaybackCoreReader) -> SyncedLyrics? {
        guard let lineCount = reader.readCount(), lineCount > 0 else { return nil }
        var lines: [SyncedLyricLine] = []
        lines.reserveCapacity(lineCount)
        for _ in 0 ..< lineCount {
            guard let timeInMs = reader.readInt(),
                  let duration = reader.readInt(),
                  let text = reader.readString(),
                  let hasWords = reader.readFlag()
            else { return nil }
            var words: [TimedWord]?
            if hasWords {
                guard let decoded = Self.decodeWords(&reader) else { return nil }
                words = decoded
            }
            lines.append(SyncedLyricLine(timeInMs: timeInMs, duration: duration, text: text, words: words))
        }
        return SyncedLyrics(lines: lines, source: "Parsed")
    }

    private static func decodeWords(_ reader: inout PlaybackCoreReader) -> [TimedWord]? {
        guard let wordCount = reader.readCount() else { return nil }
        var words: [TimedWord] = []
        words.reserveCapacity(wordCount)
        for _ in 0 ..< wordCount {
            guard let timeInMs = reader.readInt(), let word = reader.readString() else { return nil }
            words.append(TimedWord(timeInMs: timeInMs, word: word))
        }
        return words
    }
}
