import AppKit

/// AppKit coordinates start at the lower left, but the top pixel belongs to
/// this screen. The opposing vertical edges must not both include the seam.
enum CurtainGeometry {
    static func contains(_ p: NSPoint, in frame: NSRect) -> Bool {
        p.x >= frame.minX && p.x < frame.maxX && p.y > frame.minY && p.y <= frame.maxY
    }
}

/// Movement notifications never intercept input. Only the low-frequency watchdog
/// and automatic transitions consult display activity. No screen content is read.
final class Inactivity {
    private var window: WallpaperWindow?
    private var watchdog: Timer?
    private var expiry: Timer?
    private var globalMovement: Any?
    private var localMovement: Any?
    private var targetID: CGDirectDisplayID?
    private var targetFrame = NSRect.zero
    private var deadline = AwayTimer(seconds: 180)
    var didChange: ((Bool) -> Void)?
    var activityChanged: (() -> Void)?
    private(set) var keepingAwake: String?
    private var automaticCover = false
    private var lastCheck = -Double.infinity
    var respectDisplayActivity = true {
        didSet {
            guard oldValue != respectDisplayActivity, targetID != nil else { return }
            checkDisplayActivity(force: true)
            observeCursor()
        }
    }
    var fadeEnabled = true
    var covered: Bool { window != nil }
    private(set) var fullyCovered = false

    private var instant: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var inside: Bool {
        CurtainGeometry.contains(NSEvent.mouseLocation, in: targetFrame)
    }

    // Caller owns playback teardown on topology changes, hence clear() does
    // not send an additional callback or restart the player.
    func configure(screen: NSScreen?, seconds: Int, reset: Bool = false) {
        let id = screen?.displayID
        let frame = screen?.frame ?? .zero
        if !reset, id == targetID, frame == targetFrame, TimeInterval(seconds) == deadline.seconds { return }
        clear()
        targetID = id
        targetFrame = frame
        deadline = AwayTimer(seconds: TimeInterval(seconds))
        guard id != nil, seconds > 0 else { return }
        startWatching()
        checkDisplayActivity(force: true)
        observeCursor()
    }

    func clear() {
        stopWatching()
        targetID = nil
        targetFrame = .zero
        removeCurtain()
        lastCheck = -Double.infinity
        keepingAwake = nil
        deadline.clear()
    }

    private func cancelCountdown() {
        expiry?.invalidate()
        expiry = nil
        deadline.clear()
    }

    // Treat an explicit blackout as a user override. Only an automatic curtain
    // may be removed in response to a newly visible display request.
    private func checkDisplayActivity(force: Bool = false) {
        guard let id = targetID, deadline.seconds > 0, !covered || automaticCover else { return }
        let now = instant
        guard force || now - lastCheck >= 2.2 else { return }
        lastCheck = now
        let owner = respectDisplayActivity ? DisplayActivity.holder(on: id) : nil
        guard owner != keepingAwake else { return }
        keepingAwake = owner
        cancelCountdown()
        if owner != nil && covered { reveal() }
        activityChanged?()
    }

    private func startWatching() {
        guard targetID != nil, covered || deadline.seconds > 0 else { return }
        if watchdog == nil {
            let movement: NSEvent.EventTypeMask = [
                .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
            ]
            globalMovement = NSEvent.addGlobalMonitorForEvents(matching: movement) { [weak self] _ in
                self?.observeCursor()
            }
            localMovement = NSEvent.addLocalMonitorForEvents(matching: movement) { [weak self] event in
                self?.observeCursor()
                return event
            }
        }
        // An infrequent fallback catches cursor warps and nested event tracking.
        // A separate one-shot timer handles the actual deadline.
        watchdog?.invalidate()
        let interval: TimeInterval = globalMovement == nil ? 0.15 : (covered ? 0.8 : 3.0)
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.covered && !self.validWindow {
                self.clear()
                self.didChange?(false)
                return
            }
            self.checkDisplayActivity()
            self.observeCursor()
        }
        timer.tolerance = interval * 0.12
        watchdog = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopWatching() {
        watchdog?.invalidate()
        watchdog = nil
        expiry?.invalidate()
        expiry = nil
        if let globalMovement { NSEvent.removeMonitor(globalMovement) }
        if let localMovement { NSEvent.removeMonitor(localMovement) }
        globalMovement = nil
        localMovement = nil
    }

    private func observeCursor() {
        guard targetID != nil else { return }
        if inside {
            if covered {
                reveal()
            } else if deadline.leftAt != nil {
                cancelCountdown()
            }
            return
        }
        // A move within any external display leaves the original deadline intact.
        guard !covered, deadline.seconds > 0, keepingAwake == nil, expiry == nil else { return }
        let now = instant
        if deadline.observe(inside: false, now: now) {
            // A video may have started since the last periodic check.
            checkDisplayActivity(force: true)
            if keepingAwake == nil { show(automatic: true) }
            return
        }
        let left = deadline.leftAt ?? now
        let timer = Timer(timeInterval: max(0.001, deadline.seconds - (now - left)), repeats: false) {
            [weak self] timer in
            guard let self = self, self.expiry === timer else { return }
            self.expiry = nil
            self.observeCursor()
        }
        timer.tolerance = 0.03
        expiry = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private var validWindow: Bool {
        guard let w = window, let id = targetID, w.screen?.displayID == id, w.frame == targetFrame else {
            return false
        }
        return CGDisplayIsActive(id) != 0 && CGDisplayIsBuiltin(id) != 0 && CGDisplayIsMain(id) == 0
            && CGDisplayIsInMirrorSet(id) == 0 && CGDisplayIsAsleep(id) == 0
    }

    func show(automatic: Bool = false) {
        guard !covered, let screen = NSScreen.target(), screen.displayID == targetID,
            screen.frame == targetFrame, !inside
        else { return }
        cancelCountdown()
        automaticCover = automatic
        if !automatic { keepingAwake = nil }
        let animate = fadeEnabled && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let w = WallpaperWindow(on: screen)
        w.backgroundColor = NSColor(deviceWhite: 0, alpha: 1)
        w.contentView = nil
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)))
        w.ignoresMouseEvents = true
        w.hasShadow = false
        w.alphaValue = animate ? 0 : 1
        window = w
        w.orderFrontRegardless()
        guard validWindow, !inside else {
            removeCurtain()
            deadline.clear()
            return
        }
        startWatching()
        guard animate else {
            finishCover(w)
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.5
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            w.animator().alphaValue = 1
        } completionHandler: { [weak self, weak w] in
            if let w { self?.finishCover(w) }
        }
    }

    private func finishCover(_ w: WallpaperWindow) {
        // A reveal, disconnect or replacement can cancel an in-flight fade.
        guard window === w, !fullyCovered else { return }
        if automaticCover && fadeEnabled {
            checkDisplayActivity(force: true)
            guard window === w else { return }
        }
        guard validWindow, !inside else {
            reveal()
            return
        }
        w.alphaValue = 1
        fullyCovered = true
        // Stop the old wallpaper only once the black window is fully opaque.
        didChange?(true)
    }

    func reveal() {
        guard covered else { return }
        removeCurtain()
        deadline.clear()
        if deadline.seconds > 0 {
            startWatching()
            checkDisplayActivity()
            observeCursor()
        } else {
            stopWatching()
        }
        didChange?(false)
    }

    private func removeCurtain() {
        window?.orderOut(nil)
        window = nil
        automaticCover = false
        fullyCovered = false
    }

    deinit { clear() }
}
