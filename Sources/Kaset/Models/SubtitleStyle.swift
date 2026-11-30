import SwiftUI

enum SubtitleStyleSource: String, CaseIterable, Identifiable {
    case system
    case custom

    var id: String {
        self.rawValue
    }

    var displayName: String {
        switch self {
        case .system: String(localized: "Match System")
        case .custom: String(localized: "Custom")
        }
    }
}

struct SubtitleStylePreferences: Codable, Equatable {
    enum FontChoice: String, Codable, CaseIterable, Identifiable {
        case system
        case rounded
        case serif
        case monospaced

        var id: String {
            self.rawValue
        }

        var displayName: String {
            switch self {
            case .system: String(localized: "System")
            case .rounded: String(localized: "Rounded")
            case .serif: String(localized: "Serif")
            case .monospaced: String(localized: "Monospaced")
            }
        }

        var family: NativeCaptionStyle.FontFamily {
            switch self {
            case .system: .system
            case .rounded: .generic("ui-rounded")
            case .serif: .generic("ui-serif")
            case .monospaced: .generic("ui-monospace")
            }
        }
    }

    enum WeightChoice: String, Codable, CaseIterable, Identifiable {
        case regular
        case medium
        case semibold
        case bold

        var id: String {
            self.rawValue
        }

        var displayName: String {
            switch self {
            case .regular: String(localized: "Regular")
            case .medium: String(localized: "Medium")
            case .semibold: String(localized: "Semibold")
            case .bold: String(localized: "Bold")
            }
        }

        var cssWeight: Int {
            switch self {
            case .regular: 400
            case .medium: 500
            case .semibold: 600
            case .bold: 700
            }
        }
    }

    enum EdgeChoice: String, Codable, CaseIterable, Identifiable {
        case none
        case outline
        case dropShadow
        case raised
        case depressed

        var id: String {
            self.rawValue
        }

        var displayName: String {
            switch self {
            case .none: String(localized: "None")
            case .outline: String(localized: "Outline")
            case .dropShadow: String(localized: "Drop Shadow")
            case .raised: String(localized: "Raised")
            case .depressed: String(localized: "Depressed")
            }
        }

        var captionEdge: NativeCaptionStyle.Edge {
            switch self {
            case .none: .none
            case .outline: .uniform
            case .dropShadow: .dropShadow
            case .raised: .raised
            case .depressed: .depressed
            }
        }
    }

    static let sizeRange: ClosedRange<Double> = 0.5 ... 2.0

    var font: FontChoice = .system
    var weight: WeightChoice = .medium
    var size: Double = 1.0
    var textColor: NativeCaptionStyle.Color = .white
    var backgroundColor = NativeCaptionStyle.Color(red: 0, green: 0, blue: 0, alpha: 0.6)
    var edge: EdgeChoice = .none

    static let `default` = SubtitleStylePreferences()

    init() {}

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        self.font = (try? container.decode(FontChoice.self, forKey: .font)) ?? fallback.font
        self.weight = (try? container.decode(WeightChoice.self, forKey: .weight)) ?? fallback.weight
        self.size = (try? container.decode(Double.self, forKey: .size)) ?? fallback.size
        self.textColor = (try? container.decode(NativeCaptionStyle.Color.self, forKey: .textColor)) ?? fallback.textColor
        self.backgroundColor = (try? container.decode(NativeCaptionStyle.Color.self, forKey: .backgroundColor))
            ?? fallback.backgroundColor
        self.edge = (try? container.decode(EdgeChoice.self, forKey: .edge)) ?? fallback.edge
    }

    var clampedSize: Double {
        guard self.size.isFinite else { return 1 }
        return min(max(self.size, Self.sizeRange.lowerBound), Self.sizeRange.upperBound)
    }

    var captionStyle: NativeCaptionStyle {
        NativeCaptionStyle(
            fontFamily: self.font.family,
            fontWeight: self.weight.cssWeight,
            textColor: self.textColor,
            backgroundColor: self.backgroundColor,
            windowColor: .clear,
            windowCornerRadius: 0,
            relativeSize: self.clampedSize,
            edge: self.edge.captionEdge
        )
    }

    static func decode(_ data: Data?) -> SubtitleStylePreferences {
        guard let data, let preferences = try? JSONDecoder().decode(Self.self, from: data) else {
            return .default
        }
        return preferences
    }

    func encoded() -> Data? {
        try? JSONEncoder().encode(self)
    }
}

extension NativeCaptionStyle {
    var previewWeight: Font.Weight {
        switch self.fontWeight {
        case ..<350: .light
        case ..<450: .regular
        case ..<550: .medium
        case ..<650: .semibold
        case ..<750: .bold
        default: .heavy
        }
    }

    func previewFont(size: CGFloat) -> Font {
        switch self.fontFamily {
        case .system:
            .system(size: size, weight: self.previewWeight)
        case let .named(family):
            .custom(family, size: size).weight(self.previewWeight)
        case let .generic(family):
            .system(size: size, weight: self.previewWeight, design: Self.design(forGeneric: family))
        }
    }

    static func design(forGeneric family: String) -> Font.Design {
        switch family {
        case "ui-rounded": .rounded
        case "ui-serif": .serif
        case "ui-monospace": .monospaced
        default: .default
        }
    }
}
