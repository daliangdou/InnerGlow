<p align="center">
  <img src="./Media/demo.gif" width="100%" alt="内屏流光 InnerGlow 演示。鼠标移到外接屏 3 分钟后，MacBook 内屏渐暗，移回即恢复。外接屏始终可用。">
</p>

<h1 align="center">内屏流光 · InnerGlow</h1>

<p align="center">
  <strong>专心用外接屏时，让 MacBook 内屏自动变黑。鼠标移回，画面立即恢复。</strong><br>
  A menu bar app that fades your MacBook display to black while you work on another screen.
</p>

<p align="center">
  <a href="https://github.com/daliangdou/InnerGlow/releases/download/v3.0.1/InnerGlow-3.0.1.dmg"><img src="./Media/download.png" width="306" alt="下载 3.0.1 安装包 · Download InnerGlow 3.0.1 DMG"></a>
</p>

<p align="center">
  Apple silicon · macOS 14.4+ · 4.83 MiB · <a href="./LICENSE">MIT</a><br>
  <a href="#安装与首次打开">安装与首次打开</a>　·　<a href="https://github.com/daliangdou/InnerGlow/releases/tag/v3.0.1">版本与校验文件</a>　·　<a href="#本地构建">本地构建</a>　·　<a href="#english">English</a>
</p>

> **首次打开前请注意**　3.0.1 仅使用本机临时签名，未使用 Developer ID 分发签名，也未经 Apple 公证。macOS 可能拦截下载的应用。请先阅读[安装说明](#安装与首次打开)，也可以[从源码构建](#本地构建)。
>
> **Before opening**　This build is ad hoc signed and has no Apple notarization. macOS may block it. See the [English guide](#english).

## 双屏怎么用

把外接显示器设为主屏，MacBook 内屏设为扩展屏。在外接屏上打字、开会、移动鼠标，都不会打断内屏的倒计时。上方动画用几秒钟演示了默认 3 分钟的等待过程。

| 显示器 · 浅色 | 自动黑屏 · 深色 |
| :---: | :---: |
| [![浅色界面，查看两块屏幕的分工，预览或立即黑屏](./Media/displays.png)](./Media/displays.png) | [![深色界面，调整等待时间、视频保持亮屏、渐暗过渡与快捷键](./Media/blackout.png)](./Media/blackout.png) |
| 查看主副屏，预览效果或立即黑屏 | 设置延时、视频保持亮屏和快捷键 |

- **离开内屏**　默认 3 分钟后用半秒渐暗至纯黑。等待时间可设为 5 秒至 1 小时，也可以关闭自动黑屏。过渡动画遵循系统的「减弱动态效果」设置。
- **在内屏看视频**　3.0.1 默认开启「视频播放时保持亮屏」。可见的播放器请求保持显示器唤醒时，程序暂停自动黑屏。请求结束后重新计时。
- **随时恢复**　将鼠标移回内屏，或从菜单栏恢复。也可在设置中选用全局快捷键，默认关闭。

**黑屏期间，内屏仍保持连接。** 窗口不会因为黑屏而挪到外接屏，原来获得焦点的窗口仍可能收到键盘输入。屏幕没有断电，系统隐私指示可能仍然可见。离开电脑时请用 macOS 锁屏保护内容。

## 安装与首次打开

1. 在搭载 Apple 芯片的 Mac 上[下载 InnerGlow-3.0.1.dmg](https://github.com/daliangdou/InnerGlow/releases/download/v3.0.1/InnerGlow-3.0.1.dmg)。请核对下载来源和下方校验值。此版本的最低系统目标为 macOS 14.4，未逐一验证所有机型和系统版本。
2. 打开磁盘映像，把「内屏流光 3」拖入「应用程序」。退出仍在运行的旧版本，然后从「应用程序」打开新版。
3. 如果 macOS 提示无法验证开发者或无法检查恶意软件，**仅在确认来源可信、文件一致后**，打开「系统设置 → 隐私与安全性」，向下找到刚才被拦截的项目，选择「仍要打开」并按提示确认。受管理的 Mac 可能不允许此操作。详见 [Apple 官方说明](https://support.apple.com/zh-cn/102445)。
4. 如果校验不一致、文件已损坏，或系统警告它会危害电脑，请停止安装。无需关闭系统安全防护。

<details>
<summary><strong>如何核对安装包的 SHA-256 校验值</strong></summary>

假设文件在「下载」文件夹且没有改名，在「终端」运行以下命令。

```sh
shasum -a 256 ~/Downloads/InnerGlow-3.0.1.dmg
```

将输出开头的 64 个字符与下方完整值逐一比对。也可下载[校验文件](https://github.com/daliangdou/InnerGlow/releases/download/v3.0.1/InnerGlow-3.0.1.dmg.sha256)。校验值相同只表明文件与发布的副本一致，无法证明开发者身份或软件安全性。

```text
e696507bcb71981edd38c44a2c3a614796e2744ea53f4b28f5615f2745470184
```

</details>

### 第一次试用

1. 在「系统设置 → 显示器」中确认外接屏是主屏、内屏是扩展屏。合盖、仅使用内屏、镜像显示或以内屏为主屏时，自动黑屏会停用。
2. 把设置窗口放到外接屏，打开「显示器」，点「立即黑屏」。把鼠标移回 MacBook 内屏，确认画面立即恢复。
3. 关闭设置窗口后，可点菜单栏的月亮图标重新打开。在「通用」里可以切换语言和开启「登录时自动启动」。登录启动默认关闭。卸载前先关闭登录启动，再退出并移除应用。

<details>
<summary><strong>从 2.3 升级</strong></summary>

若 2.3 正在运行，3.0.1 会进入预览模式，只在设置窗口里演示黑屏。此时自动黑屏、壁纸播放和快捷键均不会接管内屏。请先关闭旧版登录启动并退出旧版，再为新版本开启登录启动。两个版本的偏好设置互相独立。

</details>

<details>
<summary><strong>哪些视频能阻止自动黑屏？</strong></summary>

程序约每 3 秒检查一次系统的显示器保持唤醒请求。发起请求的应用在内屏上有可见窗口时，程序会取消原倒计时，并在设置页显示应用名称。收到新请求时，可以自动撤销程序触发的黑屏。手动黑屏优先。

当请求解除、窗口移出内屏、最小化或被普通窗口完全遮住后，如果鼠标仍在外接屏，程序从检测到变化时重新等待完整的设定时长。仅保持电脑运行的请求、单纯的音频播放和只在外接屏出现的窗口不会触发保护。

系统请求通常对应进程。如果同一个浏览器进程在两块屏幕各有一个窗口，可能无法确定播放内容属于哪个窗口。未发出显示请求、由不同进程发出请求、透明叠加层或特殊播放器也可能影响判断。此功能只控制内屏流光的黑色遮罩，不会阻止系统锁屏或睡眠。

</details>

## 资源与隐私

内屏流光在本机运行，不联网、不上传数据，不修改系统睡眠计划，也不申请阻止睡眠。为判断视频窗口是否在内屏可见，应用检查请求所属进程、窗口位置、层级与可见范围。不读取窗口标题，不保存窗口记录或指针轨迹，不录屏，也不使用摄像头和麦克风。

| 功能 | 工作方式 |
| --- | --- |
| 自动黑屏 | 通过鼠标移动事件和单次计时器判断离开时长，低频校验指针位置。快捷键仅注册选中的组合。 |
| 动态壁纸 | 默认关闭。可使用本机已有的苹果航拍，支持原片及兼容素材的 4K 60 帧或 30 帧播放。黑屏完成、睡眠、锁屏、桌面完全被遮挡或进入低电量模式时停止播放，电池供电时默认也会暂停。 |
| 能耗 | 仅在「能耗」页处于前台且可见时读取本机传感器，约每 2 秒一次，在内存中保留最近 30 个读数。显示值估算 Mac 整机功率，无法单独反映应用或面板的耗电量。 |

航拍目录、墙纸配置和 AppleSMC 的 PSTR 传感器接口可能随系统和机型变化。若功率不可读，能耗页会提示不可用。降帧播放需要带有兼容时间层的高帧率航拍，不兼容时可改为原片直放。源码与安装包均不附带苹果航拍。

## 本地构建

应用使用 SwiftUI 和 AppKit，只依赖系统框架。在 Apple 芯片 Mac 上安装近期版本的 Xcode 或 Xcode 命令行工具，然后在源码根目录运行以下命令。

```sh
zsh test.sh
zsh build.sh
open build
```

将生成的「内屏流光 3.app」复制到「应用程序」后再启动。构建脚本使用本机临时签名。

测试覆盖 32 种显示组合、64 种运行条件、视频与音频请求、跨屏和遮挡、屏幕交界、计时与状态恢复，并对全部 Swift 应用源码执行类型检查。测试不会创建遮罩或移动鼠标。可用 `swift Tools/MakeIcon.swift` 重绘图标，安装窗口背景由 `Tools/InstallerArt.swift` 绘制。

## English

InnerGlow is a native macOS menu bar utility for a MacBook with an external primary display. Leave the pointer on the external monitor for three minutes and the built-in display fades to black. Move back to restore it instantly. The animation above compresses the wait.

| Displays | Auto-blackout |
| :---: | :---: |
| [![The Displays panel in dark mode](./Media/displays-en.png)](./Media/displays-en.png) | [![Delay, playback protection and keyboard shortcut settings in light mode](./Media/blackout-en.png)](./Media/blackout-en.png) |

**Install** · [Download 3.0.1](https://github.com/daliangdou/InnerGlow/releases/download/v3.0.1/InnerGlow-3.0.1.dmg) for Apple silicon, macOS 14.4 or later. Compare the output of `shasum -a 256 ~/Downloads/InnerGlow-3.0.1.dmg` with the [published checksum](https://github.com/daliangdou/InnerGlow/releases/download/v3.0.1/InnerGlow-3.0.1.dmg.sha256). Open the disk image, drag the app to Applications, quit older versions and open the new copy.

**First launch** · The app uses an ad hoc signature. It lacks a Developer ID signature and Apple notarization. If macOS cannot verify the developer, use System Settings → Privacy & Security → Open Anyway only after trying to open the app and confirming that you trust the source and the checksum matches. Never override damage or malware alerts. See [Apple’s guide](https://support.apple.com/en-us/102445). To build locally with a recent Xcode toolchain, run `zsh test.sh` and `zsh build.sh` in the repository root.

**Try it** · Set the external display as the main one and extend the desktop to the built-in display. Switch to English in General. On the external screen, choose Displays → Black Out Now. Move the pointer back to reveal the panel. While 2.3 is running, the new version stays in preview mode. Quit 2.3 to try the actual blackout.

**Video playback** · Version 3.0.1 pauses the timer when an app visible on the built-in display requests that the display stay awake. The full delay restarts when the request ends. Apps with windows on both screens or players without display requests may be misidentified. Manual blackout takes priority.

**Privacy and power** · The overlay leaves the display connected and the Mac unlocked. A covered window may still take keyboard input, and system privacy indicators can remain visible. InnerGlow checks window geometry locally without recording the screen or sending telemetry. Optional local aerial playback and Open at Login default to off. Energy estimates whole-Mac power only while the page is active.

## License

[MIT](./LICENSE) © 2026 daliangdou
