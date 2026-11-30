import Foundation
import PlaybackCoreFFI

enum PlaybackCore {
    static func call<Value>(
        _ function: (UnsafePointer<UInt8>?, Int) -> PlaybackBuffer,
        with input: String,
        decode: (inout PlaybackCoreReader) -> Value?
    ) -> Value? {
        var input = input
        let buffer = input.withUTF8 { utf8 in
            function(utf8.baseAddress, utf8.count)
        }
        defer { playback_buffer_free(buffer) }
        guard let data = buffer.data, buffer.len > 0 else { return nil }
        var reader = PlaybackCoreReader(UnsafeRawBufferPointer(start: data, count: buffer.len))
        guard let value = decode(&reader), reader.isAtEnd else { return nil }
        return value
    }
}

struct PlaybackCoreReader {
    private let bytes: UnsafeRawBufferPointer
    private var offset = 0

    init(_ bytes: UnsafeRawBufferPointer) {
        self.bytes = bytes
    }

    var isAtEnd: Bool {
        self.offset == self.bytes.count
    }

    mutating func readFlag() -> Bool? {
        guard self.offset < self.bytes.count else { return nil }
        let value = self.bytes[self.offset]
        self.offset += 1
        switch value {
        case 0: return false
        case 1: return true
        default: return nil
        }
    }

    mutating func readInt() -> Int? {
        guard self.offset + 8 <= self.bytes.count else { return nil }
        let value = Int64(littleEndian: self.bytes.loadUnaligned(fromByteOffset: self.offset, as: Int64.self))
        self.offset += 8
        return Int(exactly: value)
    }

    mutating func readCount() -> Int? {
        guard self.offset + 8 <= self.bytes.count else { return nil }
        let value = UInt64(littleEndian: self.bytes.loadUnaligned(fromByteOffset: self.offset, as: UInt64.self))
        self.offset += 8
        guard value <= UInt64(self.bytes.count - self.offset) else { return nil }
        return Int(value)
    }

    mutating func readString() -> String? {
        guard let length = self.readCount() else { return nil }
        let slice = UnsafeRawBufferPointer(rebasing: self.bytes[self.offset ..< self.offset + length])
        self.offset += length
        return String(decoding: slice, as: UTF8.self)
    }
}
