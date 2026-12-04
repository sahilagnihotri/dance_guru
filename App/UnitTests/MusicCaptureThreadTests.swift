import AVFoundation
import Foundation
import Testing
@testable import DanceGuru

/// The recording tap runs on AVAudioEngine's own thread. The simulator never runs the real mic tap, so
/// this installs the same tap on an offline engine and renders from a background queue, as the audio
/// thread does (the pattern of `AudioThreadTests`). A tap written main actor isolated stops the run.
@MainActor
struct MusicCaptureThreadTests {
    func render(buffers: Int, maxSeconds: Double, to url: URL) async throws -> (seconds: Double, level: Float, limit: Bool) {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let engine = AVAudioEngine()
        let tone = makeTone(format: format)
        engine.attach(tone)
        engine.connect(tone, to: engine.mainMixerNode, format: format)
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)

        let box = RecordingBox()
        try box.open(url, format: format, maxSeconds: maxSeconds)
        MicCapture.installTap(on: engine.mainMixerNode, format: format, box: box)
        try engine.start()
        let e = engine
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInteractive).async {
                let out = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 4096)!
                for _ in 0..<buffers { _ = try? e.renderOffline(4096, to: out) }
                done.resume()
            }
        }
        // The engine hands buffers to the tap after the render returns, so wait until they stop arriving.
        var last = -1.0
        for _ in 0..<100 {
            try await Task.sleep(for: .milliseconds(30))
            let now = box.seconds
            if now == last && now > 0 { break }
            last = now
        }
        let level = box.level
        let limit = box.reachedLimit
        engine.mainMixerNode.removeTap(onBus: 0)
        engine.stop()
        let seconds = try box.close()
        return (seconds, level, limit)
    }

    @Test func theTapWritesAPlayableFileOnTheAudioThread() async throws {
        let url = try MusicTestAudio.folder().appendingPathComponent("rec.m4a")
        let r = try await render(buffers: 22, maxSeconds: 480, to: url)
        // The offline tap hands over 100 ms buffers and trails the render (measured: 1.6 s of 2.04 s
        // rendered), so the check is that what reached the tap is in the file, not the render length.
        let rendered = Double(22 * 4096) / 44_100
        #expect(r.seconds > 0.7 * rendered && r.seconds <= rendered + 1e-9, "\(r.seconds) of \(rendered) seconds")
        #expect(r.level > 0.1, "the meter heard the tone: \(r.level)")
        #expect(!r.limit)
        // The closed file reads back at the length written.
        let back = try AudioFileReader.read(url)
        #expect(abs(back.seconds - r.seconds) < 0.01, "\(back.seconds) seconds on disk, \(r.seconds) written")
        let peak = back.samples.map(abs).max() ?? 0
        #expect(peak > 0.1, "the tone is in the file, peak \(peak)")
    }

    @Test func recordingStopsGrowingAtTheLimit() async throws {
        let url = try MusicTestAudio.folder().appendingPathComponent("cap.m4a")
        let r = try await render(buffers: 30, maxSeconds: 1, to: url)
        #expect(abs(r.seconds - 1) < 1e-9, "\(r.seconds)")
        #expect(r.limit)
        #expect(abs(AudioFileReader.duration(of: url) - 1) < 0.05)
    }

    struct MicBusy: Error {}

    /// An offline engine playing the tone into its mixer, the node the tap goes on.
    func toneEngine() throws -> (AVAudioEngine, AVAudioFormat) {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let engine = AVAudioEngine()
        let tone = makeTone(format: format)
        engine.attach(tone)
        engine.connect(tone, to: engine.mainMixerNode, format: format)
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        return (engine, format)
    }

    /// Renders `buffers` buffers of the offline engine from a background queue, as the audio thread does.
    func renderOnAudioThread(_ engine: AVAudioEngine, buffers: Int = 12) async {
        let e = engine
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInteractive).async {
                let out = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 4096)!
                for _ in 0..<buffers { _ = try? e.renderOffline(4096, to: out) }
                done.resume()
            }
        }
    }

    /// Live naming (DG-50): the tap also feeds a live namer, and its answer arrives on the audio thread.
    /// The callback the model hands over must not be main actor isolated, or Swift 6 stops the app.
    /// The recording is unharmed and the model hears the match. Goes through `MicCapture.start`, the
    /// production path, which hands the namer to the box.
    ///
    /// The model's capture is given the microphone permission outright (DG-134). With the default it read
    /// the device's real permission, so on a simulator where it was never granted the start was refused
    /// (`isRecording` false) or waited on a permission prompt nobody answers (one run hung for 20 minutes).
    /// The time limit is a backstop so a later hang fails the test instead of stalling the run.
    @Test(.timeLimit(.minutes(1)))
    func theLiveNamerIsFedAndAnswersOnTheAudioThread() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("live.m4a")
        let namer = FakeLiveNamer(matchAfterBuffers: 3)
        let capture = SynthCapture(permission: { .granted }, request: { true })
        let m = SongRecordingModel(capture: capture, matcher: FakeMatcher(), files: SongFiles(folder: url.deletingLastPathComponent()),
                                   liveNamer: namer)
        await m.start()
        try #require(m.isRecording, "the model did not start recording (state \(m.state)), so the live namer cannot be checked")
        #expect(namer.began == 1)

        let wrapped = OfflineToneEngine(engine, format: format)
        let mic = MicCapture(engine: wrapped, center: NotificationCenter())
        mic.liveNamer = namer
        try mic.start(to: url)
        await renderOnAudioThread(engine)
        for _ in 0..<100 where m.liveMatch == nil { try await Task.sleep(for: .milliseconds(30)) }
        let seconds = try await mic.stop()
        #expect(m.liveMatch == FakeMatcher.testTango, "the model heard the match the audio thread raised")
        #expect(namer.buffers >= 3, "the namer got the buffers: \(namer.buffers)")
        #expect(seconds > 0.3, "the recording itself is unharmed: \(seconds) s")
        await m.cancel()
    }

    /// A start that fails (the microphone held by a call) must leave no tap, no tee and no file behind: the
    /// dancer's next try installs its own tap, and a second tap on a bus stops the app. Drives `MicCapture.start`.
    @Test func aFailedStartTakesItsTapOffAgain() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("failed.m4a")
        let wrapped = OfflineToneEngine(engine, format: format)
        wrapped.failStart = true
        let mic = MicCapture(engine: wrapped, center: NotificationCenter())
        let namer = FakeLiveNamer()
        mic.liveNamer = namer
        #expect(throws: MicBusy.self) { try mic.start(to: url) }
        #expect(wrapped.taps == 0, "the failed start took its tap off the bus again")
        #expect(!FileManager.default.fileExists(atPath: url.path))
        // Invariant: after a failed start the box hands nothing to the namer and writes nothing.
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 441)!
        buffer.frameLength = 441
        mic.box.write(buffer)
        #expect(namer.buffers == 0, "the live namer was let go")
        #expect(mic.box.seconds == 0)
        // And the next try works.
        wrapped.failStart = false
        try mic.start(to: url)
        await renderOnAudioThread(engine)
        for _ in 0..<100 where mic.seconds == 0 { try await Task.sleep(for: .milliseconds(30)) }
        let seconds = try await mic.stop()
        #expect(seconds > 0.3, "the retry recorded: \(seconds) s")
    }

    /// The recording's audio session comes up off the main thread, then it records as from `start(to:)`.
    @Test func startActivatingSessionSetsUpOffTheMainThreadThenRecords() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("offmain.m4a")
        let wrapped = OfflineToneEngine(engine, format: format)
        let probe = SessionSetupProbe()
        let mic = MicCapture(engine: wrapped, center: NotificationCenter(), sessionSetup: { probe.run() })
        try await mic.startActivatingSession(to: url)
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        await renderOnAudioThread(engine)
        for _ in 0..<100 where mic.seconds == 0 { try await Task.sleep(for: .milliseconds(30)) }
        let seconds = try await mic.stop()
        #expect(seconds > 0.3, "it recorded: \(seconds) s")
    }

    /// A stop while the session is still coming up wins: no tap goes on and no file is left behind.
    @Test func aStopWhileTheSessionComesUpCancelsTheRecording() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("cancelled.m4a")
        let wrapped = OfflineToneEngine(engine, format: format)
        let probe = SessionSetupProbe(hold: true)
        let mic = MicCapture(engine: wrapped, center: NotificationCenter(), sessionSetup: { probe.run() })
        let start = Task { try await mic.startActivatingSession(to: url) }
        try await probe.waitUntilEntered()
        _ = try await mic.stop()
        probe.release()
        try await start.value
        #expect(wrapped.taps == 0, "no tap went on after the stop")
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    /// A session that will not come up fails the start, as the synchronous `start(to:)` did: no tap goes
    /// on and no file is made.
    @Test func aFailedSessionSetupFailsTheRecording() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("failed.m4a")
        let engine = FakeCaptureEngine()
        let mic = MicCapture(engine: engine, center: NotificationCenter(), sessionSetup: { throw SessionSetupFailure() })
        await #expect(throws: SessionSetupFailure.self) { try await mic.startActivatingSession(to: url) }
        #expect(engine.tapInstalls == 0 && engine.startCalls == 0)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    /// Starting again while a recording runs stops that recording before the session is set up again,
    /// as `start(to:)` does: the old one does not go on recording while the new session comes up.
    @Test func aStartWhileRecordingStopsTheOldRecordingBeforeTheSession() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let engine = FakeCaptureEngine()
        let probe = SessionSetupProbe(hold: true, holdAfter: 1)
        let mic = MicCapture(engine: engine, center: NotificationCenter(), sessionSetup: { probe.run() })
        try await mic.startActivatingSession(to: folder.appendingPathComponent("first.m4a"))
        #expect(engine.tapped && engine.stopCalls == 0, "the first recording runs")
        let second = Task { try await mic.startActivatingSession(to: folder.appendingPathComponent("second.m4a")) }
        try await probe.waitUntilEntered()
        #expect(!engine.tapped && engine.stopCalls == 1, "the first recording stopped before the session came up")
        probe.release()
        try await second.value
        #expect(engine.tapped && engine.tapInstalls == 2, "the second recording runs")
        _ = try await mic.stop()
    }

    /// Any start over a tap left behind still records, and puts exactly one tap on the bus.
    @Test func startingOverALeftoverTapStillRecords() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("retry.m4a")
        let wrapped = OfflineToneEngine(engine, format: format)
        wrapped.installTap(box: RecordingBox(), format: format)
        #expect(wrapped.taps == 1)
        let mic = MicCapture(engine: wrapped, center: NotificationCenter())
        try mic.start(to: url)
        #expect(!wrapped.doubleTapped && wrapped.taps == 1, "the leftover tap was taken off before the new one went on")
        await renderOnAudioThread(engine)
        for _ in 0..<100 where mic.seconds == 0 { try await Task.sleep(for: .milliseconds(30)) }
        let seconds = try await mic.stop()
        #expect(seconds > 0.3, "the new tap recorded: \(seconds) s")
    }

    /// A call or Siri interrupting the session marks the recording as interrupted, so the sheet says
    /// so instead of counting on in silence. Uses its own notification centre: no real session.
    @Test func anInterruptionMarksTheMicRecording() async throws {
        let center = NotificationCenter()
        let mic = MicCapture(center: center)
        mic.watchForInterruptions()
        #expect(!mic.interrupted)
        center.post(name: AVAudioSession.interruptionNotification, object: nil,
                    userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue])
        for _ in 0..<5 { await Task.yield() }
        #expect(!mic.interrupted, "an interruption ending is not a new one")
        center.post(name: AVAudioSession.interruptionNotification, object: nil,
                    userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
        for _ in 0..<50 where !mic.interrupted { try await Task.sleep(for: .milliseconds(10)) }
        #expect(mic.interrupted)
    }

    @Test func synthCaptureWritesTheRhythmForAsLongAsItRan() async throws {
        var clock = Date(timeIntervalSince1970: 0)
        let c = SynthCapture(now: { clock }, permission: { .granted }, request: { true })
        let url = try MusicTestAudio.folder().appendingPathComponent("synth.m4a")
        try c.start(to: url)
        #expect(c.level > 0)
        clock = clock.addingTimeInterval(14)
        let seconds = try await c.stop()
        #expect(seconds == 14)
        #expect(abs(AudioFileReader.duration(of: url) - 14) < 0.05)
        #expect(c.level == 0)
        let grid = try await MusicLibrary.analyse(url, style: .tango)
        #expect(abs(grid.bpm - 120) < 1.5, "\(grid.bpm)")
    }
}

/// A `CaptureEngine` over an offline engine playing a tone, so `MicCapture.start` runs the real tap on a
/// real engine thread. Counts the taps on the bus and notes a second tap on it (which the real engine
/// would answer by stopping the app, so the second is not installed).
@MainActor
final class OfflineToneEngine: CaptureEngine {
    let engine: AVAudioEngine
    let format: AVAudioFormat
    var failStart = false
    private(set) var taps = 0
    private(set) var doubleTapped = false
    var notificationSource: AnyObject { engine }

    init(_ engine: AVAudioEngine, format: AVAudioFormat) {
        self.engine = engine
        self.format = format
    }

    func inputFormat() -> AVAudioFormat { format }
    func installTap(box: RecordingBox, format: AVAudioFormat?) {
        if taps > 0 {
            doubleTapped = true
            return
        }
        taps += 1
        MicCapture.installTap(on: engine.mainMixerNode, format: format, box: box)
    }
    func removeTap() {
        if taps > 0 { engine.mainMixerNode.removeTap(onBus: 0) }
        taps = 0
    }
    func start() throws {
        if failStart { throw MusicCaptureThreadTests.MicBusy() }
        try engine.start()
    }
    func stop() { engine.stop() }
}

/// A 440 Hz tone at half scale. Built outside the main actor: the render thread calls it.
private nonisolated func makeTone(format: AVAudioFormat) -> AVAudioSourceNode {
    let phase = PhaseBox()
    let step = 2 * Float.pi * 440 / Float(format.sampleRate)
    return AVAudioSourceNode(format: format) { _, _, frames, list in
        for buffer in UnsafeMutableAudioBufferListPointer(list) {
            let p = buffer.mData!.assumingMemoryBound(to: Float.self)
            var x = phase.value
            for i in 0..<Int(frames) {
                p[i] = 0.5 * sin(x)
                x += step
            }
            phase.value = x.truncatingRemainder(dividingBy: 2 * .pi)
        }
        return noErr
    }
}

/// Only the render thread touches it.
private final class PhaseBox: @unchecked Sendable {
    var value: Float = 0
}
