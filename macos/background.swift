import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let chip = CommandLine.arguments[2]
for scale in [1, 2] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 600 * scale,
        pixelsHigh: 360 * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    let rose = NSColor(srgbRed: 1, green: 0.93, blue: 0.94, alpha: 1)
    NSGradient(starting: .white, ending: rose)!.draw(in: NSRect(x: 0, y: 0, width: 600, height: 360), angle: 90)
    func label(_ text: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
        let width = text.size(withAttributes: attributes).width
        text.draw(at: NSPoint(x: (600 - width) / 2, y: y), withAttributes: attributes)
    }
    label("Hapi", y: 288, size: 32, weight: .bold, color: .init(white: 0.14, alpha: 1))
    label("将 Hapi 拖到右侧的「应用程序」文件夹", y: 254, size: 16, weight: .medium, color: .init(white: 0.32, alpha: 1))
    label("macOS  ·  " + chip, y: 24, size: 13, weight: .medium, color: .init(white: 0.4, alpha: 1))
    NSColor(srgbRed: 1, green: 0.31, blue: 0.39, alpha: 1).setStroke()
    let arrow = NSBezierPath()
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: .init(x: 256, y: 166))
    arrow.line(to: .init(x: 344, y: 166))
    arrow.move(to: .init(x: 327, y: 183))
    arrow.line(to: .init(x: 344, y: 166))
    arrow.line(to: .init(x: 327, y: 149))
    arrow.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let name = scale == 1 ? "install.png" : "install@2x.png"
    try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
}
