import AVFoundation
import AppKit

// A nonactivating window. No window focus or extra Spaces.
final class WallpaperWindow: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    init(on s: NSScreen) {
        super.init(
            contentRect: s.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
            defer: false)
        isReleasedWhenClosed = false
        isFloatingPanel = false
        hidesOnDeactivate = false
        isOpaque = true
        backgroundColor = .black
        hasShadow = false
        ignoresMouseEvents = true
        isMovable = false
        isExcludedFromWindowsMenu = true
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        setFrame(s.frame, display: false)
    }
}

enum Playback: Int, CaseIterable {
    case smooth = 60
    case economy = 30
    case original = 0
    var limit: UInt64 { self == .economy ? 2 : 3 }
}

protocol RunningVideo: AnyObject {
    func start()
    func stop()
}

// Pass the entire file to AVFoundation, without selecting temporal layers.
final class NativeStream: RunningVideo {
    private let player = AVPlayer()
    private let layer: AVPlayerLayer
    private let clip: Aerial
    private let fail: (String) -> Void
    private var end: NSObjectProtocol?
    private var error: NSKeyValueObservation?
    private var active = false
    init(_ clip: Aerial, layer: AVPlayerLayer, fail: @escaping (String) -> Void) {
        self.clip = clip
        self.layer = layer
        self.fail = fail
    }
    func start() {
        active = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        player.allowsExternalPlayback = false
        player.isMuted = true
        player.actionAtItemEnd = .pause
        let item = AVPlayerItem(url: clip.url)
        error = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            if item.status == .failed {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self, self.active else { return }
                    self.fail("原片无法播放，请尝试其他航拍")
                }
            }
        }
        end = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main
        ) { [weak self] _ in
            guard let self = self, self.active else { return }
            self.player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] ok in
                DispatchQueue.main.async { [weak self] in
                    guard ok, let self = self, self.active else { return }
                    self.player.play()
                }
            }
        }
        layer.player = player
        player.replaceCurrentItem(with: item)
        player.play()
    }
    func stop() {
        active = false
        if let end = end {
            NotificationCenter.default.removeObserver(end)
            self.end = nil
        }
        error?.invalidate()
        error = nil
        player.pause()
        layer.player = nil
        player.replaceCurrentItem(with: nil)
    }
}

// Retain whole HEVC temporal layers in decode order. The renderer uses
// presentation times to reorder B pictures. Never display them on arrival.
func keepPicture(_ sample: CMSampleBuffer, limit: UInt64) -> Bool {
    guard let buffer = CMSampleBufferGetDataBuffer(sample) else { return false }
    let size = CMBlockBufferGetDataLength(buffer)
    var offset = 0
    while offset + 6 <= size {
        var header: UInt64 = 0
        guard
            CMBlockBufferCopyDataBytes(buffer, atOffset: offset, dataLength: 6, destination: &header) == noErr
        else { return false }
        let h = UInt64(bigEndian: header)
        let length = Int(h >> 32)
        guard length >= 2, length <= size - offset - 4 else { return false }
        let kind = (h >> 25) & 63
        if kind < 32 { return (1...limit).contains((h >> 16) & 7) }
        offset += 4 + length
    }
    return false
}

final class AerialStream: RunningVideo {
    private let work = DispatchQueue(label: "org.innerglowapp.InnerGlow.reader", qos: .userInitiated)
    private let renderer: AVSampleBufferVideoRenderer
    private let clip: Aerial
    private var asset: AVURLAsset?
    private var track: AVAssetTrack?
    private var reader: AVAssetReader?
    private var output: AVAssetReaderTrackOutput?
    private var timer: DispatchSourceTimer?
    private let sync = AVSampleBufferRenderSynchronizer()
    private let mode: Playback
    private var started = false
    private var peak = -1.0
    private var offset = CMTime.zero
    private var framePeriod = 1.0 / 60
    private var lastClock = -1.0
    private var lastFrame = 0
    private var waiting = 0
    private var frames = 0
    private var loops = 0
    private var halted = false
    private let failure: (String) -> Void
    init(
        _ clip: Aerial, layer: AVSampleBufferDisplayLayer, mode: Playback, failure: @escaping (String) -> Void
    ) {
        self.clip = clip
        self.mode = mode
        self.renderer = layer.sampleBufferRenderer
        sync.addRenderer(renderer)
        sync.delaysRateChangeUntilHasSufficientMediaData = true
        self.failure = failure
    }
    func start() {
        let asset = AVURLAsset(url: clip.url)
        Task { [weak self] in
            guard let self = self else { return }
            guard let t = try? await asset.loadTracks(withMediaType: .video).first,
                let fps = try? await t.load(.nominalFrameRate), (238...241).contains(fps),
                let f = try? await t.load(.formatDescriptions).first,
                CMFormatDescriptionGetMediaSubType(f) == kCMVideoCodecType_HEVC
            else {
                self.unsupported()
                return
            }
            self.begin(asset, t, f, fps)
        }
    }
    private func unsupported() {
        work.async { [weak self] in
            guard let self = self, !self.halted else { return }
            self.fail("此航拍的编码不受支持")
        }
    }
    private func begin(_ asset: AVURLAsset, _ t: AVAssetTrack, _ f: CMFormatDescription, _ fps: Float) {
        work.async { [weak self] in
            guard let self = self, !self.halted else { return }
            var nalLength: Int32 = 0
            var count = 0
            guard
                CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
                    f, parameterSetIndex: 0, parameterSetPointerOut: nil, parameterSetSizeOut: nil,
                    parameterSetCountOut: &count, nalUnitHeaderLengthOut: &nalLength) == noErr, nalLength == 4
            else {
                self.fail("无法识别此航拍的帧格式")
                return
            }
            self.asset = asset
            self.track = t
            guard self.open() else {
                self.fail("无法读取航拍原片")
                return
            }
            let clock = DispatchSource.makeTimerSource(queue: self.work)
            self.framePeriod = (self.mode == .economy ? 8.0 : 4.0) / Double(fps)
            clock.schedule(deadline: .now(), repeating: .milliseconds(16), leeway: .milliseconds(2))
            clock.setEventHandler { [weak self] in autoreleasepool { self?.step() } }
            self.timer = clock
            clock.resume()
        }
    }
    private func open() -> Bool {
        guard let asset = asset, let track = track, let next = try? AVAssetReader(asset: asset) else {
            return false
        }
        let out = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        out.alwaysCopiesSampleData = false
        guard next.canAdd(out) else { return false }
        next.add(out)
        guard next.startReading() else { return false }
        output = out
        reader = next
        lastFrame = frames
        return true
    }
    private func retimed(_ sample: CMSampleBuffer) -> CMSampleBuffer? {
        if loops == 0 { return sample }
        let pts = CMTimeAdd(offset, sample.presentationTimeStamp)
        let dts = sample.decodeTimeStamp
        var t = CMSampleTimingInfo(
            duration: sample.duration, presentationTimeStamp: pts,
            decodeTimeStamp: dts.isValid ? CMTimeAdd(offset, dts) : .invalid)
        var copy: CMSampleBuffer?
        let rc = CMSampleBufferCreateCopyWithNewTiming(
            allocator: nil, sampleBuffer: sample, sampleTimingEntryCount: 1, sampleTimingArray: &t,
            sampleBufferOut: &copy)
        return rc == noErr ? copy : nil
    }
    private func step() {
        guard !halted else { return }
        if renderer.status == .failed || renderer.requiresFlushToResumeDecoding {
            fail("系统解码暂停，请重新播放")
            return
        }
        let now = sync.currentTime().seconds
        if started && (now <= lastClock || peak < now - 0.5) { waiting += 1 } else { waiting = 0 }
        if waiting > 250 {
            fail("播放超时，请重新播放")
            return
        }
        lastClock = now
        // Keep a short queue. Sleep, lock, occlusion and power changes release it.
        // The timer feeds the queue only. The media clock chooses the display time.
        var scans = 0
        while peak < now + 0.150 && renderer.isReadyForMoreMediaData && scans < 256 {
            scans += 1
            guard let buf = output?.copyNextSampleBuffer() else {
                guard reader?.status == .completed, frames > lastFrame else {
                    fail("航拍读取中断")
                    return
                }
                loops += 1
                offset = CMTime(seconds: peak + framePeriod, preferredTimescale: 600000)
                guard open() else {
                    fail("无法重新打开原片")
                    return
                }
                continue
            }
            guard keepPicture(buf, limit: mode.limit) else { continue }
            guard let timed = retimed(buf) else {
                fail("无法衔接航拍片段")
                return
            }
            let pts = timed.presentationTimeStamp.seconds
            guard pts.isFinite else {
                fail("视频时间无效")
                return
            }
            peak = max(peak, pts)
            renderer.enqueue(timed)
            frames += 1
        }
        if !started && frames > 0 {
            let first = CMTimeAdd(
                CMClockGetTime(CMClockGetHostTimeClock()), CMTime(value: 125, timescale: 1000))
            sync.setRate(1, time: .zero, atHostTime: first)
            started = true
        }
    }
    private func finish() {
        halted = true
        sync.rate = 0
        timer?.cancel()
        timer = nil
        reader?.cancelReading()
        output = nil
        reader = nil
        track = nil
        asset = nil
        renderer.flush(removingDisplayedImage: true, completionHandler: nil)
    }
    private func fail(_ message: String) {
        finish()
        let callback = failure
        DispatchQueue.main.async { callback(message) }
    }
    func stop() { work.async { [self] in finish() } }
}
