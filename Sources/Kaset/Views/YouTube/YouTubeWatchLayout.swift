import CoreGraphics

struct YouTubeWatchLayout: Equatable {
    static let horizontalPadding: CGFloat = 24
    static let topPadding: CGFloat = 16
    static let bottomPadding: CGFloat = 24
    static let columnSpacing: CGFloat = 24
    static let twoColumnMinimumWidth: CGFloat = 1000
    static let relatedWidthFraction: CGFloat = 0.28
    static let minimumRelatedWidth: CGFloat = 300
    static let maximumRelatedWidth: CGFloat = 402
    static let spaceBelowPlayer: CGFloat = 120
    static let minimumPlayerWidth: CGFloat = 480
    static let videoAspectRatio: CGFloat = 16 / 9

    let isTwoColumn: Bool
    let playerWidth: CGFloat
    let relatedWidth: CGFloat
    let leadingInset: CGFloat

    var playerHeight: CGFloat {
        (self.playerWidth / Self.videoAspectRatio).rounded(.down)
    }

    var contentWidth: CGFloat {
        self.isTwoColumn ? self.playerWidth + Self.columnSpacing + self.relatedWidth : self.playerWidth
    }

    static func resolve(viewport: CGSize) -> YouTubeWatchLayout {
        let usableWidth = max(viewport.width - 2 * self.horizontalPadding, 0)
        let isTwoColumn = viewport.width >= self.twoColumnMinimumWidth
        let relatedWidth: CGFloat = isTwoColumn
            ? min(max(usableWidth * self.relatedWidthFraction, self.minimumRelatedWidth), self.maximumRelatedWidth).rounded(.down)
            : 0
        let primaryWidth = isTwoColumn
            ? max(usableWidth - self.columnSpacing - relatedWidth, 0)
            : usableWidth

        let heightForPlayer = max(viewport.height - self.topPadding - self.spaceBelowPlayer, 0)
        let heightLimitedWidth = heightForPlayer * self.videoAspectRatio
        let floorWidth = min(self.minimumPlayerWidth, primaryWidth)
        let playerWidth = min(primaryWidth, max(heightLimitedWidth, floorWidth)).rounded(.down)
        let contentWidth = isTwoColumn ? playerWidth + self.columnSpacing + relatedWidth : playerWidth
        let leadingInset = self.horizontalPadding + max((usableWidth - contentWidth) / 2, 0).rounded(.down)

        return YouTubeWatchLayout(
            isTwoColumn: isTwoColumn,
            playerWidth: playerWidth,
            relatedWidth: relatedWidth,
            leadingInset: leadingInset
        )
    }
}
