import AppKit
import SwiftUI

struct AppIconView: View {
    let size: CGFloat

    @State private var settings = SettingsManager.shared

    var body: some View {
        Image(nsImage: Self.image(for: self.settings.appIconStyle))
            .resizable()
            .interpolation(.high)
            .frame(width: self.size, height: self.size)
            .accessibilityHidden(true)
    }

    static func image(for style: AppIconStyle) -> NSImage {
        if let name = style.dockIconImageName, let image = NSImage(named: name) {
            return image
        }
        return NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
    }
}
