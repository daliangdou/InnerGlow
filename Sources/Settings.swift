import ServiceManagement
import SwiftUI

struct SectionBox<Content: View>: View {
    @Environment(\.colorScheme) private var appearance
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(appearance == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.89))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                    Color.primary.opacity(0.085)))
    }
}
struct Row<Control: View>: View {
    let title: String
    let note: String?
    let icon: String?
    let hue: Color
    let control: Control
    init(
        _ title: String, _ note: String? = nil, _ icon: String? = nil, _ hue: Color = .blue,
        @ViewBuilder _ control: () -> Control
    ) {
        self.title = title
        self.note = note
        self.icon = icon
        self.hue = hue
        self.control = control()
    }
    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).symbolRenderingMode(
                    .monochrome
                ).foregroundStyle(.white).frame(width: 28, height: 28).background(
                    hue.gradient, in: RoundedRectangle(cornerRadius: 7))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13.5, weight: .medium)).fixedSize(
                    horizontal: false, vertical: true)
                if let note {
                    Text(note).foregroundStyle(.secondary).font(.system(size: 12)).fixedSize(
                        horizontal: false, vertical: true
                    ).lineSpacing(1)
                }
            }
            Spacer(minLength: 4)
            control
        }.padding(.horizontal, 16).frame(minHeight: 31).padding(.vertical, 11)
    }
}
struct Hairline: View {
    var body: some View { Divider().padding(.leading, 16) }
}
struct Hint: View {
    let text: String
    init(_ value: String) { text = value }
    var body: some View {
        Text(text).font(.system(size: 12)).lineSpacing(3).foregroundStyle(.secondary).fixedSize(
            horizontal: false, vertical: true
        ).padding(.horizontal, 3)
    }
}
struct SettingsView: View {
    @ObservedObject var m: InnerGlow
    @ObservedObject var session: PanelSession
    @Environment(\.colorScheme) private var scheme
    private var area: Page { session.page }
    private var headerText: String {
        if m.legacy { return m.t("预览模式", "Preview mode") }
        if m.paused { return m.t("已暂停", "Paused") }
        if !m.canManage { return m.t("等待双屏", "Standby") }
        if m.activityLabel != nil { return m.t("已暂缓黑屏", "Blackout on hold") }
        return m.idle.covered ? m.t("内屏已遮黑", "Blacked out") : m.t("运行中", "Active")
    }
    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 197)
            Divider()
            VStack(alignment: .leading, spacing: 17) {
                HStack {
                    Text(area.title(m)).font(.system(size: 22, weight: .bold))
                    Spacer()
                    HStack(spacing: 6) {
                        Circle().fill(m.legacy ? Color.blue : (!m.canManage ? .orange : .green)).frame(
                            width: 7, height: 7)
                        Text(headerText).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                    }.padding(.vertical, 5).padding(.horizontal, 10).background(
                        .quaternary.opacity(0.48), in: Capsule())
                }.padding(.top, 28)
                switch area {
                case .displays: overview
                case .curtain: curtainSettings
                case .wallpaper: wallpaperSettings
                case .energy: EnergyPage(m: m, energy: session.energy)
                case .general: generalSettings
                }
                Spacer(minLength: 0)
            }.padding(.horizontal, 27).frame(
                maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading
            )
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 848, height: 580).ignoresSafeArea()
        .tint(Color(nsColor: .controlAccentColor))
        .environment(\.locale, Locale(identifier: m.chinese ? "zh-Hans" : "en"))
        .onChange(of: m.legacy) { _, _ in session.demo = false }
        .onChange(of: m.idle.covered) { _, _ in session.demo = false }
        .onChange(of: m.screens) { _, _ in session.demo = false }
        .onChange(of: session.page) { _, tab in
            session.demo = false
            session.custom = false
            if tab != .wallpaper { session.local = [] }
        }
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(
                    width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.title).font(.system(size: 17, weight: .semibold))
                    Text(m.t("InnerGlow 3.0.1", "Version 3.0.1")).font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }.padding(.top, 47).padding(.horizontal, 13).padding(.bottom, 22)
            VStack(spacing: 5) {
                ForEach(Page.allCases, id: \.rawValue) { page in
                    if page == .general { Divider().padding(.horizontal, 10).padding(.vertical, 7) }
                    Button {
                        session.page = page
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: page.icon).font(.system(size: 15, weight: .medium)).frame(
                                width: 23
                            )
                            .foregroundStyle(page == area ? Color.white : Color.accentColor)
                            Text(page.title(m)).font(
                                .system(size: 14, weight: page == area ? .semibold : .regular)
                            )
                            .foregroundStyle(page == area ? Color.white : Color.primary)
                            Spacer()
                        }.padding(.leading, 12).frame(height: 37)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(
                                    page == area
                                        ? Color.accentColor
                                        : (session.hovered == page ? Color.primary.opacity(0.06) : .clear))
                            )
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).onHover { inside in session.hovered = inside ? page : nil }
                        .accessibilityAddTraits(page == area ? .isSelected : [])
                }
            }.padding(.horizontal, 12)
            Spacer()
            Divider().padding(.horizontal, 18)
            Button(action: m.pause) {
                Label(
                    m.paused ? m.t("继续运行", "Resume") : m.t("暂停全部功能", "Pause All"),
                    systemImage: m.paused ? "play.circle" : "pause.circle"
                )
                .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).frame(
                    maxWidth: .infinity, alignment: .leading
                ).padding(.horizontal, 24).frame(height: 48).contentShape(Rectangle())
            }.buttonStyle(.plain).padding(.bottom, 7)
        }.frame(maxHeight: .infinity)
            .background(Color(nsColor: .underPageBackgroundColor).opacity(0.23))
            .background(SidebarBackground())
    }
    private func flip(_ label: String, _ value: Bool, _ set: @escaping (Bool) -> Void) -> some View {
        Toggle(label, isOn: Binding(get: { value }, set: set)).labelsHidden().toggleStyle(.switch)
            .controlSize(.regular).accessibilityLabel(label)
    }
    private var demoButton: some View {
        Button(action: { session.demo.toggle() }) {
            Label(
                session.demo ? m.t("恢复预览", "Reset Preview") : m.t("预览黑屏", "Preview"),
                systemImage: session.demo ? "sun.max" : "moon.stars")
        }.disabled(m.idle.covered).controlSize(.regular).help(
            m.t("只改变上方示意图，不控制实际屏幕。", "Only affects the illustration above."))
    }
    private var overview: some View {
        Group {
            DeviceMap(model: m, demo: $session.demo)
            SectionBox {
                Row(
                    m.t("内屏自动黑屏", "Auto-blackout"),
                    m.activityLabel ?? m.t("鼠标移回内屏时立即恢复", "Move the pointer back to restore the display."),
                    "moon.fill", .indigo
                ) {
                    Button {
                        session.page = .curtain
                    } label: {
                        HStack(spacing: 6) {
                            Text(m.duration(m.delay))
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(.secondary).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
                Hairline()
                Row(
                    m.t("动态壁纸", "Animated Wallpaper"),
                    m.wallpaperEnabled ? m.qualityLabel(m.mode) : m.t("使用系统桌面", "Using the system desktop"),
                    "photo.fill", .blue
                ) {
                    flip(m.t("播放动态壁纸", "Play wallpaper"), m.wallpaperEnabled, m.setWallpaper)
                }
            }
            if m.legacy {
                Row(
                    m.t("旧版正在运行", "Another version is running"),
                    m.t(
                        "预览只改变示意图。退出旧版后，3.0.1 将自动接管内屏。",
                        "Preview the illustration. Quit the old version to let 3.0.1 take over."),
                    "square.on.square", .blue
                ) { demoButton }
                .background(
                    Color.blue.opacity(scheme == .dark ? 0.16 : 0.075), in: RoundedRectangle(cornerRadius: 14)
                )
            } else if m.canManage {
                HStack {
                    demoButton
                    Spacer()
                    Button(
                        m.idle.covered ? m.t("恢复内屏", "Reveal Display") : m.t("立即黑屏", "Black Out Now"),
                        action: m.manualCurtain
                    )
                    .buttonStyle(.borderedProminent)
                    .help(m.t("将鼠标留在外接主屏上。", "Keep the pointer on the external display."))
                }
            } else {
                Row(
                    m.paused
                        ? m.t("所有功能已暂停", "All features paused")
                        : m.t("等待外接主屏和扩展内屏", "Waiting for an external main display"),
                    m.t("需要 MacBook 开盖，使用扩展桌面。", "Open the lid and use an extended desktop."), "display",
                    .gray
                ) {
                    if m.paused { Button(m.t("继续运行", "Resume"), action: m.pause) } else { displayLink }
                }.background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 14))
            }
            HStack {
                Text(m.t("分辨率按当前渲染像素显示", "Current rendering resolution")).foregroundStyle(.secondary)
                Spacer()
                if m.screens.count > 2 {
                    Menu(m.t("全部显示器", "All displays")) {
                        ForEach(m.screens) { s in Text(s.name + "  ·  " + s.pixels) }
                    }.fixedSize()
                }
                if m.canManage || m.legacy { displayLink.buttonStyle(.link) }
            }.font(.system(size: 12)).padding(.horizontal, 2)
        }
    }
    private var displayLink: some View {
        Button(m.t("显示器设置…", "Display Settings…")) {
            NSWorkspace.shared.open(
                URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension")!)
        }
    }
    private var delayChoices: [Int] { [15, 60, 180, 300, 600] }
    private var curtainSettings: some View {
        Group {
            SectionBox {
                Row(
                    m.t("自动黑屏", "Auto-blackout"),
                    m.t("鼠标离开内屏后开始计时", "Start the timer when the pointer leaves."), "moon.fill",
                    .indigo
                ) {
                    flip(m.t("自动黑屏", "Auto-blackout"), m.delay != 0) { on in
                        m.setDelay(on ? m.lastDelay : 0)
                        session.custom = false
                    }
                }
                if m.delay != 0 {
                    Hairline()
                    Row(m.t("等待时间", "Delay")) {
                        Picker(
                            "",
                            selection: Binding(
                                get: { session.custom || !delayChoices.contains(m.delay) ? -1 : m.delay },
                                set: { v in
                                    session.custom = v == -1
                                    if v > 0 { m.setDelay(v) }
                                    session.customNumber = String(m.delay)
                                })
                        ) {
                            ForEach(delayChoices, id: \.self) { Text(m.duration($0)).tag($0) }
                            Divider()
                            Text(m.t("自定…", "Custom…")).tag(-1)
                        }.labelsHidden().frame(width: 142).accessibilityLabel(m.t("等待时间", "Delay"))
                    }
                    if session.custom || !delayChoices.contains(m.delay) {
                        Hairline()
                        Row(m.t("自定等待时间", "Custom delay"), m.t("5 至 3600 秒", "5 to 3,600 seconds")) {
                            HStack(spacing: 7) {
                                TextField("", text: $session.customNumber).frame(width: 70)
                                    .multilineTextAlignment(.trailing).onSubmit(applyDelay)
                                    .onAppear { session.customNumber = String(m.delay) }
                                    .onChange(of: m.delay) { _, v in session.customNumber = String(v) }
                                    .accessibilityLabel(m.t("秒数", "Seconds"))
                                Text(m.t("秒", "sec")).foregroundStyle(.secondary)
                                Button(m.t("应用", "Apply"), action: applyDelay).disabled(
                                    !validDelay || Int(session.customNumber) == m.delay)
                            }
                        }
                    }
                    Hairline()
                    Row(
                        m.t("视频播放时保持亮屏", "Keep Awake During Playback"),
                        m.activityLabel
                            ?? m.t(
                                "内屏窗口请求保持亮屏时暂停计时，请求结束后重新计时。",
                                "Honor visible apps’ display requests. Restart the timer when they end."),
                        "play.rectangle.fill", .teal
                    ) {
                        flip(
                            m.t("视频播放时保持亮屏", "Keep awake during playback"), m.protectPlayback,
                            m.setProtectPlayback)
                    }
                }
                Hairline()
                Row(
                    m.t("渐暗过渡", "Fade to Black"),
                    m.t("用半秒渐暗，鼠标移回时立即恢复", "Dim over half a second and restore instantly.")
                ) {
                    flip(m.t("渐暗过渡", "Fade to black"), m.fade, m.setFade)
                }
            }
            SectionBox {
                Row(
                    m.t("全局快捷键", "Keyboard Shortcut"),
                    m.t("在外接屏上按下，切换黑屏和恢复", "Toggle blackout from the external display."), "keyboard", .gray
                ) {
                    Picker("", selection: Binding(get: { m.shortcut }, set: m.setShortcut)) {
                        Text(m.t("关闭", "Off")).tag(0)
                        ForEach(0..<CurtainShortcut.labels.count, id: \.self) { i in
                            Text(CurtainShortcut.labels[i]).tag(i + 1)
                        }
                    }.labelsHidden().frame(width: 142).accessibilityLabel(m.t("切换黑屏", "Toggle blackout"))
                }
            }
            if m.shortcutConflict {
                Hint(m.t("快捷键已被占用。请选择另一个组合。", "Shortcut in use. Choose another combination."))
                    .foregroundStyle(.orange)
            }
            Hint(
                m.t(
                    "黑屏时内屏仍在线，键盘和窗口仍可接收输入。系统的隐私提示可能继续显示。需要保护内容时，请使用系统锁屏。",
                    "The display remains connected. Windows still receive input and system privacy indicators may appear. Lock your Mac to protect your content."
                ))
        }
    }
    private var validDelay: Bool { (5...3600).contains(Int(session.customNumber) ?? 0) }
    private func applyDelay() { if validDelay, let x = Int(session.customNumber) { m.setDelay(x) } }
    private var wallpaperSettings: some View {
        Group {
            ZStack(alignment: .bottomLeading) {
                Aurora(night: true)
                LinearGradient(
                    colors: [.clear, .black.opacity(0.60)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.wallpaperEnabled ? m.t("苹果航拍", "Apple Aerials") : m.t("系统桌面", "System Desktop"))
                        .font(.system(size: 18, weight: .semibold))
                    Text(m.t("示意图 · 仅在内屏播放", "Illustration · Built-in display only")).font(.system(size: 12))
                        .opacity(0.84)
                }.padding(16).foregroundStyle(.white)
            }.frame(height: 133).clipShape(RoundedRectangle(cornerRadius: 16))
            SectionBox {
                Row(
                    m.t("播放动态壁纸", "Animated Wallpaper"),
                    m.t("关闭后保留自动黑屏，停止视频解码", "Turn off to stop decoding and keep auto-blackout."),
                    "photo.fill", .blue
                ) {
                    flip(m.t("播放动态壁纸", "Play wallpaper"), m.wallpaperEnabled, m.setWallpaper)
                }
                if m.wallpaperEnabled {
                    Hairline()
                    Row(m.t("航拍原片", "Local aerial")) {
                        Picker("", selection: Binding(get: { m.chosen ?? "" }, set: m.setAerial)) {
                            Text(m.t("跟随内屏墙纸", "Follow System Wallpaper")).tag("")
                            if let id = m.chosen, !session.local.contains(where: { $0.id == id }) {
                                Text(m.t("原片未下载", "File unavailable")).tag(id)
                            }
                            ForEach(session.local, id: \.id) { a in
                                Text(m.chinese ? a.name : a.englishName).tag(a.id)
                            }
                        }.labelsHidden().frame(width: 242).accessibilityLabel(m.t("航拍原片", "Aerial"))
                    }
                    Hairline()
                    Row(m.t("播放模式", "Playback")) {
                        Picker("", selection: Binding(get: { m.mode.rawValue }, set: m.setMode)) {
                            ForEach(Playback.allCases, id: \.rawValue) { q in
                                Text(m.qualityLabel(q)).tag(q.rawValue)
                            }
                        }.labelsHidden().frame(width: 242).accessibilityLabel(m.t("播放模式", "Playback"))
                    }
                    Hairline()
                    Row(m.t("使用电池时暂停播放", "Pause on Battery")) {
                        flip(m.t("电池节能", "Save battery"), m.economy, m.setEconomy)
                    }
                }
            }
            if let msg = m.message { Hint(msg).foregroundStyle(.orange) }
            Hint(
                m.t(
                    "仅使用本机已下载的航拍。黑屏、睡眠、低电量模式或桌面完全被遮住时停止播放。可在系统设置的「墙纸」中下载更多航拍。",
                    "Plays local aerials only. Blackout, sleep, Low Power Mode and a fully hidden desktop stop playback. Download aerials in System Settings → Wallpaper."
                ))
        }
        .onAppear { if m.wallpaperEnabled { session.local = Aerials.local() } }
        .onChange(of: m.wallpaperEnabled) { _, v in session.local = v ? Aerials.local() : [] }
    }
    private var generalSettings: some View {
        Group {
            SectionBox {
                Row(
                    m.t("登录时自动启动", "Open at Login"),
                    m.appInDiskImage
                        ? m.t(
                            "请将应用复制到应用程序文件夹后再打开。", "Copy the app into Applications and open it there first.")
                        : m.t("登录后在菜单栏运行，不打开设置窗口", "Run in the menu bar without opening Settings."), "power",
                    .green
                ) {
                    if m.loginStatus == .requiresApproval {
                        Button(m.t("允许登录启动…", "Review Login Items…")) { m.setLogin(true) }
                    } else {
                        flip(m.t("登录时启动", "Open at login"), m.loginOn, m.setLogin).disabled(
                            m.appInDiskImage || (m.legacy && !m.loginOn))
                    }
                }
                Hairline()
                Row(m.t("界面语言", "Language"), nil, "globe", .blue) {
                    Picker("", selection: Binding(get: { m.lang }, set: m.changeLanguage)) {
                        Text(m.t("跟随系统", "System Default")).tag(0)
                        Text("简体中文").tag(1)
                        Text("English").tag(2)
                    }.labelsHidden().frame(width: 162).accessibilityLabel(m.t("界面语言", "Language"))
                }
            }
            if m.legacy {
                Hint(
                    m.t(
                        "检测到旧版运行中。退出旧版后才能启用 3.0.1 登录启动。两个版本的登录设置互相独立。",
                        "Quit the previous version to enable this login item. Each version has its own login setting."
                    ))
            }
            SectionBox {
                Row(
                    m.t("系统隐私提示", "System Privacy Indicators"),
                    m.t(
                        "麦克风等系统提示可能仍会显示。在支持的系统版本上，可点应用详情检查控制权限的实时活动。",
                        "Some indicators stay visible. Supported macOS versions list Live Activities under app control details."
                    ), "hand.raised.fill", .blue
                ) {
                    Button(m.t("隐私设置…", "Privacy Settings…")) {
                        NSWorkspace.shared.open(
                            URL(
                                string:
                                    "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
                            )!)
                    }
                }
                Hairline()
                Row(
                    m.t("本机运行", "Local Only"),
                    m.t("不联网，不记录鼠标轨迹，不修改系统休眠计划。", "No network, pointer history or sleep overrides."),
                    "lock.fill", .teal
                ) { EmptyView() }
            }
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.title + " 3.0.1").font(.headline)
                    Text(m.t("试用版 · 构建 31", "Preview · Build 31")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(m.t("退出内屏流光 3", "Quit InnerGlow 3"), action: m.quit)
            }.padding(.top, 6)
        }
    }
}
