# ADR-0053: Move Pure Parsing Logic into a Rust Core

## Status

Accepted

## Context

Playback is a SwiftUI app built on Apple frameworks: WebKit for DRM playback, App Intents for Siri and Shortcuts, and Foundation Models for Apple Intelligence. None of these have Rust equivalents, so the app shell stays in Swift. The goal is to move logic that does not touch Apple frameworks, starting with response and text parsers, into Rust, one piece at a time, without breaking the app at any step.

## Decision

### Layout

- The crate lives in `rust/playback-core` and builds a static library, `libplayback_core.a`.
- `Scripts/build-rust-core.sh` builds it for each architecture in `ARCHES` (default: the host), merges the slices with `lipo`, and packages the result with its C header and module map as `rust/build/PlaybackCoreFFI.xcframework`.
- `Package.swift` declares that XCFramework as the `PlaybackCoreFFI` binary target, and the `Kaset` target depends on it. `Scripts/build-app.sh` builds the Rust core for the same architectures before building the app, and CI builds it before any `swift build`, `swift test` or `swift run`.

### Boundary

- Each Rust export takes UTF-8 bytes and returns a `PlaybackBuffer`, a heap buffer that Swift must release with `playback_buffer_free`. An empty buffer means "no result".
- Results use a small little-endian encoding: 64-bit integers, 64-bit counts and byte lengths, length-prefixed UTF-8 strings, and one-byte flags for optional values. `PlaybackCoreReader` in Swift bounds-checks every read, and a result that does not decode exactly is treated as no result.
- Rust exports catch panics so they never unwind into Swift. Arithmetic on untrusted input saturates instead of overflowing.
- Swift keeps its public types and function signatures, so callers and existing Swift tests do not change when a parser moves to Rust. The Swift tests run against the Rust implementation, and the crate carries its own Rust tests.

### Dependencies

- The crate has no third-party dependencies. The LRC lyrics parser, the first piece moved, scans text by hand instead of using a regex crate.
- JSON response parsers will need a JSON library such as `serde_json`, and possibly UniFFI to generate bindings. Each of those is a third-party dependency and needs approval before it is added.

## Consequences

- Building from a clean checkout needs a Rust toolchain, and universal builds need both the `aarch64-apple-darwin` and `x86_64-apple-darwin` targets. `swift build` fails until `Scripts/build-rust-core.sh` has run once.
- Every migrated parser needs a matching encoder in Rust and decoder in Swift. If the number of migrated types grows, generated bindings become worth the dependency.
- `LRCParser` is the first migrated parser. Its behavior matches the previous Swift implementation, except that inputs that overflowed 64-bit arithmetic, which used to crash, now clamp instead.
