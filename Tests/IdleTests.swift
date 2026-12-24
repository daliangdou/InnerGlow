import AppKit

// Headless checks. Do not start NSApplication, create a window, install a
// movement observer or change the pointer position on the test machine.
@main
struct IdleTests {
    static func main() {
        let internalFrame = NSRect(x: -1512, y: 87, width: 1512, height: 993)
        let externalFrame = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let lowerFrame = internalFrame.offsetBy(dx: 0, dy: -internalFrame.height)
        let seam = NSPoint(x: 0, y: 700)
        let bottom = NSPoint(x: -100, y: 87)
        precondition(CurtainGeometry.contains(NSPoint(x: -1512, y: 1080), in: internalFrame))
        precondition(CurtainGeometry.contains(NSPoint(x: -0.5, y: 87.5), in: internalFrame))
        precondition(!CurtainGeometry.contains(seam, in: internalFrame))
        precondition(CurtainGeometry.contains(seam, in: externalFrame))
        precondition(!CurtainGeometry.contains(bottom, in: internalFrame))
        precondition(CurtainGeometry.contains(bottom, in: lowerFrame))
        precondition(!CurtainGeometry.contains(.zero, in: .zero))

        var timeout = AwayTimer(seconds: 5)
        func observe(_ point: NSPoint, at now: TimeInterval) -> Bool {
            timeout.observe(inside: CurtainGeometry.contains(point, in: internalFrame), now: now)
        }
        precondition(!observe(seam, at: 0))
        precondition(!observe(bottom, at: 4.999))
        precondition(observe(seam, at: 5))
        precondition(!observe(NSPoint(x: -700, y: 1080), at: 5.5))
        precondition(timeout.leftAt == nil)
        precondition(!observe(seam, at: 6))
        precondition(!observe(bottom, at: 10.9))
        precondition(observe(seam, at: 11))

        let idle = Inactivity()
        var notifications = 0
        idle.didChange = { _ in notifications += 1 }
        precondition(idle.fadeEnabled)
        idle.configure(screen: nil, seconds: 180)
        idle.reveal()
        idle.clear()
        idle.fadeEnabled = false
        idle.configure(screen: nil, seconds: 0, reset: true)
        idle.clear()
        precondition(!idle.covered && !idle.fullyCovered && notifications == 0)
        print("Passed screen seams, quick return, custom delay and inactive teardown.")
    }
}
