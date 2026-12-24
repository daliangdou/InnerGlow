import SwiftUI

// One static vector scene shared by the display map and the preview.
// Changing blackout state animates only the glass of the illustrated laptop.
extension Color {
    init(_ hex: Int) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: 1)
    }
}
struct Aurora: View {
    let night: Bool
    var body: some View {
        Canvas { c, size in
            let w = size.width
            let h = size.height
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
            func linear(_ palette: [Int], _ a: CGPoint, _ b: CGPoint) -> GraphicsContext.Shading {
                .linearGradient(Gradient(colors: palette.map { Color($0) }), startPoint: a, endPoint: b)
            }
            let rect = CGRect(origin: .zero, size: size)
            c.fill(
                Path(rect),
                with: linear(
                    night ? [0x080E37, 0x242478, 0x6641B8] : [0x08176C, 0x0959DE, 0x42CFFA], p(0, 0), p(1, 1))
            )
            let point = night ? p(0.32, 0.36) : p(0.67, 0.1)
            c.fill(
                Path(rect),
                with: .radialGradient(
                    Gradient(colors: [Color(night ? 0x5E78EE : 0x46F3FF).opacity(0.8), .clear]),
                    center: point, startRadius: 0, endRadius: w * 0.56))
            func ribbon(
                _ x: Double, _ l: Double, _ a: CGPoint, _ b: CGPoint, _ mid: CGPoint, _ e: CGPoint,
                _ f: CGPoint, _ end: Double, _ palette: [Int], _ edge: Double
            ) {
                var path = Path()
                path.move(to: p(x, l))
                path.addCurve(to: mid, control1: a, control2: b)
                path.addCurve(to: p(1.1, end), control1: e, control2: f)
                path.addLine(to: p(1.1, 1.15))
                path.addLine(to: p(-0.1, 1.15))
                path.closeSubpath()
                c.fill(path, with: linear(palette, p(0, 1), p(1, 0.45)))
                c.stroke(path, with: .color(Color.white.opacity(edge)), lineWidth: max(0.45, h * 0.005))
            }
            if night {
                for (x, y, r) in [
                    (0.15, 0.28, 1.1), (0.23, 0.44, 0.8), (0.58, 0.25, 0.7), (0.78, 0.36, 0.8),
                    (0.83, 0.15, 0.55), (0.69, 0.41, 0.6), (0.1, 0.12, 0.6),
                ] {
                    let d = h * 0.014 * r
                    c.fill(
                        Path(ellipseIn: CGRect(x: w * x, y: h * y, width: d, height: d)),
                        with: .color(.white.opacity(0.8)))
                }
                var moon = Path()
                moon.addArc(
                    center: p(0.37, 0.32), radius: h * 0.131, startAngle: .degrees(-80),
                    endAngle: .degrees(26), clockwise: true)
                let start = moon.currentPoint!
                let end = CGPoint(x: 0.37 * w + 0.02275 * h, y: 0.32 * h - 0.129 * h)
                moon.addCurve(
                    to: end, control1: CGPoint(x: start.x - 0.128 * h, y: start.y + 0.024 * h),
                    control2: CGPoint(x: end.x - 0.068 * h, y: end.y + 0.065 * h))
                moon.closeSubpath()
                c.fill(moon, with: linear([0xCCEEFF, 0xFFFFFF], p(0.36, 0.43), p(0.34, 0.18)))
            }
            ribbon(
                -0.1, night ? 0.58 : 0.22, p(0.24, 0.18), p(0.31, 0.88), p(0.63, 0.53), p(0.85, 0.29),
                p(0.87, 0.19), 0.14,
                night ? [0x2B43A4, 0x7947E8, 0xED90FE] : [0x163495, 0x00BFFA, 0xA6FFFE], 0.45)
            ribbon(
                -0.1, 0.68, p(0.26, 0.24), p(0.36, 0.93), p(0.70, 0.54), p(0.87, 0.36), p(0.97, 0.2), 0.35,
                night ? [0x049FF1, 0x49DDFA, 0xA273F4] : [0x066CDF, 0x0951E6, 0x6D32E8], 0.56)
            ribbon(
                -0.1, 0.9, p(0.22, 0.51), p(0.43, 0.95), p(0.67, 0.71), p(0.88, 0.5), p(1.01, 0.38), 0.47,
                night ? [0x09266E, 0x2135C6, 0x7025CA] : [0x0B2576, 0x6364FF, 0xFFC4F7], 0.4)
            ribbon(
                -0.1, 1.05, p(0.28, 0.64), p(0.47, 1.12), p(0.77, 0.81), p(0.97, 0.59), p(1.01, 0.53), 0.59,
                night ? [0x111648, 0x053FA8, 0x36AEFA] : [0x062EA4, 0x1C2FE5, 0x8A45FC], 0.24)
        }
    }
}
struct DeviceArt: View {
    let laptop: Bool
    let dark: Bool
    private var steel: LinearGradient {
        LinearGradient(
            colors: [
                Color(0x808597), Color(0xECEFF6), Color(0xB7BDCB), Color(0x9DA1AE), Color(0xD6DAE1),
                Color(0x878CA0),
            ], startPoint: .leading, endPoint: .trailing)
    }
    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse().fill(.black.opacity(0.18)).frame(width: laptop ? 184 : 118, height: 6).blur(radius: 3)
                .offset(y: 3)
            if !laptop {
                RoundedRectangle(cornerRadius: 3).fill(
                    LinearGradient(
                        colors: [Color(0x555A66), Color(0xB8BFCD), Color(0xECEFF5)], startPoint: .top,
                        endPoint: .bottom)
                ).frame(width: 34, height: 28)
                RoundedRectangle(cornerRadius: 2).fill(steel).frame(width: 66, height: 4)
            }
            let glass = RoundedRectangle(cornerRadius: laptop ? 7 : 6, style: .continuous)
            ZStack(alignment: .top) {
                Aurora(night: laptop)
                Color.black.opacity(dark ? 1 : 0)
                if laptop {
                    UnevenRoundedRectangle(bottomLeadingRadius: 3, bottomTrailingRadius: 3).fill(Color.black)
                        .frame(width: 21, height: 4)
                }
            }
            .clipShape(glass)
            .padding(laptop ? 3.5 : 4)
            .background(glass.fill(Color(0x11131C)))
            .overlay(glass.strokeBorder(steel, lineWidth: 1))
            .frame(width: laptop ? 166 : 212, height: laptop ? 108 : 122)
            .shadow(color: .black.opacity(0.18), radius: 5, y: 4)
            .padding(.bottom, laptop ? 4 : 21)
            if laptop {
                UnevenRoundedRectangle(bottomLeadingRadius: 7, bottomTrailingRadius: 7)
                    .fill(steel).frame(width: 196, height: 6)
                    .overlay(alignment: .top) {
                        Capsule().fill(.black.opacity(0.21)).frame(width: 28, height: 2.6)
                    }
                    .shadow(color: .black.opacity(0.13), radius: 1, y: 1)
            }
        }.frame(width: 224, height: 148, alignment: .bottom)
    }
}

struct DeviceMap: View {
    @ObservedObject var model: InnerGlow
    @Binding var demo: Bool
    @Environment(\.colorScheme) var scheme
    private func device(_ screen: DisplayInfo?, _ laptop: Bool) -> some View {
        VStack(spacing: 9) {
            DeviceArt(laptop: laptop, dark: laptop && (demo || model.idle.covered))
                .opacity(screen == nil ? 0.52 : 1)
                .animation(
                    model.fade && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                        ? .easeInOut(duration: 0.5) : nil, value: demo)
            VStack(spacing: 4) {
                Text(
                    laptop
                        ? model.t("MacBook 内屏", "Built-in Display")
                        : (screen?.name ?? model.t("外接显示器", "External Display"))
                )
                .lineLimit(1).font(.system(size: 14, weight: .semibold))
                if let s = screen {
                    let role =
                        s.mirrored
                        ? model.t("镜像", "Mirrored")
                        : s.isMain ? model.t("主屏幕", "Main") : model.t("扩展屏", "Extended")
                    Text(role + "  ·  " + s.pixels).monospacedDigit().foregroundStyle(.secondary)
                } else {
                    Text(model.t("未连接", "Not active")).foregroundStyle(.secondary)
                }
            }.font(.system(size: 12)).frame(width: 233)
        }
    }
    var body: some View {
        let mac = model.screens.first { $0.builtIn }
        let monitor = model.screens.first { !$0.builtIn && $0.isMain } ?? model.screens.first { !$0.builtIn }
        HStack(alignment: .bottom, spacing: 24) {
            if (mac?.x ?? -1) <= (monitor?.x ?? 1) {
                device(mac, true)
                device(monitor, false)
            } else {
                device(monitor, false)
                device(mac, true)
            }
        }
        .frame(maxWidth: .infinity).padding(.top, 13).padding(.bottom, 19)
        .background(
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(0x2B3046), Color(0x28282F)]
                    : [Color(0xE5EEFF), Color(0xF3F5FE), Color(0xFCFCFE)], startPoint: .topLeading,
                endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.primary.opacity(0.065)))
    }
}
