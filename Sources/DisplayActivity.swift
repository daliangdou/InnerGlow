import AppKit
import IOKit.pwr_mgt

/// A display-sleep request belongs to an application, not to a particular
/// display. Match its process to a window on the current built-in Space.
/// Do not take a screenshot, read titles, subscribe to audio or create a lock.
enum DisplayActivity {
    typealias Record = [String: Any]
    struct Window {
        let pid: Int32
        let app: String
        let rect: CGRect
        let layer: Int
        let alpha: Double
    }

    static func displayOwners(_ groups: [NSNumber: [Record]], excluding ownPID: Int32) -> Set<Int32> {
        var owners = Set<Int32>()
        for (pid, records) in groups {
            for row in records {
                guard let level = row["AssertLevel"] as? NSNumber, level.intValue > 0 else { continue }
                let kind = row["AssertType"] as? String
                let effective = row["AssertionTrueType"] as? String
                guard
                    kind == "NoDisplaySleepAssertion" || kind == "PreventUserIdleDisplaySleep"
                        || effective == "PreventUserIdleDisplaySleep"
                else { continue }
                let owner = (row["AssertPID"] as? NSNumber)?.int32Value ?? pid.int32Value
                if owner > 0 && owner != ownPID { owners.insert(owner) }
            }
        }
        return owners
    }

    // Subtract an opaque foreground window, keeping just the still-visible strips.
    private static func remainder(_ r: CGRect, behind cover: CGRect) -> [CGRect] {
        let i = r.intersection(cover)
        if i.isNull || i.isEmpty { return [r] }
        return [
            CGRect(x: r.minX, y: r.minY, width: r.width, height: i.minY - r.minY),
            CGRect(x: r.minX, y: i.maxY, width: r.width, height: r.maxY - i.maxY),
            CGRect(x: r.minX, y: i.minY, width: i.minX - r.minX, height: i.height),
            CGRect(x: i.maxX, y: i.minY, width: r.maxX - i.maxX, height: i.height),
        ].filter { !$0.isEmpty }
    }

    // WindowServer lists windows front to back. Ignore desktop backgrounds,
    // menu bar overlays and small slivers straddling the edge of a display.
    static func visibleOwner(in screen: CGRect, owners: Set<Int32>, windows: [Window]) -> String? {
        guard !owners.isEmpty, !screen.isEmpty else { return nil }
        var front: [CGRect] = []
        for w in windows where w.layer >= 0 && w.alpha > 0.05 {
            let area = w.rect.intersection(screen)
            guard !area.isEmpty, !area.isNull else { continue }
            if owners.contains(w.pid), area.width >= 64, area.height >= 36 {
                var pieces = [area]
                for cover in front where !pieces.isEmpty && cover.intersects(area) {
                    pieces = pieces.flatMap { remainder($0, behind: cover) }
                }
                let exposed = pieces.reduce(CGFloat.zero) { $0 + $1.width * $1.height }
                if exposed >= 64 * 36 { return w.app }
            }
            // Floating controls and system overlays do not occlude the whole video.
            if w.layer == 0 && w.alpha >= 0.99 { front.append(area) }
        }
        return nil
    }

    static func holder(on display: CGDirectDisplayID) -> String? {
        autoreleasepool {
            var raw: Unmanaged<CFDictionary>?
            guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
                let groups = raw?.takeRetainedValue() as? [NSNumber: [Record]]
            else { return nil }
            let own = ProcessInfo.processInfo.processIdentifier
            let owners = displayOwners(groups, excluding: own)
            guard !owners.isEmpty else { return nil }
            // WindowServer and CGDisplayBounds use the same global upper-left origin.
            let bounds = CGDisplayBounds(display)
            guard
                let list = CGWindowListCopyWindowInfo(
                    [.optionOnScreenOnly, .excludeDesktopElements],
                    kCGNullWindowID) as? [Record]
            else { return nil }
            let windows: [Window] = list.compactMap { row in
                guard let pid = (row[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value, pid != own,
                    let layer = row[kCGWindowLayer as String] as? Int, layer >= 0,
                    layer == 0 || owners.contains(pid),
                    let rawRect = row[kCGWindowBounds as String] as? Record,
                    let rect = CGRect(dictionaryRepresentation: rawRect as CFDictionary),
                    rect.intersects(bounds)
                else { return nil }
                return Window(
                    pid: pid, app: row[kCGWindowOwnerName as String] as? String ?? "",
                    rect: rect, layer: layer, alpha: row[kCGWindowAlpha as String] as? Double ?? 1)
            }
            return visibleOwner(in: bounds, owners: owners, windows: windows)
        }
    }
}
