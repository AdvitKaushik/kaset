import AppKit

let width: CGFloat = 660
let height: CGFloat = 400
let appCenter = CGPoint(x: 180, y: 190)
let applicationsCenter = CGPoint(x: 480, y: 190)

func render(scale: CGFloat, to path: String) {
    let pixelsWide = Int(width * scale)
    let pixelsHigh = Int(height * scale)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelsWide,
        pixelsHigh: pixelsHigh,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { fatalError("bitmap") }
    rep.size = NSSize(width: width, height: height)

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: rep),
          let space = CGColorSpace(name: CGColorSpace.sRGB)
    else { fatalError("graphics context") }
    NSGraphicsContext.current = context
    let cg = context.cgContext
    cg.translateBy(x: 0, y: height)
    cg.scaleBy(x: 1, y: -1)

    guard let base = CGGradient(
        colorsSpace: space,
        colors: [
            CGColor(srgbRed: 0.13, green: 0.13, blue: 0.145, alpha: 1),
            CGColor(srgbRed: 0.03, green: 0.03, blue: 0.035, alpha: 1),
        ] as CFArray,
        locations: [0, 1]
    ) else { fatalError("gradient") }
    cg.drawLinearGradient(base, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: height), options: [])

    guard let glow = CGGradient(
        colorsSpace: space,
        colors: [
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.16),
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0),
        ] as CFArray,
        locations: [0, 1]
    ) else { fatalError("gradient") }
    cg.drawRadialGradient(glow, startCenter: appCenter, startRadius: 0, endCenter: appCenter, endRadius: 170, options: [])

    let arrowStart = CGPoint(x: appCenter.x + 78, y: appCenter.y)
    let arrowEnd = CGPoint(x: applicationsCenter.x - 82, y: applicationsCenter.y)
    let control = CGPoint(x: (arrowStart.x + arrowEnd.x) / 2, y: appCenter.y - 34)
    cg.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55))
    cg.setLineWidth(2.5)
    cg.setLineCap(.round)
    cg.setLineDash(phase: 0, lengths: [1, 7])
    cg.move(to: arrowStart)
    cg.addQuadCurve(to: arrowEnd, control: control)
    cg.strokePath()

    cg.setLineDash(phase: 0, lengths: [])
    cg.setLineWidth(2.5)
    cg.setLineJoin(.round)
    let tangent = CGPoint(x: arrowEnd.x - control.x, y: arrowEnd.y - control.y)
    let angle = atan2(tangent.y, tangent.x)
    let headLength: CGFloat = 12
    for offset in [CGFloat.pi * 0.82, -CGFloat.pi * 0.82] {
        cg.move(to: arrowEnd)
        cg.addLine(to: CGPoint(
            x: arrowEnd.x + headLength * cos(angle + offset),
            y: arrowEnd.y + headLength * sin(angle + offset)
        ))
    }
    cg.strokePath()

    for (center, labelWidth) in [(appCenter, CGFloat(84)), (applicationsCenter, CGFloat(100))] {
        let plate = CGRect(x: center.x - labelWidth / 2, y: center.y + 56, width: labelWidth, height: 22)
        cg.addPath(CGPath(roundedRect: plate, cornerWidth: 11, cornerHeight: 11, transform: nil))
        cg.setFillColor(CGColor(srgbRed: 0.56, green: 0.56, blue: 0.58, alpha: 0.9))
        cg.fillPath()
    }

    NSGraphicsContext.current = context
    let flipped = NSGraphicsContext(cgContext: cg, flipped: true)
    NSGraphicsContext.current = flipped

    func drawCentered(_ text: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, alpha: CGFloat, tracking: CGFloat = 0) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: NSColor(white: 1, alpha: alpha),
            .kern: tracking,
        ]
        let string = NSAttributedString(string: text, attributes: attributes)
        let bounds = string.size()
        string.draw(at: CGPoint(x: (width - bounds.width) / 2, y: y))
    }

    drawCentered("Playback", y: 44, size: 26, weight: .semibold, alpha: 0.95, tracking: 0.2)
    drawCentered("Drag Playback into Applications to install", y: 330, size: 13, weight: .medium, alpha: 0.55)

    NSGraphicsContext.restoreGraphicsState()
    guard let data = rep.representation(using: .png, properties: [:]) else { fatalError("png") }
    do {
        try data.write(to: URL(fileURLWithPath: path))
    } catch {
        fatalError("write \(path): \(error)")
    }
}

let outDir = CommandLine.arguments[1]
render(scale: 1, to: "\(outDir)/background.png")
render(scale: 2, to: "\(outDir)/background@2x.png")
