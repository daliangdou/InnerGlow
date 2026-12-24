import AVFoundation
import AppKit
import Combine
import IOKit.ps
import ServiceManagement

final class InnerGlow: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    let idle = Inactivity()
    private var hotkey = CurtainShortcut()
    private(set) var shortcutConflict = false
    private var panel: WallpaperWindow?
    private var stream: RunningVideo?
    private var movieLayer: CALayer?
    private var current: Aerial?
    private var status: NSStatusItem!
    private var blocked = Set<String>()
    private(set) var paused = false
    private(set) var legacy = false
    private(set) var screens = [DisplayInfo]()
    private var rebuilding = false
    private(set) var message: String?
    private(set) var battery = false
    private var configSources: [DispatchSourceFileSystemObject] = []
    private var update: DispatchWorkItem?
    private var powerSource: CFRunLoopSource?
    private var pendingWake: DispatchWorkItem?
    private var occlusion: NSObjectProtocol?
    private var applications: NSKeyValueObservation?
    private var settings: SettingsWindow?
    private let defaults = UserDefaults.standard
    var lang: Int { defaults.integer(forKey: "language") }
    var chinese: Bool { lang == 1 || (lang == 0 && Locale.preferredLanguages.first?.hasPrefix("zh") == true) }
    func t(_ zh: String, _ en: String) -> String { chinese ? zh : en }
    var title: String { t("内屏流光", "InnerGlow") }
    var mode: Playback { Playback(rawValue: defaults.object(forKey: "playRate") as? Int ?? 60) ?? .smooth }
    var delay: Int { Operation.normalized(seconds: defaults.object(forKey: "blackAfter") as? Int ?? 180) }
    var lastDelay: Int {
        max(5, Operation.normalized(seconds: defaults.object(forKey: "lastDelay") as? Int ?? 180))
    }
    var shortcut: Int {
        let x = defaults.integer(forKey: "shortcut")
        return (0...3).contains(x) ? x : 0
    }
    var fade: Bool { defaults.object(forKey: "fade") as? Bool ?? true }
    var protectPlayback: Bool { defaults.object(forKey: "protectPlayback") as? Bool ?? true }
    var activityLabel: String? {
        guard let owner = idle.keepingAwake, !idle.covered else { return nil }
        let name = owner.isEmpty ? t("应用", "An app") : String(owner.prefix(24))
        return t(name + " 正在保持内屏亮起", name + " is keeping the display awake")
    }
    var wallpaperEnabled: Bool { defaults.bool(forKey: "dynamicWallpaperEnabled") }
    var chosen: String? { defaults.string(forKey: "aerialID") }
    var economy: Bool { !defaults.bool(forKey: "allowOnBattery") }
    var lowPower: Bool { ProcessInfo.processInfo.isLowPowerModeEnabled }
    var inPowerSave: Bool { lowPower || (battery && economy) }
    var playing: Bool { stream != nil }
    var canManage: Bool { operation.mayControl }
    var operation: Operation {
        Operation(
            otherVersion: legacy, suspended: paused || !blocked.isEmpty,
            targetAvailable: NSScreen.target() != nil)
    }
    var loginStatus: SMAppService.Status { SMAppService.mainApp.status }
    var loginOn: Bool { loginStatus == .enabled }
    var appInDiskImage: Bool {
        (try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey]).volumeIsReadOnly) == true
    }
    var stateLine: String {
        if paused { return t("已暂停", "Paused") }
        if legacy { return t("预览模式 · 旧版正在运行", "Preview · Previous version running") }
        if !canManage { return t("等待双屏扩展", "Waiting for an extended display") }
        if idle.covered { return t("内屏已遮黑", "Built-in display is black") }
        if delay == 0 { return t("自动黑屏已关闭", "Auto-blackout is off") }
        if let activityLabel { return activityLabel }
        return t("移开鼠标后等待 ", "After pointer leaves · ") + duration(delay)
    }
    func duration(_ n: Int) -> String {
        if n == 0 { return t("关闭", "Off") }
        if n % 60 == 0 { return t("\(n/60) 分钟", "\(n/60) min") }
        if n < 60 { return t("\(n) 秒", "\(n) sec") }
        return t("\(n/60) 分 \(n%60) 秒", "\(n/60)m \(n%60)s")
    }
    func qualityLabel(_ m: Playback) -> String {
        switch m {
        case .smooth: return t("流畅 · 4K 60 帧", "Smooth · 4K 60 fps")
        case .economy: return t("节能 · 4K 30 帧", "Efficient · 4K 30 fps")
        case .original: return t("原片直放", "Original")
        }
    }
    func changeLanguage(_ index: Int) {
        defaults.set(index, forKey: "language")
        status.button?.toolTip = title + " 3"
        settings?.setTitle()
        objectWillChange.send()
    }
    func setDelay(_ value: Int) {
        let n = Operation.normalized(seconds: value)
        guard n != delay else { return }
        if n > 0 { defaults.set(n, forKey: "lastDelay") }
        defaults.set(n, forKey: "blackAfter")
        configureCurtain()
        if !idle.covered && panel == nil && wallpaperEnabled { topology() }
        objectWillChange.send()
    }
    func setProtectPlayback(_ value: Bool) {
        defaults.set(value, forKey: "protectPlayback")
        idle.respectDisplayActivity = value
        objectWillChange.send()
    }
    func setFade(_ value: Bool) {
        defaults.set(value, forKey: "fade")
        idle.fadeEnabled = value
        objectWillChange.send()
    }
    func setShortcut(_ choice: Int) {
        defaults.set(choice, forKey: "shortcut")
        configureCurtain()
        objectWillChange.send()
    }
    func setWallpaper(_ value: Bool) {
        defaults.set(value, forKey: "dynamicWallpaperEnabled")
        topology()
    }
    func setAerial(_ value: String) {
        if value.isEmpty {
            defaults.removeObject(forKey: "aerialID")
        } else {
            defaults.set(value, forKey: "aerialID")
        }
        topology()
    }
    func setMode(_ value: Int) {
        defaults.set(value, forKey: "playRate")
        topology()
    }
    func setEconomy(_ value: Bool) {
        defaults.set(!value, forKey: "allowOnBattery")
        powerChanged()
    }
    func setLogin(_ value: Bool) {
        let service = SMAppService.mainApp
        do {
            if service.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            } else if value && !loginOn && !appInDiskImage {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else if !value && loginOn {
                try service.unregister()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = t("无法更改登录启动项", "Could not change the login item")
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        objectWillChange.send()
    }
    private static func isOther(_ x: NSRunningApplication) -> Bool {
        guard x.processIdentifier != ProcessInfo.processInfo.processIdentifier, !x.isTerminated else {
            return false
        }
        return x.bundleIdentifier?.lowercased().hasSuffix(".innerglow") == true
            && x.executableURL?.lastPathComponent == "InnerGlow"
    }
    private func checkOther() {
        let detected = NSWorkspace.shared.runningApplications.contains(where: Self.isOther)
        if detected != legacy {
            legacy = detected
            topology()
        }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        if let bundle = Bundle.main.bundleIdentifier,
            let other = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first(where: {
                $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
            })
        {
            other.activate(options: [])
            NSApp.terminate(nil)
            return
        }
        legacy = NSWorkspace.shared.runningApplications.contains(where: Self.isOther)
        applications = NSWorkspace.shared.observe(\.runningApplications, options: [.new]) {
            [weak self] _, _ in
            DispatchQueue.main.async { self?.checkOther() }
        }
        idle.respectDisplayActivity = protectPlayback
        idle.activityChanged = { [weak self] in self?.objectWillChange.send() }
        idle.didChange = { [weak self] black in
            guard let self else { return }
            if black {
                self.stop()
                self.objectWillChange.send()
            } else {
                self.topology()
            }
        }
        hotkey.pressed = { [weak self] in self?.manualCurtain() }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image =
            NSImage(systemSymbolName: "moon.zzz", accessibilityDescription: title + " 3")
            ?? NSImage(systemSymbolName: "moon", accessibilityDescription: title)
        status.button?.toolTip = title + " 3"
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        let nc = NotificationCenter.default
        nc.addObserver(
            self, selector: #selector(topology), name: NSApplication.didChangeScreenParametersNotification,
            object: nil)
        let ws = NSWorkspace.shared.notificationCenter
        for (a, b, key) in [
            (NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification, "screens"),
            (NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification, "sleep"),
            (
                NSWorkspace.sessionDidResignActiveNotification,
                NSWorkspace.sessionDidBecomeActiveNotification, "otherSession"
            ),
        ] {
            ws.addObserver(forName: a, object: nil, queue: .main) { [weak self] _ in self?.block(key, true) }
            ws.addObserver(forName: b, object: nil, queue: .main) { [weak self] _ in self?.block(key, false) }
        }
        let dist = DistributedNotificationCenter.default()
        for (name, key, flag) in [
            ("screenIsLocked", "lock", true), ("screenIsUnlocked", "lock", false),
            ("screensaver.didstart", "saver", true), ("screensaver.didstop", "saver", false),
        ] {
            dist.addObserver(forName: Notification.Name("com.apple." + name), object: nil, queue: .main) {
                [weak self] _ in self?.block(key, flag)
            }
        }
        nc.addObserver(
            self, selector: #selector(powerChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        let context = Unmanaged.passUnretained(self).toOpaque()
        powerSource = IOPSNotificationCreateRunLoopSource(
            { ptr in
                if let ptr = ptr { Unmanaged<InnerGlow>.fromOpaque(ptr).takeUnretainedValue().powerChanged() }
            }, context)?.takeRetainedValue()
        if let p = powerSource { CFRunLoopAddSource(CFRunLoopGetMain(), p, .commonModes) }
        battery = onBattery()
        topology()
        let launchedAtLogin =
            NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword: keyAEPropData)?
            .enumCodeValue == keyAELaunchedAsLogInItem
        if !launchedAtLogin && !args.contains("--background") { showSettings() }
    }
    private func onBattery() -> Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let value = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue()
        else { return false }
        return value as String == kIOPSBatteryPowerValue
    }
    @objc private func powerChanged() {
        battery = onBattery()
        if (inPowerSave && panel != nil)
            || (canManage && !inPowerSave && wallpaperEnabled && panel == nil && !idle.covered
                && message == nil)
        {
            topology()
        } else {
            objectWillChange.send()
        }
    }
    private func configureWallpaperObservers(_ enabled: Bool) {
        if !enabled {
            update?.cancel()
            update = nil
            configSources.forEach { $0.cancel() }
            configSources.removeAll()
            return
        }
        guard configSources.isEmpty else { return }
        for url in [Aerials.store, Aerials.videos] {
            let fd = open(url.path, O_EVTONLY)
            if fd < 0 { continue }
            let events = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd, eventMask: [.write, .rename], queue: .main)
            events.setEventHandler { [weak self] in self?.reloadSoon() }
            events.setCancelHandler { close(fd) }
            events.resume()
            configSources.append(events)
        }
    }
    private func reloadSoon() {
        update?.cancel()
        let next = DispatchWorkItem { [weak self] in
            guard let self, self.canManage, self.wallpaperEnabled, !self.idle.covered,
                let s = NSScreen.target(), !self.inPowerSave
            else { return }
            if self.resolve(s)?.id != self.current?.id { self.topology() }
        }
        update = next
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: next)
    }
    private func resolve(_ s: NSScreen) -> Aerial? {
        let uuid = CGDisplayCreateUUIDFromDisplayID(s.displayID).takeRetainedValue()
        let display = CFUUIDCreateString(nil, uuid)! as String
        let wanted = chosen ?? Aerials.selected(on: display)
        return Aerials.local().first { $0.id == wanted }
    }
    private func block(_ key: String, _ flag: Bool) {
        if flag { blocked.insert(key) } else { blocked.remove(key) }
        topology()
        pendingWake?.cancel()
        if !flag && blocked.isEmpty {
            let item = DispatchWorkItem { [weak self] in
                if let self, self.panel == nil && !self.idle.covered { self.topology() }
            }
            pendingWake = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: item)
        }
    }
    private func releaseStream() {
        stream?.stop()
        stream = nil
        movieLayer?.removeFromSuperlayer()
        movieLayer = nil
    }
    private func stop() {
        if let token = occlusion {
            NotificationCenter.default.removeObserver(token)
            occlusion = nil
        }
        panel?.orderOut(nil)
        releaseStream()
        panel?.contentView = nil
        panel = nil
        current = nil
    }
    private func configureCurtain() {
        idle.fadeEnabled = fade
        idle.configure(screen: canManage ? NSScreen.target() : nil, seconds: delay)
        shortcutConflict = !hotkey.update(canManage ? shortcut : 0)
    }
    @objc func topology() {
        guard !rebuilding else { return }
        rebuilding = true
        defer {
            rebuilding = false
            objectWillChange.send()
        }
        stop()
        message = nil
        screens = NSScreen.screens.map(DisplayInfo.init)
        configureCurtain()
        configureWallpaperObservers(canManage && wallpaperEnabled)
        guard operation.mayPlay(enabled: wallpaperEnabled, lowPower: inPowerSave, covered: idle.covered),
            let s = NSScreen.target()
        else { return }
        guard let clip = resolve(s) else {
            message = t("请选择本机已下载的航拍。", "Select a downloaded aerial.")
            return
        }
        let desktop = CGWindowLevelForKey(.desktopWindow)
        guard desktop + 1 < CGWindowLevelForKey(.desktopIconWindow) else { return }
        let w = WallpaperWindow(on: s)
        w.level = NSWindow.Level(rawValue: Int(desktop + 1))
        let v = NSView(frame: NSRect(origin: .zero, size: s.frame.size))
        v.wantsLayer = true
        w.contentView = v
        panel = w
        current = clip
        let id = s.displayID
        occlusion = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: w, queue: .main
        ) { [weak self, weak w] _ in
            guard let self = self, let w = w, w === self.panel else { return }
            if w.screen?.displayID != id {
                self.stop()
                return
            }
            self.refreshVisibility()
        }
        w.orderFrontRegardless()
        refreshVisibility()
    }
    private func refreshVisibility() {
        defer { objectWillChange.send() }
        guard !legacy, wallpaperEnabled, !idle.fullyCovered, let w = panel, let v = w.contentView,
            let s = w.screen, w.isVisible, w.occlusionState.contains(.visible),
            let clip = current, blocked.isEmpty, !paused, !inPowerSave,
            s.builtIn, CGDisplayIsMain(s.displayID) == 0, !s.mirrored
        else {
            releaseStream()
            return
        }
        guard stream == nil else { return }
        let quality = mode
        let layer: CALayer
        let run: RunningVideo
        let onError: (String) -> Void = { [weak self, weak w] error in
            guard let self = self, let w = w, w === self.panel else { return }
            self.stop()
            self.message = self.t(error, "Cannot play this aerial. Try Original or another clip.")
            self.objectWillChange.send()

        }
        if quality == .original {
            let video = AVPlayerLayer()
            video.videoGravity = .resizeAspectFill
            layer = video
            run = NativeStream(clip, layer: video, fail: onError)
        } else {
            let video = AVSampleBufferDisplayLayer()
            video.videoGravity = .resizeAspectFill
            layer = video
            run = AerialStream(clip, layer: video, mode: quality, failure: onError)
        }
        layer.contentsScale = s.backingScaleFactor
        layer.frame = v.bounds
        layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        v.layer?.addSublayer(layer)
        movieLayer = layer
        stream = run
        run.start()
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        checkOther()
        @discardableResult func add(
            _ text: String, _ action: Selector? = nil, _ symbol: String? = nil, _ key: String = ""
        ) -> NSMenuItem {
            let item = NSMenuItem(title: text, action: action, keyEquivalent: key)
            if let symbol { item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
            item.target = self
            menu.addItem(item)
            return item
        }
        add(title + " 3.0.1")
        add(stateLine)
        menu.addItem(.separator())
        add(t("打开设置…", "Settings…"), #selector(showSettings), "gearshape", ",")
        if canManage {
            if idle.covered {
                add(t("恢复内屏", "Reveal Built-in Display"), #selector(manualCurtain), "sun.max")
            } else if let s = NSScreen.target(), !CurtainGeometry.contains(NSEvent.mouseLocation, in: s.frame)
            {
                add(t("立即让内屏黑屏", "Black Out Now"), #selector(manualCurtain), "moon")
            }
        }
        let timing = add(t("内屏自动黑屏", "Auto-blackout"), nil, "timer")
        let submenu = NSMenu()
        var values = [15, 60, 180, 300, 600, 0]
        if !values.contains(delay) { values.insert(delay, at: 0) }
        for n in values {
            let item = NSMenuItem(title: duration(n), action: #selector(selectDelay(_:)), keyEquivalent: "")
            item.target = self
            item.tag = n
            item.state = n == delay ? .on : .off
            submenu.addItem(item)
        }
        timing.submenu = submenu
        add(t("播放动态壁纸", "Animated Wallpaper"), #selector(toggleWallpaper)).state =
            wallpaperEnabled ? .on : .off
        if wallpaperEnabled {
            let quality = add(t("播放模式", "Playback"), nil, "film")
            let options = NSMenu()
            for q in Playback.allCases {
                let item = NSMenuItem(
                    title: qualityLabel(q), action: #selector(selectQuality(_:)), keyEquivalent: "")
                item.target = self
                item.tag = q.rawValue
                item.state = q == mode ? .on : .off
                options.addItem(item)
            }
            quality.submenu = options
        }
        menu.addItem(.separator())
        add(
            paused ? t("继续运行", "Resume") : t("暂停全部功能", "Pause All"), #selector(pause),
            paused ? "play" : "pause")
        add(t("退出内屏流光 3", "Quit InnerGlow 3"), #selector(quit), nil, "q")
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }
    @objc func showSettings() {
        if settings == nil {
            settings = SettingsWindow(self) { [weak self] in self?.settings = nil }
        }
        settings?.present()
    }
    @objc private func selectDelay(_ sender: NSMenuItem) { setDelay(sender.tag) }
    @objc private func selectQuality(_ sender: NSMenuItem) { setMode(sender.tag) }
    @objc private func toggleWallpaper() { setWallpaper(!wallpaperEnabled) }
    @objc func manualCurtain() {
        checkOther()
        guard canManage else { return }
        if idle.covered { idle.reveal() } else { idle.show() }
        objectWillChange.send()
    }
    @objc func pause() {
        paused.toggle()
        topology()
    }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ note: Notification) {
        idle.clear()
        stop()
        hotkey.update(0)
        if let p = powerSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), p, .commonModes) }
        configureWallpaperObservers(false)
        applications?.invalidate()
    }
}
