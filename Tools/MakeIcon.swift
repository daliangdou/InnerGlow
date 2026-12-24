// From the source root, run "swift Tools/MakeIcon.swift" to regenerate AppIcon.png and AppIcon.icns.
// All geometry is drawn here, with no fonts, OS symbols, images, or network dependencies.
import AppKit

private let space = CGColorSpace(name: CGColorSpace.sRGB)!
private typealias Stop = (CGFloat, UInt32, CGFloat)
private func color(_ code: UInt32, _ opacity: CGFloat = 1) -> CGColor {
    let rgb = [16, 8, 0].map { CGFloat((code >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: rgb + [opacity])!
}
private func gradient(_ stops: [Stop]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: stops.map { color($0.1, $0.2) } as CFArray,
               locations: stops.map { $0.0 })!
}
private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { .init(x: x, y: y) }
private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    .init(x: x, y: y, width: w, height: h)
}
private func tile(_ inset: CGFloat = 0) -> CGPath {
    // A continuous-curvature square with 100/1024 breathing room for the Dock.
    let left = 100 + inset, right = 1024 - left
    let s = 366 + inset / 2, t = 1024 - s
    let k = left + (s - left) * 0.302
    let a = CGMutablePath()
    a.move(to: p(s, left)); a.addLine(to: p(t, left))
    a.addCurve(to: p(right, s), control1: p(1024-k, left), control2: p(right, k))
    a.addLine(to: p(right, t))
    a.addCurve(to: p(t, right), control1: p(right, 1024-k), control2: p(1024-k, right))
    a.addLine(to: p(s, right))
    a.addCurve(to: p(left, t), control1: p(k, right), control2: p(left, 1024-k))
    a.addLine(to: p(left, s))
    a.addCurve(to: p(s, left), control1: p(left, k), control2: p(k, left))
    a.closeSubpath()
    return a
}
private func roundBox(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}
private func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
    let a = CGMutablePath()
    a.move(to: p(x, y-r))
    for i in 0..<4 {
        let angle = CGFloat(i) * .pi / 2
        func at(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            p(x + (u*cos(angle) - v*sin(angle))*r, y + (v*cos(angle) + u*sin(angle))*r)
        }
        a.addCurve(to: at(1,0), control1: at(0.17,-0.27), control2: at(0.27,-0.17))
    }
    a.closeSubpath()
    return a
}

private func paint(width: Int) -> CGImage {
    let tiny = width <= 32
    let side = max(1024, width)
    let c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8,
                      bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(side))
    c.scaleBy(x: CGFloat(side)/1024, y: -CGFloat(side)/1024)
    c.setShouldAntialias(true)
    func state(_ draw: () -> Void) {
        c.saveGState(); draw(); c.restoreGState()
    }
    func clip(_ path: CGPath, _ draw: () -> Void) {
        state { c.addPath(path); c.clip(); draw() }
    }
    func shade(_ shape: CGPath, _ from: CGPoint, _ to: CGPoint, _ stops: [Stop]) {
        clip(shape) {
            c.drawLinearGradient(gradient(stops), start: from, end: to, options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
    }
    func fill(_ path: CGPath, _ hex: UInt32, _ alpha: CGFloat = 1) {
        c.setFillColor(color(hex,alpha)); c.addPath(path); c.fillPath()
    }
    func stroke(_ path: CGPath, _ hex: UInt32, _ alpha: CGFloat, _ amount: CGFloat) {
        c.setStrokeColor(color(hex,alpha)); c.setLineWidth(amount); c.addPath(path); c.strokePath()
    }
    func spot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32, _ alpha: CGFloat) {
        let start = p(x,y)
        c.drawRadialGradient(gradient([(0,hex,alpha),(0.42,hex,alpha*0.62),(1,hex,0)]),
                             startCenter:start,startRadius:0,endCenter:start,endRadius:r,options:[])
    }
    func shadow(_ path: CGPath, _ offset: CGFloat, _ blur: CGFloat, _ hex: UInt32, _ alpha: CGFloat) {
        state {
            c.setShadow(offset: CGSize(width:0,height:-offset),blur:blur,color:color(hex,alpha))
            fill(path,hex)
        }
    }
    let shell = tile()
    shadow(shell,14,24,0x060c30,0.28)
    shadow(shell,3,7,0x050f44,0.17)
    shade(shell,p(230,100),p(780,930),[(0,0x3357c2,1),(0.3,0x182f83,1),(0.66,0x121853,1),(1,0x291557,1)])
    clip(shell) {
        spot(168,132,525,0x32baff,0.85)
        spot(779,75,480,0x9580ff,0.80)
        spot(207,896,445,0x287dff,0.95)
        spot(851,844,508,0x9b50ff,0.94)
        spot(540,460,530,0x080d34,0.6)
        spot(173,138,280,0x62f3ff,0.38)
        spot(772,916,264,0xf8adff,0.26)
        let rim = tile(3)
        stroke(rim,0x040936,0.32,10)
        stroke(tile(6),0xc0c7ff,0.28,8)
        stroke(tile(12),0xc4ffff,0.07,12)
        state {
            c.setLineWidth(5); c.addPath(tile(4)); c.replacePathWithStrokedPath(); c.clip()
            c.drawLinearGradient(gradient([(0,0xeaffff,0.96),(0.24,0x9fcdff,0.48),(0.6,0x9aafff,0.07),
                                           (0.89,0xebbfff,0.36),(1,0xffffff,0.7)]),
                                 start:p(456,100),end:p(512,924),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
    }

    // The notebook is a single object with a softly raised, cool-metal edge.
    let lid = roundBox(box(207,253,610,485),56)
    shadow(lid,19,40,0x030524,0.65)
    shade(lid,p(207,266),p(812,637),[(0,0xf0fcff,1),(0.36,0xabcfff,1),(0.62,0xf1f2ff,1),(0.84,0xbdbdff,1),(1,0x9096e9,1)])
    stroke(lid,0xffffff,0.92,2.6)
    clip(lid) {
        spot(257,286,91,0xffffff,0.45)
        spot(783,279,99,0xffedff,0.50)
        spot(216,621,134,0x63c7ff,0.28)
        spot(751,628,111,0xaf7bff,0.41)
    }
    let bevel: CGFloat = tiny ? 42 : 28
    let screen = roundBox(box(207+bevel,253+bevel,610-bevel*2,438-bevel*2),max(20,56-bevel))
    stroke(screen,0x152765,0.46,5)
    shade(screen,p(337,279),p(637,678),[(0,0x081449,1),(0.37,0x14257e,1),(0.72,0x5536c8,1),(1,0xab6aff,1)])
    clip(screen) {
        spot(247,443,222,0x0b92f6,0.63)
        spot(641,560,280,0xa275ff,0.76)
        spot(498,431,193,0x76bcff,0.49)
        // Polar light rolling across the bottom of the panel.
        let wave = CGMutablePath()
        wave.move(to:p(192,519))
        wave.addCurve(to:p(521,568), control1:p(280,468),control2:p(364,558))
        wave.addCurve(to:p(858,435), control1:p(645,576),control2:p(727,463))
        wave.addLine(to:p(844,715)); wave.addLine(to:p(180,719)); wave.closeSubpath()
        shade(wave,p(253,472),p(721,678),[(0,0xa2faff,1),(0.24,0x3bcbff,1),(0.49,0x3b84ff,1),(0.71,0x7846ed,1),(1,0xe48eff,1)])
        stroke(wave,0xdaffff,0.26,2)
        let wave2 = CGMutablePath()
        wave2.move(to:p(203,650))
        wave2.addCurve(to:p(476,592),control1:p(291,611),control2:p(336,587))
        wave2.addCurve(to:p(836,442),control1:p(637,599),control2:p(727,493))
        wave2.addLine(to:p(836,703)); wave2.addLine(to:p(193,703)); wave2.closeSubpath()
        shade(wave2,p(332,687),p(790,439),[(0,0x1234ba,1),(0.3,0x2637bc,1),(0.63,0x704bfd,1),(0.9,0xf49aff,1),(1,0xffdbfb,1)])
        stroke(wave2,0xf9ddff,0.5,2.1)
        spot(416,533,180,0x26e5ff,0.27)

        let moon = CGMutablePath()
        moon.move(to:p(498,306))
        moon.addCurve(to:p(382,439),control1:p(419,308),control2:p(374,377))
        moon.addCurve(to:p(526,547),control1:p(390,509),control2:p(456,561))
        moon.addCurve(to:p(618,463),control1:p(572,538),control2:p(607,500))
        moon.addQuadCurve(to:p(610,456),control:p(621,452))
        moon.addCurve(to:p(479,407),control1:p(565,480),control2:p(505,459))
        moon.addCurve(to:p(501,315),control1:p(462,372),control2:p(479,333))
        moon.addQuadCurve(to:p(498,306),control:p(508,308))
        moon.closeSubpath()
        shadow(moon,9,22,0x192190,0.55)
        shade(moon,p(504,322),p(435,545),[(0,0xffffff,1),(0.4,0xf6fdff,1),(0.85,0xc2edff,1),(1,0x8ad7ff,1)])
        clip(moon) {
            spot(532,502,102,0xb4c6ff,0.60)
            spot(420,450,54,0xffffff,0.51)
        }
        stroke(moon,0xffffff,0.77,2.6)
        let glint=star(586,375,tiny ? 65:49)
        spot(586,375,120,0x98e3ff,0.34)
        spot(586,375,72,0xaaf6ff,0.47)
        fill(glint,0xfffeff)
        if !tiny {fill(star(663,449,16),0xcbe7ff)}
    }
    let deck = CGMutablePath()
    deck.move(to:p(168,680))
    deck.addLine(to:p(856,680)); deck.addQuadCurve(to:p(866,695),control:p(869,680))
    deck.addCurve(to:p(790,759),control1:p(862,735),control2:p(833,759))
    deck.addLine(to:p(234,759));deck.addCurve(to:p(158,695),control1:p(191,759),control2:p(162,735))
    deck.addQuadCurve(to:p(168,680),control:p(155,680)); deck.closeSubpath()
    shadow(deck,16,28,0x02062c,0.50)
    shadow(deck,0,17,0x051040,0.54)
    shade(deck,p(512,680),p(512,759),[(0,0xffffff,1),(0.12,0xe4f5ff,1),(0.54,0xc8dcff,1),(0.92,0x8a9deb,1),(0.99,0x7578bc,1),(1,0x949eff,1)])
    clip(deck) {
        spot(201,690,204,0x99f8ff,0.58)
        spot(809,732,205,0xc6a5ff,0.59)
        if !tiny {
            let lip = roundBox(box(426,656,172,48),24)
            shade(lip,p(512,680),p(512,705),[(0,0x7487c6,1),(1,0xa3bae7,1)])
            stroke(lip,0xf2fcff,0.84,2.2)
        }
    }
    stroke(deck,0xe1faff,0.65,2.4)
    clip(deck) {
        c.setStrokeColor(color(0xffffff,0.53))
        c.setLineWidth(3)
        c.move(to:p(157,682));c.addLine(to:p(867,682));c.strokePath()
    }
    let master=c.makeImage()!
    if width==side{return master}
    let small=CGContext(data:nil,width:width,height:width,bitsPerComponent:8,bytesPerRow:0,space:space,
                        bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    small.interpolationQuality = .high
    small.draw(master,in:box(0,0,CGFloat(width),CGFloat(width)))
    return small.makeImage()!
}

let manager = FileManager.default
let root = URL(fileURLWithPath:manager.currentDirectoryPath)
let resources = root.appendingPathComponent("Resources",isDirectory:true)
let scratch = manager.temporaryDirectory.appendingPathComponent("Icon-" + UUID().uuidString)
let iconset = scratch.appendingPathComponent("AppIcon.iconset")
try manager.createDirectory(at:iconset,withIntermediateDirectories:true)
defer{try? manager.removeItem(at:scratch)}
try manager.createDirectory(at:resources,withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        let image = paint(width:size*scale)
        let data = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!
        try data.write(to:iconset.appendingPathComponent(name),options:.atomic)
        if size*scale==1024 { try data.write(to:resources.appendingPathComponent("AppIcon.png"),options:.atomic) }
    }
}
let packer=Process()
packer.executableURL=URL(fileURLWithPath:"/usr/bin/iconutil")
packer.arguments=["-c","icns",iconset.path,"-o",resources.appendingPathComponent("AppIcon.icns").path]
try packer.run()
packer.waitUntilExit()
guard packer.terminationStatus==0 else{exit(packer.terminationStatus)}
