import AppKit

enum AppIconStyle: String, CaseIterable, Identifiable {
    case light
    case dark

    static let `default`: AppIconStyle = .light

    var id: String {
        self.rawValue
    }

    var displayName: String {
        switch self {
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    var dockIconImageName: NSImage.Name? {
        switch self {
        case .light: nil
        case .dark: NSImage.Name("AppIconDark")
        }
    }

    @MainActor
    func apply() {
        NSApplication.shared.applicationIconImage = self.dockIconImageName.flatMap { NSImage(named: $0) }
    }
}
