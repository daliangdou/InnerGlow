import AppKit

// Render two native TIFF representations for the optional Finder disk image.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ x: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(
        colorSpace: space,
        components: [
            CGFloat((x >> 16) & 255) / 255, CGFloat((x >> 8) & 255) / 255, CGFloat(x & 255) / 255, a,
        ])!
}
func paint(_ scale: Int) throws {
    let width = 620
    let height = 452
    let bmp = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width * scale, pixelsHigh: height * scale, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .calibratedRGB, bytesPerRow: 0,
        bitsPerPixel: 0)!
    bmp.size = CGSize(width: width, height: height)
    let ns = NSGraphicsContext(bitmapImageRep: bmp)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ns
    let ctx = ns.cgContext
    ctx.translateBy(x: 0, y: 74)
    let base = CGGradient(
        colorsSpace: space, colors: [rgb(0xE6EFFF), rgb(0xF7FAFF), rgb(0xE4E6FD)] as CFArray,
        locations: [0, 0.50, 1])!
    ctx.drawLinearGradient(
        base, start: CGPoint(x: 90, y: 380), end: CGPoint(x: 460, y: 0),
        options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
    for (pos, c) in [(CGPoint(x: 42, y: 342), UInt32(0xC4EDFF)), (CGPoint(x: 595, y: 334), 0xDCCBFF)] {
        let g = CGGradient(
            colorsSpace: space, colors: [rgb(c, 0.8), rgb(c, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(
            g, startCenter: pos, startRadius: 0, endCenter: pos, endRadius: 280, options: [])
    }
    let wave = CGMutablePath()
    wave.move(to: CGPoint(x: 0, y: 74))
    wave.addCurve(
        to: CGPoint(x: 620, y: 68), control1: CGPoint(x: 210, y: -60), control2: CGPoint(x: 460, y: 102))
    wave.addLine(to: CGPoint(x: 620, y: -75))
    wave.addLine(to: CGPoint(x: 0, y: -75))
    wave.closeSubpath()
    ctx.addPath(wave)
    ctx.setFillColor(rgb(0xBFD0FF, 0.54))
    ctx.fillPath()
    func center(_ label: String, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ color: UInt32) {
        let a: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: NSColor(cgColor: rgb(color))!,
        ]
        let text = label as NSString
        let sz = text.size(withAttributes: a)
        text.draw(at: CGPoint(x: (620 - sz.width) / 2, y: y - sz.height / 2), withAttributes: a)
    }
    center("InnerGlow 3.0.1", 326, 26, .semibold, 0x182447)
    center("将「内屏流光 3」拖到右侧的应用程序文件夹", 290, 14, .regular, 0x4B587D)
    center("Drag the app to Applications to install.", 68, 13, .medium, 0x465880)
    ctx.setStrokeColor(rgb(0x4B6FF2))
    ctx.setLineWidth(5)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.move(to: CGPoint(x: 278, y: 202))
    ctx.addLine(to: CGPoint(x: 338, y: 202))
    ctx.move(to: CGPoint(x: 323, y: 217))
    ctx.addLine(to: CGPoint(x: 338, y: 202))
    ctx.addLine(to: CGPoint(x: 323, y: 187))
    ctx.strokePath()
    NSGraphicsContext.restoreGraphicsState()
    let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true).appendingPathComponent(
        "background-\(scale)x.tif")
    try bmp.representation(using: .tiff, properties: [:])!.write(to: out)
}
try paint(1)
try paint(2)
