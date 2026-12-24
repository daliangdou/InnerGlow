import AppKit
import SwiftUI

final class PreferencesFrame: NSWindow {
    override func performKeyEquivalent(with e: NSEvent) -> Bool {
        if e.modifierFlags.intersection(.deviceIndependentFlagsMask) == [.command],
            let key = e.charactersIgnoringModifiers
        {
            if key == "w" {
                performClose(nil)
                return true
            }
            if key == "q" {
                NSApp.terminate(nil)
                return true
            }
            if ["a", "v", "c", "x", "z"].contains(key), let editor = firstResponder as? NSTextView {
                switch key {
                case "a": editor.selectAll(nil)
                case "v": editor.paste(nil)
                case "x": editor.cut(nil)
                case "c": editor.copy(nil)
                default: editor.undoManager?.undo()
                }
                return true
            }
        }
        return super.performKeyEquivalent(with: e)
    }
}

final class SettingsWindow: NSObject, NSWindowDelegate {
    let window: PreferencesFrame
    private let closed: () -> Void
    private let model: InnerGlow
    let session = PanelSession()
    init(_ owner: InnerGlow, closed: @escaping () -> Void) {
        self.closed = closed
        model = owner
        window = PreferencesFrame(
            contentRect: NSRect(x: 0, y: 0, width: 848, height: 580),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered,
            defer: false)
        super.init()
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        window.backgroundColor = .windowBackgroundColor
        window.delegate = self
        let hosting = NSHostingView(rootView: SettingsView(m: model, session: session))
        hosting.sizingOptions = []
        hosting.safeAreaRegions = []
        window.contentView = hosting
        window.setFrame(NSRect(x: 0, y: 0, width: 848, height: 580), display: false)
        setTitle()
        centerOnMainDisplay()
    }
    func centerOnMainDisplay() {
        guard let frame = NSScreen.screens.first(where: { CGDisplayIsMain($0.displayID) != 0 })?.visibleFrame
        else { return }
        window.setFrameOrigin(
            NSPoint(
                x: round(frame.midX - window.frame.width / 2), y: round(frame.midY - window.frame.height / 2))
        )
    }
    func setTitle() { window.title = model.title + " 3" }
    func present() {
        if window.isMiniaturized { window.deminiaturize(nil) }
        if !window.isVisible || window.screen?.builtIn == true && model.canManage { centerOnMainDisplay() }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        sync()
    }
    private func sync() {
        session.visible =
            window.isVisible && !window.isMiniaturized && window.occlusionState.contains(.visible)
            && window.isKeyWindow
    }
    func windowDidChangeOcclusionState(_ note: Notification) { sync() }
    func windowDidBecomeKey(_ note: Notification) {
        sync()
        model.objectWillChange.send()
    }
    func windowDidResignKey(_ note: Notification) { session.visible = false }
    func windowDidMiniaturize(_ note: Notification) { session.visible = false }
    func windowDidDeminiaturize(_ note: Notification) { sync() }
    func windowWillClose(_ note: Notification) {
        session.visible = false
        session.energy.stop()
        window.contentView = nil
        closed()
    }
}
enum Page: Int, CaseIterable {
    case displays, curtain, wallpaper, energy, general
    var icon: String {
        ["display.2", "moon.fill", "photo.on.rectangle.angled", "bolt.fill", "gearshape.fill"][rawValue]
    }
    func title(_ m: InnerGlow) -> String {
        switch self {
        case .displays: return m.t("显示器", "Displays")
        case .curtain: return m.t("自动黑屏", "Auto-blackout")
        case .wallpaper: return m.t("动态壁纸", "Wallpaper")
        case .energy: return m.t("能耗", "Energy")
        case .general: return m.t("通用", "General")
        }
    }
}
final class PanelSession: ObservableObject {
    @Published var page: Page = .displays { didSet { syncMeter() } }
    @Published var visible = false { didSet { syncMeter() } }
    @Published var demo = false
    @Published var custom = false
    @Published var customNumber = ""
    @Published var local = [Aerial]()
    @Published var hovered: Page?
    let energy = EnergySession()
    private func syncMeter() {
        if visible && page == .energy { energy.start() } else { energy.stop() }
    }
}
struct SidebarBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .sidebar
        v.blendingMode = .behindWindow
        v.state = .followsWindowActiveState
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}
