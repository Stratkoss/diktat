// Renders the DMG window background (660×420 pt) at 1× and 2×: swift background.swift <out-dir>
import AppKit

let size = NSSize(width: 660, height: 420)
let red = NSColor(srgbRed: 1, green: 0.27, blue: 0.23, alpha: 1)

func draw() {
    NSGradient(starting: NSColor(white: 0.98, alpha: 1), ending: NSColor(white: 0.93, alpha: 1))!
        .draw(in: NSRect(origin: .zero, size: size), angle: -90)

    // Arrow between the app (x 170) and Applications (x 490), icon centers at y 190 from the top.
    let y = size.height - 190
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 262, y: y))
    arrow.line(to: NSPoint(x: 396, y: y))
    arrow.move(to: NSPoint(x: 380, y: y + 14))
    arrow.line(to: NSPoint(x: 398, y: y))
    arrow.line(to: NSPoint(x: 380, y: y - 14))
    arrow.lineWidth = 4
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    red.setStroke()
    arrow.stroke()

    func centered(_ text: String, top: CGFloat, font: NSFont, color: NSColor) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributed = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
        let height = attributed.size().height
        attributed.draw(in: NSRect(x: 0, y: size.height - top - height, width: size.width, height: height))
    }
    centered("Přetáhni Diktat do složky Aplikace", top: 308, font: .systemFont(ofSize: 15, weight: .semibold), color: NSColor(white: 0.16, alpha: 1))
    centered("Diktování v češtině přímo v Macu. Hlas ani text ho neopustí.", top: 334, font: .systemFont(ofSize: 12), color: NSColor(white: 0.45, alpha: 1))
}

func render(scale: CGFloat, to path: String) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size  // points, so the 2× file carries 144 dpi
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let out = CommandLine.arguments[1]
try render(scale: 1, to: "\(out)/background.png")
try render(scale: 2, to: "\(out)/background@2x.png")
