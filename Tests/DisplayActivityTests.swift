import AppKit

@main
struct DisplayActivityTests {
    typealias W = DisplayActivity.Window
    typealias R = DisplayActivity.Record
    static func main() {
        let native: R = [
            "AssertLevel": 255, "AssertType": "NoDisplaySleepAssertion",
            "AssertionTrueType": "PreventUserIdleDisplaySleep", "AssertName": "Video Wake Lock",
        ]
        let onlyMusic: R = [
            "AssertLevel": 255, "AssertType": "NoIdleSleepAssertion", "AssertName": "Playing audio",
            "AssertionTrueType": "PreventUserIdleSystemSleep",
        ]
        let display: R = ["AssertType": "PreventUserIdleDisplaySleep", "AssertLevel": 1]
        let released: R = ["AssertType": "NoDisplaySleepAssertion", "AssertLevel": 0]
        let screen: R = ["AssertLevel": 255, "AssertType": "InternalPreventDisplaySleep"]
        let owners = DisplayActivity.displayOwners(
            [
                10: [native, onlyMusic], 11: [onlyMusic], 12: [display],
                13: [released], 14: [native], 15: [screen],
            ], excluding: 14)
        precondition(owners == [10, 12])
        let inner = CGRect(x: -1512, y: 0, width: 1512, height: 993)
        let dell = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let full = CGRect(x: -1512, y: 45, width: 1512, height: 948)
        func w(_ pid: Int32, _ rect: CGRect, _ layer: Int = 0, _ alpha: Double = 1) -> W {
            W(pid: pid, app: String(pid), rect: rect, layer: layer, alpha: alpha)
        }
        func active(_ windows: [W], _ rect: CGRect = inner) -> String? {
            DisplayActivity.visibleOwner(in: rect, owners: owners, windows: windows)
        }
        precondition(active([w(10, full)]) == "10")
        precondition(active([w(10, full)], dell) == nil)
        precondition(active([w(10, dell), w(11, full)]) == nil)
        precondition(active([w(10, dell.offsetBy(dx: -4, dy: 0))]) == nil)
        precondition(active([]) == nil)
        precondition(active([w(10, full, -1)]) == nil)
        precondition(active([w(10, full, 0, 0)]) == nil)
        precondition(active([w(10, CGRect(x: -1400, y: 0, width: 20, height: 20))]) == nil)
        precondition(active([w(15, inner, 26), w(10, full)]) == "10")
        precondition(active([w(15, inner), w(10, full)]) == nil)
        let half = inner.divided(atDistance: inner.width / 2, from: .minXEdge)
        precondition(active([w(14, half.slice), w(15, half.remainder), w(10, full)]) == nil)
        precondition(active([w(15, half.slice), w(10, full)]) == "10")
        precondition(
            active([w(12, CGRect(x: -700, y: 60, width: 320, height: 180), 3), w(15, inner)]) == "12")
        let upper = CGRect(x: 0, y: -993, width: 1512, height: 993)
        precondition(active([w(10, upper)], upper) == "10")
        precondition(active([w(10, dell)], upper) == nil)
        let noVideo = DisplayActivity.displayOwners([10: [onlyMusic, released]], excluding: 14)
        precondition(DisplayActivity.visibleOwner(in: inner, owners: noVideo, windows: [w(10, full)]) == nil)
        print(
            "Passed display requests, audio only, dual monitors, occlusion, floating video and hidden windows."
        )
    }
}
