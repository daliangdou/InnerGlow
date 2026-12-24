<img src="./Resources/AppIcon.png" width="108" alt="InnerGlow">

# 内屏流光 · InnerGlow 3.0.1

[English quick start](#english-quick-start) · [MIT License](./LICENSE)

内屏流光是一款用 SwiftUI 和 AppKit 编写的 Mac 菜单栏工具。当你用外接主屏工作时，鼠标离开 MacBook 内屏满 3 分钟，内屏会渐暗到黑色。鼠标移回来，内屏立刻恢复。继续在外接屏上工作不会打断计时。

## 快速上手

1. 在 Mac 的「系统设置 → 显示器」中，将外接显示器设为主屏，MacBook 内屏设为扩展副屏。合盖、仅使用内屏、镜像显示或以内屏为主屏时，自动黑屏会停用。
2. 按下方[本地构建](#本地构建)步骤生成应用。将「内屏流光 3.app」放入「应用程序」文件夹，退出仍在运行的旧版，再从新位置打开。
3. 打开「显示器」，将鼠标留在外接屏，点「立即黑屏」。将鼠标移回 MacBook，内屏应当立刻恢复。
4. 关闭设置后，可通过菜单栏的月亮图标重新打开。登录自启默认关闭，需要时请在「通用」里开启「登录时自动启动」。卸载前先关掉登录启动，再退出并移除应用。

**黑屏只遮挡画面。** 内屏仍在线，被遮住的窗口仍可能收到键盘输入。系统隐私指示可能出现在遮罩上方。需要保护内容时请使用 macOS 锁屏。

## 视频播放时保持亮屏

3.0.1 默认开启此功能，可在「自动黑屏」中关闭。程序约每 3 秒检查一次系统的显示器保持唤醒请求。发起请求的应用在内屏上有可见窗口时，会取消原倒计时，并在设置页显示应用名称。收到新请求时，可自动撤销程序触发的黑屏。手动黑屏优先，鼠标移回内屏或手动恢复即可。

应用解除显示请求、窗口移出内屏、最小化或被普通窗口完全遮住后，如果鼠标仍在外接屏，程序会从检测到的时刻重新等待完整的设定时长。仅保持电脑运行的请求、单纯的音频播放和只出现在外接屏的窗口不会触发保护。

系统提供的请求通常对应进程。一个浏览器进程同时在两块屏幕各有一个窗口时，可能无法确定播放内容属于哪个窗口。未发出显示请求、由不同进程发出请求、透明叠加层或特殊播放器也可能影响判断。此功能只控制本应用的黑色遮罩，不会阻止系统锁屏或睡眠。

### 从旧版升级

若内屏流光 2.3 正在运行，3.0.1 会进入预览模式，只在设置窗口里演示黑屏。此时自动黑屏、壁纸播放和快捷键均不会接管内屏。请先关闭旧版登录启动并退出旧版，再为新版本开启登录启动。两个版本的偏好设置互相独立。

## 资源与隐私

| 功能 | 工作方式 |
| --- | --- |
| 自动黑屏 | 用鼠标移动事件和单次计时器判断离开时间，低频校验鼠标位置。延时可设 5 秒至 1 小时，也可关闭。渐暗用时约半秒，可关闭，尊重系统「减弱动态效果」。 |
| 全局快捷键 | 默认关闭。可选三组预设组合键，只注册选定的快捷键。 |
| 动态壁纸 | 默认关闭。可选本地苹果航拍，支持原片及兼容素材的 4K 60 帧、4K 30 帧播放。黑屏完成、睡眠、锁屏、桌面完全被遮挡或进入低电量模式时停止播放，电池供电时默认也会暂停。 |
| 能耗 | 仅在「能耗」页处于前台且可见时读取本机传感器，约每 2 秒一次，只在内存保留最近 30 个读数。数值估算 Mac 整机功率，不能单独代表应用或显示面板。 |

应用不修改系统睡眠计划，不申请阻止睡眠。为匹配显示器，程序在本机检查请求所属进程、窗口位置、层级与可见范围，不读取窗口标题，不保存窗口记录。它不录屏、不保存指针轨迹、不使用摄像头或麦克风，也不联网或上传数据。

航拍目录、墙纸配置及 AppleSMC 的 PSTR 传感器接口可能随系统和机型而变化。若功率不可读，能耗页会提示不可用。降帧播放需要带有兼容时间层的高帧率航拍，遇到不兼容素材可以改为原片直放。源码和安装包均不附带苹果航拍。

## 本地构建

面向 Apple 芯片，最低构建目标 macOS 14.4。安装近期版本的 Xcode 或 Xcode 命令行工具后，在源码根目录运行以下命令。应用只依赖系统框架。

```sh
zsh test.sh
zsh build.sh
open build
```

测试脚本会检查 32 种显示组合、64 种运行条件、显示请求和纯音频的区别、跨屏和遮挡、屏幕交界、计时和状态恢复逻辑，并对全部 Swift 应用源码执行类型检查。测试本身不会创建遮罩，也不会移动鼠标。可用 `swift Tools/MakeIcon.swift` 重新绘制图标。安装窗口背景的绘图脚本为 `Tools/InstallerArt.swift`。

构建产物使用本机临时签名，未做 Developer ID 分发签名或 Apple 公证。从其他电脑下载的预编译版本可能无法直接打开。建议从源码构建。最低构建目标不代表所有机型和系统版本都已实测。

## English quick start

InnerGlow is a native macOS menu bar utility for MacBooks with an external primary display. It covers the extended built-in panel after the pointer has stayed away for three minutes. Move the pointer back to reveal it. The panel remains connected and the Mac stays unlocked. System privacy indicators may remain visible.

Version 3.0.1 honors active display-sleep requests from visible apps on the built-in display. When a request ends, the entire delay starts again. This is a process-level signal, so apps with windows on both monitors or players without display requests may be misidentified. Manual blackout still takes priority. The app reads window geometry locally without capturing images or audio.

On Apple silicon with macOS 14.4 or later and a recent Xcode toolchain, run `zsh test.sh` and `zsh build.sh` in the repository root. Copy the app from `build` to Applications before opening it and enabling Open at Login. Builds use an ad hoc signature and have not been notarized by Apple. While version 2.3 is running, Preview changes only the display illustration. Quit 2.3 to try the actual blackout. Use General to select English. Optional local aerial playback and login launch are off by default. The Energy page shows estimated whole-Mac power only while the page is active. No telemetry or video assets are bundled.

## License

[MIT](./LICENSE) © 2026 daliangdou
