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

    /// Live naming (DG-50): the tap also feeds a live namer, and its answer arrives on the audio thread.
    /// The callback the model hands over must not be main actor isolated, or Swift 6 stops the app.
    /// The recording is unharmed and the model hears the match.
    @Test func theLiveNamerIsFedAndAnswersOnTheAudioThread() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("live.m4a")
        let namer = FakeLiveNamer(matchAfterBuffers: 3)
        let m = SongRecordingModel(capture: SynthCapture(), matcher: FakeMatcher(), files: SongFiles(folder: url.deletingLastPathComponent()),
                                   liveNamer: namer)
        await m.start()
        #expect(m.isRecording && namer.began == 1)

        let box = RecordingBox()
        box.setTee(namer)
        try MicCapture.begin(on: engine.mainMixerNode, format: format, box: box, url: url, maxSeconds: 480) {
            try engine.start()
        }
        let e = engine
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInteractive).async {
                let out = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 4096)!
                for _ in 0..<12 { _ = try? e.renderOffline(4096, to: out) }
                done.resume()
            }
        }
        for _ in 0..<100 where m.liveMatch == nil { try await Task.sleep(for: .milliseconds(30)) }
        engine.mainMixerNode.removeTap(onBus: 0)
        engine.stop()
        let seconds = try box.close()
        #expect(m.liveMatch == FakeMatcher.testTango, "the model heard the match the audio thread raised")
        #expect(namer.buffers >= 3, "the namer got the buffers: \(namer.buffers)")
        #expect(seconds > 0.3, "the recording itself is unharmed: \(seconds) s")
        await m.cancel()
    }

    /// A start that fails (the microphone held by a call) must leave no tap behind: the dancer's next
    /// try installs one, and a second tap on a bus stops the app.
    @Test func aFailedStartTakesItsTapOffAgain() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("failed.m4a")
        let box = RecordingBox()
        #expect(throws: MicBusy.self) {
            try MicCapture.begin(on: engine.mainMixerNode, format: format, box: box, url: url, maxSeconds: 480) {
                throw MicBusy()
            }
        }
        // A plain install, with nothing removing a leftover tap first: it only works when the bus is free.
        MicCapture.installTap(on: engine.mainMixerNode, format: format, box: box)
        engine.mainMixerNode.removeTap(onBus: 0)
        #expect(box.seconds == 0)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    /// The next try after a failure, or any start over a tap left behind, still records.
    @Test func startingOverALeftoverTapStillRecords() async throws {
        let (engine, format) = try toneEngine()
        let url = try MusicTestAudio.folder().appendingPathComponent("retry.m4a")
        let stale = RecordingBox()
        MicCapture.installTap(on: engine.mainMixerNode, format: format, box: stale)
        let box = RecordingBox()
        try MicCapture.begin(on: engine.mainMixerNode, format: format, box: box, url: url, maxSeconds: 480) {
            try engine.start()
        }
        let e = engine
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInteractive).async {
                let out = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 4096)!
                for _ in 0..<12 { _ = try? e.renderOffline(4096, to: out) }
                done.resume()
            }
        }
        for _ in 0..<100 where box.seconds == 0 { try await Task.sleep(for: .milliseconds(30)) }
        engine.mainMixerNode.removeTap(onBus: 0)
        engine.stop()
        let seconds = try box.close()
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
