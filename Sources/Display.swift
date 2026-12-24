import AppKit

struct DisplayInfo: Identifiable, Equatable {
    let id: CGDirectDisplayID
    let name: String
    let isMain: Bool
    let builtIn: Bool
    let mirrored: Bool
    let pixels: String
    let points: String
    let x: CGFloat

    init(_ screen: NSScreen) {
        id = screen.displayID
        name = screen.localizedName
        isMain = CGDisplayIsMain(id) != 0
        builtIn = screen.builtIn
        mirrored = screen.mirrored
        let mode = CGDisplayCopyDisplayMode(id)
        pixels =
            "\(mode?.pixelWidth ?? Int(screen.frame.width)) × \(mode?.pixelHeight ?? Int(screen.frame.height))"
        points = "\(Int(screen.frame.width)) × \(Int(screen.frame.height))"
        x = screen.frame.midX
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
    var builtIn: Bool { CGDisplayIsBuiltin(displayID) != 0 }
    var mirrored: Bool {
        CGDisplayIsInMirrorSet(displayID) != 0 || CGDisplayMirrorsDisplay(displayID) != kCGNullDirectDisplay
    }
    static func target() -> NSScreen? {
        let screens = NSScreen.screens
        let externalMain = screens.contains {
            !$0.builtIn && !$0.mirrored && CGDisplayIsMain($0.displayID) != 0
                && CGDisplayIsActive($0.displayID) != 0 && CGDisplayIsAsleep($0.displayID) == 0
        }
        return screens.first { s in
            ScreenState(
                isBuiltIn: s.builtIn, main: CGDisplayIsMain(s.displayID) != 0, mirrored: s.mirrored,
                active: CGDisplayIsActive(s.displayID) != 0 && CGDisplayIsAsleep(s.displayID) == 0,
                externalMain: externalMain
            ).eligible
        }
    }
}
