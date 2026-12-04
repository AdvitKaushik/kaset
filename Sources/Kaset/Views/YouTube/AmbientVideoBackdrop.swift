import AppKit
import SwiftUI

struct AmbientVideoBackdrop: View {
    struct GlowLayer {
        let scale: CGFloat
        let blurFraction: CGFloat
        let minimumBlurRadius: CGFloat
    }

    static let glowLayers = [
        GlowLayer(scale: 1.22, blurFraction: 0.09, minimumBlurRadius: 48),
        GlowLayer(scale: 1.04, blurFraction: 0.035, minimumBlurRadius: 20),
    ]
    static let glowSaturation: Double = 1.5
    static let stillSize = CGSize(width: 320, height: 180)

    struct LivePosition: Equatable {
        let time: Double
        let duration: Double
    }

    enum FrameTiming: Equatable {
        case evenlySpaced
        case interval(Double)
        case fractions([Double])
    }

    nonisolated static let autoFrameFractions = [0.25, 0.5, 0.75]

    let videoId: String
    let thumbnailURL: URL?
    let style: AmbientBackdropStyle
    var livePosition: LivePosition?
    var storyboardSpec: String?

    @State private var still: NSImage?
    @State private var frames: [NSImage] = []
    @State private var frameTiming = FrameTiming.evenlySpaced
    @State private var loadedVideoId: String?
    @State private var lowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        GeometryReader { proxy in
            if let image = self.currentImage {
                ZStack {
                    ForEach(Self.glowLayers.indices, id: \.self) { index in
                        let layer = Self.glowLayers[index]
                        Image(nsImage: image)
                            .resizable()
                            .interpolation(.medium)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .scaleEffect(layer.scale)
                            .saturation(Self.glowSaturation)
                            .blur(radius: Self.blurRadius(for: proxy.size, layer: layer))
                    }
                }
                .opacity(Self.glowOpacity(for: self.effectiveStyle))
                .id(self.imageIdentity)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 1.2), value: self.imageIdentity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name.NSProcessInfoPowerStateDidChange)) { _ in
            self.lowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .task(id: self.loadKey) {
            await self.load()
        }
    }

    static func blurRadius(for size: CGSize, layer: GlowLayer) -> CGFloat {
        max(layer.minimumBlurRadius, min(size.width, size.height * 16 / 9) * layer.blurFraction)
    }

    static func glowOpacity(for style: AmbientBackdropStyle) -> Double {
        switch style {
        case .off: 0
        case .soft: 0.75
        case .glow, .live: 1
        }
    }

    nonisolated static func frameIndex(position: LivePosition?, frameCount: Int, timing: FrameTiming) -> Int? {
        guard frameCount > 0 else { return nil }
        let tolerance = 1e-6
        let time = max(position?.time ?? 0, 0)
        let duration = position?.duration ?? 0
        let index: Int
        switch timing {
        case .evenlySpaced:
            guard frameCount > 1 else { return 0 }
            guard duration > 0 else { return 0 }
            index = Int((time / duration * Double(frameCount - 1) + tolerance).rounded(.down))
        case let .interval(seconds):
            guard seconds > 0 else { return 0 }
            index = Int((time / seconds + tolerance).rounded(.down))
        case let .fractions(fractions):
            guard duration > 0 else { return nil }
            let fraction = time / duration
            guard let last = fractions.prefix(frameCount).lastIndex(where: { $0 <= fraction + tolerance }) else {
                return nil
            }
            index = last
        }
        return min(max(index, 0), frameCount - 1)
    }

    private var loadKey: String {
        let style = self.effectiveStyle
        let hasStoryboardSpec = style == .live && self.storyboardSpec != nil
        return "\(self.videoId)|\(style.rawValue)|\(hasStoryboardSpec)"
    }

    private var effectiveStyle: AmbientBackdropStyle {
        Self.effectiveStyle(
            requestedStyle: self.style,
            reduceMotion: self.reduceMotion,
            lowPowerModeEnabled: self.lowPowerModeEnabled
        )
    }

    nonisolated static func effectiveStyle(
        requestedStyle style: AmbientBackdropStyle,
        reduceMotion: Bool,
        lowPowerModeEnabled: Bool
    ) -> AmbientBackdropStyle {
        if style == .live, reduceMotion || lowPowerModeEnabled {
            return .soft
        }
        return style
    }

    private var liveFrameIndex: Int? {
        guard self.effectiveStyle == .live else { return nil }
        return Self.frameIndex(position: self.livePosition, frameCount: self.frames.count, timing: self.frameTiming)
    }

    private var currentImage: NSImage? {
        guard self.effectiveStyle != .off,
              !self.reduceTransparency,
              self.loadedVideoId == self.videoId
        else { return nil }
        if let index = self.liveFrameIndex {
            return self.frames[index]
        }
        return self.still
    }

    private var imageIdentity: String {
        if let index = self.liveFrameIndex {
            return "\(self.videoId)#\(index)"
        }
        return self.videoId
    }

    private var stillURLs: [URL] {
        [URL(string: "https://i.ytimg.com/vi/\(self.videoId)/mqdefault.jpg"), self.thumbnailURL].compactMap(\.self)
    }

    private var autoFrameURLs: [URL] {
        (1 ... 3).compactMap { URL(string: "https://i.ytimg.com/vi/\(self.videoId)/\($0).jpg") }
    }

    private func load() async {
        let style = self.effectiveStyle
        guard style != .off else { return }

        if self.loadedVideoId != self.videoId {
            self.still = nil
            self.frames = []
        }

        let still = await Self.loadFirstImage(urls: self.stillURLs, size: Self.stillSize)
        guard !Task.isCancelled else { return }
        self.still = still
        self.loadedVideoId = self.videoId

        guard style == .live else {
            self.frames = []
            return
        }

        var frames: [NSImage] = []
        var timing = FrameTiming.evenlySpaced
        if let spec = self.storyboardSpec, let sheet = StoryboardSheet(spec: spec) {
            frames = await Self.loadStoryboardFrames(sheet: sheet)
            timing = sheet.timing
        }
        if frames.isEmpty {
            frames = await Self.loadAutoFrames(urls: self.autoFrameURLs)
            timing = .fractions(Self.autoFrameFractions)
        }
        guard !Task.isCancelled else { return }
        self.frameTiming = timing
        self.frames = frames
    }

    private nonisolated static func loadFirstImage(urls: [URL], size: CGSize) async -> NSImage? {
        for url in urls {
            if let image = await self.loadImage(url: url, size: size) {
                return image
            }
        }
        return nil
    }

    private nonisolated static func loadAutoFrames(urls: [URL]) async -> [NSImage] {
        var images: [NSImage] = []
        for url in urls {
            guard let image = await self.loadImage(url: url, size: CGSize(width: 120, height: 90)) else {
                return []
            }
            images.append(image)
        }
        return images
    }

    private nonisolated static func loadImage(url: URL, size: CGSize) async -> NSImage? {
        guard let nsImage = await ImageCache.shared.image(for: url, targetSize: size),
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else {
            return nil
        }
        return NSImage(cgImage: self.croppedToWidescreen(cgImage), size: .zero)
    }

    private nonisolated static func loadStoryboardFrames(sheet: StoryboardSheet) async -> [NSImage] {
        var frames: [NSImage] = []
        for (sheetIndex, sheetURL) in sheet.sheetURLs.enumerated() {
            guard let nsImage = await ImageCache.shared.image(for: sheetURL, targetSize: nil),
                  let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else {
                return []
            }
            let rects = sheet.cellRects(
                forSheetAt: sheetIndex,
                pixelWidth: cgImage.width,
                height: cgImage.height
            )
            for rect in rects {
                guard let cell = cgImage.cropping(to: rect) else { return [] }
                frames.append(NSImage(cgImage: cell, size: .zero))
            }
        }
        return frames.count == sheet.frameCount ? frames : []
    }

    nonisolated static func widescreenCropRect(width: Int, height: Int) -> CGRect {
        let fullRect = CGRect(x: 0, y: 0, width: width, height: height)
        guard width > 0, height > 0 else { return fullRect }
        let widescreenHeight = (CGFloat(width) * 9 / 16).rounded(.down)
        guard CGFloat(height) - widescreenHeight >= 2 else { return fullRect }
        let inset = ((CGFloat(height) - widescreenHeight) / 2).rounded(.down)
        return CGRect(x: 0, y: inset, width: CGFloat(width), height: widescreenHeight)
    }

    private nonisolated static func croppedToWidescreen(_ image: CGImage) -> CGImage {
        let rect = self.widescreenCropRect(width: image.width, height: image.height)
        guard rect.height < CGFloat(image.height) else { return image }
        return image.cropping(to: rect) ?? image
    }
}

struct StoryboardSheet {
    let sheetURLs: [URL]
    let frameCount: Int
    let timing: AmbientVideoBackdrop.FrameTiming
    private let cols: Int
    private let rows: Int

    private static let maxGridDimension = 50
    private static let maxFrameCount = 10000
    private static let maxSheets = 8

    private struct Level {
        let index: Int
        let frameCount: Int
        let cols: Int
        let rows: Int
        let intervalMilliseconds: Int
        let name: String
        let sigh: String

        var sheetCount: Int {
            Int((Double(self.frameCount) / Double(self.cols * self.rows)).rounded(.up))
        }
    }

    init?(spec: String) {
        let parts = spec.components(separatedBy: "|")
        guard parts.count >= 2 else { return nil }
        let base = parts[0]
        let levels = parts.dropFirst().enumerated().map { index, fields in
            Self.level(index: index, fields: fields)
        }
        let timed = levels.dropFirst().compactMap(\.self).first { level in
            level.intervalMilliseconds > 0 && level.sheetCount <= Self.maxSheets
        }
        let fallback = levels.first.flatMap(\.self)
        guard let level = timed ?? fallback else { return nil }

        let sheetCount = min(level.sheetCount, Self.maxSheets)
        guard sheetCount > 0 else { return nil }

        var urls: [URL] = []
        for sheet in 0 ..< sheetCount {
            let resolved = base
                .replacingOccurrences(of: "$L", with: String(level.index))
                .replacingOccurrences(of: "$N", with: level.name)
                .replacingOccurrences(of: "$M", with: String(sheet))
                .appending("&sigh=\(level.sigh)")
            guard let url = URL(string: resolved), Self.isAllowedStoryboardURL(url) else { return nil }
            urls.append(url)
        }

        self.sheetURLs = urls
        self.cols = level.cols
        self.rows = level.rows
        self.frameCount = min(level.frameCount, sheetCount * level.cols * level.rows)
        self.timing = level.intervalMilliseconds > 0
            ? .interval(Double(level.intervalMilliseconds) / 1000)
            : .evenlySpaced
    }

    private static func level(index: Int, fields spec: String) -> Level? {
        let fields = spec.components(separatedBy: "#")
        guard fields.count >= 8,
              let cols = Int(fields[3]),
              let rows = Int(fields[4]),
              let frameCount = Int(fields[2]),
              cols > 0, cols <= Self.maxGridDimension,
              rows > 0, rows <= Self.maxGridDimension,
              frameCount > 0, frameCount <= Self.maxFrameCount
        else {
            return nil
        }
        return Level(
            index: index,
            frameCount: frameCount,
            cols: cols,
            rows: rows,
            intervalMilliseconds: max(Int(fields[5]) ?? 0, 0),
            name: fields[6],
            sigh: fields[7]
        )
    }

    func cellRects(forSheetAt sheetIndex: Int, pixelWidth width: Int, height: Int) -> [CGRect] {
        let cellW = width / self.cols
        let cellH = height / self.rows
        guard cellW > 0, cellH > 0 else { return [] }
        let perSheet = self.cols * self.rows
        let remaining = self.frameCount - sheetIndex * perSheet
        guard remaining > 0 else { return [] }
        let cellsOnThisSheet = min(perSheet, remaining)
        var rects: [CGRect] = []
        for cell in 0 ..< cellsOnThisSheet {
            let row = cell / self.cols
            let col = cell % self.cols
            rects.append(CGRect(
                x: col * cellW,
                y: row * cellH,
                width: cellW,
                height: cellH
            ))
        }
        return rects
    }

    private static func isAllowedStoryboardURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased()
        else {
            return false
        }
        return host == "ytimg.com" || host.hasSuffix(".ytimg.com")
    }
}
