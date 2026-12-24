import SwiftUI

/// Exists only during a settings session. Closing or hiding this tab immediately
/// drops the timer and IOKit connection. No persistent history or helper process.
final class EnergySession: ObservableObject {
    @Published private(set) var readings = [Double]()
    @Published private(set) var unavailable = false
    private var source: PowerMeter?
    private var timer: Timer?
    var active: Bool { timer != nil }
    func start() {
        guard timer == nil else { return }
        readings.removeAll(keepingCapacity: true)
        source = PowerMeter()
        unavailable = false
        guard sample() else { return }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in _ = self?.sample() }
        timer.tolerance = 0.25
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
    @discardableResult private func sample() -> Bool {
        guard let x = source?.readWatts() else {
            unavailable = true
            stop()
            return false
        }
        readings = Array((readings + [x]).suffix(30))
        return true
    }
    func stop() {
        timer?.invalidate()
        timer = nil
        source = nil
    }
    deinit { stop() }
}

struct EnergyPlot: View {
    let values: [Double]
    var body: some View {
        Canvas { ctx, size in
            let w = size.width - 13
            let h = size.height - 16
            let limit = max(5, ceil((values.max() ?? 0) * 1.1 / 5) * 5)
            for i in 0...3 {
                var grid = Path()
                let y = h * CGFloat(i) / 3 + 8
                grid.move(to: CGPoint(x: 6, y: y))
                grid.addLine(to: CGPoint(x: w + 6, y: y))
                ctx.stroke(
                    grid, with: .color(.secondary.opacity(0.18)),
                    style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
            }
            func point(_ i: Int) -> CGPoint {
                CGPoint(x: 6 + w * CGFloat(30 - values.count + i) / 29, y: 8 + h * (1 - values[i] / limit))
            }
            if values.count > 0 {
                var line = Path()
                line.move(to: point(0))
                for i in values.indices.dropFirst() {
                    let p = point(i - 1)
                    let q = point(i)
                    let dx = (q.x - p.x) / 2
                    line.addCurve(
                        to: q, control1: CGPoint(x: p.x + dx, y: p.y), control2: CGPoint(x: q.x - dx, y: q.y))
                }
                let tip = point(values.count - 1)
                var area = line
                area.addLine(to: CGPoint(x: tip.x, y: h + 8))
                area.addLine(to: CGPoint(x: point(0).x, y: h + 8))
                area.closeSubpath()
                ctx.fill(
                    area,
                    with: .linearGradient(
                        Gradient(colors: [.teal.opacity(0.32), .teal.opacity(0.02)]), startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: h)))
                ctx.stroke(
                    line, with: .color(.teal),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                ctx.fill(
                    Path(ellipseIn: CGRect(x: tip.x - 4, y: tip.y - 4, width: 8, height: 8)),
                    with: .color(.teal))
            }
        }.frame(height: 106)
    }
}
struct EnergyPage: View {
    @ObservedObject var m: InnerGlow
    @ObservedObject var energy: EnergySession
    private var values: [Double] { energy.readings }
    private var average: Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
    private func watts(_ value: Double?) -> String {
        if let value { return String(format: "%.1f W", value) }
        return "—"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(m.t("Mac 整机功率", "Mac System Power"), systemImage: "bolt.fill").font(.headline)
                            .foregroundStyle(.teal)
                        Spacer()
                        Text(m.battery ? m.t("电池供电", "Battery") : m.t("外接电源", "Power Adapter"))
                            .foregroundStyle(.secondary)
                    }
                    if energy.unavailable {
                        ContentUnavailableView(
                            m.t("传感器不可用", "Sensor unavailable"), systemImage: "waveform.slash",
                            description: Text(
                                m.t("这台 Mac 暂时无法提供整机功率。", "This Mac cannot report system power."))
                        ).frame(height: 177)
                    } else {
                        HStack(alignment: .firstTextBaseline) {
                            Text(watts(values.last)).font(
                                .system(size: 34, weight: .semibold, design: .rounded)
                            ).monospacedDigit()
                            Spacer()
                            Text(m.t("平均  ", "Average  ") + watts(average)).font(
                                .system(size: 13, weight: .medium)
                            ).monospacedDigit()
                        }
                        EnergyPlot(values: values)
                        HStack {
                            Text(m.t("最近 60 秒", "Last 60 seconds"))
                            Spacer()
                            Text(
                                energy.active
                                    ? m.t("每 2 秒采样", "Every 2 seconds") : m.t("采样已暂停", "Sampling paused"))
                        }.font(.caption).foregroundStyle(.secondary)
                    }
                }.padding(17)
            }
            SectionBox {
                Row(m.t("视频解码", "Video Decoding"), nil, "film.fill", .blue) {
                    Text(m.playing ? m.t("正在播放", "Playing") : m.t("已停止", "Stopped")).foregroundStyle(
                        .secondary)
                }
                Hairline()
                Row(m.t("低电量模式", "Low Power Mode"), nil, "battery.75percent", .green) {
                    Text(m.lowPower ? m.t("已开启", "On") : m.t("已关闭", "Off")).foregroundStyle(.secondary)
                }
            }
            Hint(
                m.t(
                    "读数来自 Mac 整机传感器，包含其他应用的功耗。仅在此页面位于前台时读取，离开页面即停止，不保存记录。",
                    "These estimates include all apps on your Mac. Sampling runs only while this page is in the foreground. No history is saved."
                ))
        }
    }
}
