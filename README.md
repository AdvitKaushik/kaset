<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/playback-icon-dark.png">
    <img src="docs/playback-icon.png" alt="Playback app icon" width="128" height="128">
  </picture>
</p>

<h1 align="center">Playback</h1>

<p align="center">A native macOS app for YouTube Music and YouTube, built with Swift and SwiftUI.</p>

<p align="center">
  <a href="https://github.com/AdvitKaushik/playback/releases/latest"><strong>Download the latest release</strong></a>
</p>

Playback is a customized build of [Kaset](https://github.com/sozercan/kaset). It keeps everything Kaset does and adds a YouTube-style watch page, a black-and-white look, and its own releases and updates.

## What's New in Playback

### YouTube watch page

- 🎬 **YouTube-style layout** — The video, title and comments sit on the left with related videos in a column on the right. The video resizes to fit the window, so it never runs off the screen, and narrow windows stack related videos above the comments.
- 🎛️ **Controls on the video** — Playback controls sit on the video itself instead of in a bar at the bottom of the window. While a video plays, they hide along with the pointer once it has been still for 5 seconds, in the main window, the pop-out player and full screen. Turn this off in Settings → YouTube → Show Controls on Video.
- 🌌 **Ambient glow** — The watch page is black, with a soft glow drawn from the video spilling out around the player. Choose Soft, Glow, or Live, which follows the video as it plays, in Settings → YouTube.
- 🔤 **Subtitle styles** — Subtitles match your Mac's caption style from System Settings → Accessibility → Captions, or pick your own font, weight, size, colors and text edge in Settings → YouTube → Subtitles, with a live preview.
- 💬 **Captions that make room** — Subtitles slide up above the controls while they're showing, and back down when they fade, in the main window, the pop-out player, and full screen.
- 🔍 **Sharper video** — Fixes soft, slightly blurry video on non-Retina (1×) displays.

### Look and feel

- ▶️ **New app icon** — A black-and-white Liquid Glass play button. Pick Light or Dark in Settings → General → App Icon; the loading screen and What's New window use it too.
- ⚫️ **Monochrome interface** — The pink accent is replaced with white in dark mode and black in light mode, with on/off controls dimmed when off so their state stays clear.
- 🎚️ **Controls menu** — The menu bar's player menu is called Controls, next to the Playback app menu.

### Releases and updates

- 💿 **Disk image installer** — Each release ships as a DMG: open it and drag Playback into Applications.
- 🔄 **Updates from this repository** — Playback checks this repository for new releases and offers to install them. Updates are signed with this repository's own key, so it never switches to the official Kaset app.
- 📰 **Release notes in the app** — The What's New window shows this repository's release notes.

## Features

Everything from Kaset is included.

### Music & Video

- 🎵 **Native macOS Experience** — Apple Music-style UI with Liquid Glass player bars, clean sidebar navigation, and a source toggle for Music ↔ YouTube
- 🎧 **YouTube Music Support** — Full playback of DRM-protected YouTube Music content via your existing Premium subscription
- ▶️ **[YouTube Support](docs/youtube.md)** — Browse YouTube recommendations, search, subscriptions, Shorts, Watch Later, history, comments, and video playback with native controls, captions, quality selection, a pop-out player, and full screen

### Listening

- 🎚️ **Equalizer** — System-wide 6-band parametric EQ with Spotify-style presets, applied to WebKit playback output
- 📜 **Lyrics** — View plain and synced lyrics with line-by-line highlighting when timing data is available, plus AI-powered explanations and mood analysis on macOS 26+
- 📃 **Queue Management** — View, reorder, shuffle, and clear your playback queue
- 🔀 **Smart Shuffle** — Blends suggested tracks into the queue based on what you're playing, with cadence and look-ahead configurable in Settings
- 🔊 **Background Audio** — Music keeps playing when the window is closed and stops when you quit
- 🎶 **Track Notifications** — Get notified when a new track starts playing

### Library & Discovery

- 📚 **Library Access** — Browse playlists, liked songs, and subscribed podcasts; create playlists, add songs to playlists, and delete your own playlists
- 🧭 **Explore** — Discover new releases, charts, and moods & genres
- 🎙️ **Podcasts** — Browse and listen to podcasts with episode progress tracking
- 🔍 **Search** — Find songs, albums, artists, playlists, and podcasts
- 🕓 **History** — Revisit recently played tracks

### macOS Integration

- 🎛️ **System Integration** — Now Playing in Control Center, media key support, and Dock menu controls
- ✨ **Apple Intelligence** — On-device AI for natural language commands, lyrics explanations, and playlist refinement on macOS 26+
- ⌨️ **[Keyboard Shortcuts](docs/keyboard-shortcuts.md)** — Full keyboard control for playback, navigation, and more
- 📳 **Haptic Feedback** — Tactile feedback on Force Touch trackpads for player controls and navigation
- 📣 **Share** — Share songs, playlists, albums, and artists via the native macOS share sheet
- 🌍 **Localized** — UI available in 18 languages (Arabic, Chinese (Simplified), Chinese (Traditional), Dutch, English, French, German, Indonesian, Italian, Japanese, Korean, Polish, Portuguese, Russian, Spanish, Swedish, Turkish, Ukrainian); change it in Settings → General → Language

### Automation & Extensibility

- 🧩 **[Extensions](docs/extensions.md)** — Load WebKit Web Extensions, including [uBlock Origin Lite](https://github.com/uBlockOrigin/uBOL-home) and [SponsorBlock](https://github.com/ajayyy/SponsorBlock)
- 🔗 **[URL Scheme](docs/url-scheme.md)** — Open songs directly with `kaset://play?v=VIDEO_ID`; app-targeted YouTube watch and `youtu.be` links play in YouTube mode
- ⚡️ **[Shortcuts, Siri & Spotlight](docs/shortcuts.md)** — Native actions to play music, playlists, and albums, control playback, and rate songs; Siri phrases; Library playlists and albums in Spotlight
- 🤖 **[AppleScript Support](docs/applescript.md)** — Automate playback with `tell application "Playback"` from scripts, Raycast, Alfred, and Shortcuts

## Requirements

- macOS 15.4 or later, on an Apple silicon or Intel Mac
- Apple Intelligence features require macOS 26.0 or later
- A [Google](https://accounts.google.com) account for YouTube Music and YouTube personalization

## Installation

### Download

1. Go to the [latest release](https://github.com/AdvitKaushik/playback/releases/latest) page.
2. Under **Assets**, download the file whose name ends in `.dmg`.
3. Open the downloaded `.dmg` file from your **Downloads** folder.
4. In the window that appears, drag the **Playback** icon onto the **Applications** folder.
5. Open **Playback** from your **Applications** folder.

### Opening Playback for the First Time

Playback isn't notarized by Apple, so the first time you open it, macOS shows a warning that the app can't be verified. This is expected. Use **one** of the options below to allow it. You only need to do this once.

**Option 1: System Settings (no Terminal needed)**

1. Try to open Playback once, then close the warning by clicking **Done**.
2. Open **System Settings** and go to **Privacy & Security**.
3. Scroll down to the **Security** section and click **Open Anyway** next to Playback.
4. Click **Open Anyway** again in the pop-up, then enter your password or use Touch ID.

**Option 2: Terminal**

1. Open **Terminal**: press `⌘ Space`, type `Terminal`, and press Return.
2. Copy the command below, paste it into the Terminal window, and press Return:

   ```bash
   xattr -dr com.apple.quarantine /Applications/Playback.app
   ```

3. Open Playback from your **Applications** folder as usual.

### Updates

Playback checks this repository for updates once a day and offers to install new versions. To check right away, choose **Playback → Check for Updates…** from the menu bar. Your sign-in and settings carry over between versions.

### Notes

- Playback is a development build of Kaset (bundle ID `com.sertacozercan.Kaset.debug`). It keeps its own sign-in and settings, separate from the official Kaset app, so you can run both.
- Development builds store your sign-in cookies in Playback's Application Support folder instead of the Keychain.

## Building from Source

You need Xcode 26 or later (Swift 6.2) and [Rust](https://rustup.rs). Parts of Playback's parsing are written in Rust; see [ADR-0053](docs/adr/0053-rust-core.md).

```bash
git clone https://github.com/AdvitKaushik/playback.git
cd playback
Scripts/build-rust-core.sh
swift build
```

Run `Scripts/build-rust-core.sh` again after changing anything in `rust/playback-core`. Universal builds need both Rust targets: `rustup target add aarch64-apple-darwin x86_64-apple-darwin`.

Package the app and launch it from `.build/app/Playback.app`:

```bash
./Scripts/compile_and_run.sh
```

Run the unit tests:

```bash
swift test --skip KasetUITests --no-parallel
cargo test --manifest-path rust/playback-core/Cargo.toml
```

Build the designed installer disk image from a packaged app:

```bash
./Scripts/make-dmg.sh .build/app/Playback.app Playback.dmg
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for architecture and coding guidelines. The code keeps Kaset's internal names, such as the `Kaset` module and `Sources/Kaset`, so changes from the original project are easier to bring in.

## Publishing a Release

Releases are signed with a Sparkle key stored in the maintainer's Keychain under the account `kaset-fork`. To publish a new version:

1. Raise `MARKETING_VERSION` and `BUILD_NUMBER` in `version.env`, then commit.
2. Build a universal app: `ARCHES="arm64 x86_64" ./Scripts/build-app.sh debug`
3. Build the disk image: `./Scripts/make-dmg.sh .build/app/Playback.app Playback-<version>.dmg`
4. Sign it: `.build/artifacts/sparkle/Sparkle/bin/sign_update --account kaset-fork Playback-<version>.dmg`
5. Create a GitHub release tagged `v<version>` with the DMG attached.
6. Add an entry to the top of `appcast.xml` with the version, build number, download URL, length and signature, then push to `main`.

## Credits

Playback is built on [Kaset](https://github.com/sozercan/kaset) by sozercan and its contributors, released under the [MIT License](LICENSE).

## Disclaimer

Playback is an unofficial application and is not affiliated with YouTube or Google Inc. in any way. "YouTube", "YouTube Music" and the "YouTube Logo" are registered trademarks of Google Inc.
