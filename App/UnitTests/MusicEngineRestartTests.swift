import AVFoundation
import Foundation
import Testing
@testable import DanceGuru

/// DG-47: a change of audio route stops AVAudioEngine and posts AVAudioEngineConfigurationChange. These
/// tests post that notification to a `MicCapture` driving a fake engine (no microphone) and check the
/// recording carries on into the same file when the input format allows, and stops cleanly when not.
@MainActor
final class FakeCaptureEngine: CaptureEngine {
    let notificationSource: AnyObject = NSObject()
    var format: AVAudioFormat
    var failStart = false
    private(set) var startCalls = 0
    private(set) var stopCalls = 0
    private(set) var tapInstalls = 0
    private(set) var tapped = false
    private(set) var box: RecordingBox?

    init(sampleRate: Double = 44_100, channels: AVAudioChannelCount = 1) {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: channels)!
    }

    func inputFormat() -> AVAudioFormat { format }
    func installTap(box: RecordingBox, format: AVAudioFormat?) {
        self.box = box
        tapped = true
        tapInstalls += 1
    }
    func removeTap() { tapped = false }
    func start() throws {
        if failStart { throw AudioFileErrorStub.cannotStart }
        startCalls += 1
    }
    func stop() { stopCalls += 1 }

    /// What the audio thread does: hands the tap a second of a tone in the current input format.
    func deliverSecond() {
        guard tapped, let box else { return }
        let rate = format.sampleRate
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate))!
        buffer.frameLength = AVAudioFrameCount(rate)
        for c in 0..<Int(format.channelCount) {
            for i in 0..<Int(rate) { buffer.floatChannelData![c][i] = 0.5 * sin(Float(i) * 2 * .pi * 440 / Float(rate)) }
        }
        box.write(buffer)
    }
}

enum AudioFileErrorStub: Error { case cannotStart }

@MainActor
struct MusicEngineRestartTests {
    func started(_ engine: FakeCaptureEngine, center: NotificationCenter) throws -> (MicCapture, URL) {
        let url = try MusicTestAudio.folder().appendingPathComponent("restart-\(UUID().uuidString).m4a")
        let mic = MicCapture(engine: engine, center: center)
        try mic.start(to: url)
        return (mic, url)
    }

    func post(_ engine: FakeCaptureEngine, on center: NotificationCenter) {
        center.post(name: .AVAudioEngineConfigurationChange, object: engine.notificationSource)
    }

    func wait(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
    }

    @Test func aRouteChangeRestartsTheEngineAndKeepsWritingToTheSameFile() async throws {
        let engine = FakeCaptureEngine()
        let center = NotificationCenter()
        let (mic, url) = try started(engine, center: center)
        engine.deliverSecond()
        engine.deliverSecond()
        post(engine, on: center)
        try await wait { mic.restarts == 1 }
        #expect(mic.restarts == 1)
        #expect(!mic.interrupted, "the recording carried on")
        #expect(engine.startCalls == 2, "started again after the change")
        #expect(engine.tapped && engine.tapInstalls == 2, "the tap is back on the engine")
        engine.deliverSecond()
        let seconds = try await mic.stop()
        #expect(abs(seconds - 3) < 0.01, "\(seconds) s: two before the change, one after")
        #expect(abs(AudioFileReader.duration(of: url) - 3) < 0.1, "all three seconds are in the one file")
    }

    /// The seam is reported (`restarted`), and the live Shazam stream is started afresh once, not fed
    /// buffers whose times jumped. A route change that stops the recording is not a restart.
    @Test func aRestartMarksTheSeamAndRestartsTheLiveStream() async throws {
        let engine = FakeCaptureEngine()
        let center = NotificationCenter()
        let url = try MusicTestAudio.folder().appendingPathComponent("seam-\(UUID().uuidString).m4a")
        let mic = MicCapture(engine: engine, center: center)
        let namer = FakeLiveNamer()
        mic.liveNamer = namer
        try mic.start(to: url)
        #expect(!mic.restarted && namer.restarts == 0)
        engine.deliverSecond()
        post(engine, on: center)
        try await wait { mic.restarted }
        #expect(mic.restarted && namer.restarts == 1)
        engine.deliverSecond()
        #expect(namer.buffers == 2, "the stream carries on after the restart")
        _ = try await mic.stop()
    }

    @Test func aStopIsNotARestartForTheSeam() async throws {
        let center = NotificationCenter()
        let other = FakeCaptureEngine(sampleRate: 44_100)
        let (mic2, _) = try started(other, center: center)
        let namer2 = FakeLiveNamer()
        mic2.liveNamer = namer2
        other.deliverSecond()
        other.format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
        post(other, on: center)
        try await wait { mic2.interrupted }
        #expect(!mic2.restarted && namer2.restarts == 0, "a stop is not a restart")
        _ = try await mic2.stop()
    }

    @Test func aRouteChangeToAnotherSampleRateStopsAndKeepsWhatWasRecorded() async throws {
        let engine = FakeCaptureEngine(sampleRate: 44_100)
        let center = NotificationCenter()
        let (mic, url) = try started(engine, center: center)
        engine.deliverSecond()
        engine.deliverSecond()
        engine.format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
        post(engine, on: center)
        try await wait { mic.interrupted }
        #expect(mic.interrupted, "the file cannot take 16 kHz buffers, so the sheet says it stopped")
        #expect(mic.restarts == 0 && engine.startCalls == 1 && engine.stopCalls >= 1)
        let seconds = try await mic.stop()
        #expect(abs(seconds - 2) < 0.01, "what was recorded is kept: \(seconds) s")
        #expect(abs(AudioFileReader.duration(of: url) - 2) < 0.1)
    }

    @Test func anEngineThatWillNotRestartMarksTheRecordingStopped() async throws {
        let engine = FakeCaptureEngine()
        let center = NotificationCenter()
        let (mic, _) = try started(engine, center: center)
        engine.deliverSecond()
        engine.failStart = true
        post(engine, on: center)
        try await wait { mic.interrupted }
        #expect(mic.interrupted && mic.restarts == 0)
        let seconds = try await mic.stop()
        #expect(abs(seconds - 1) < 0.01)
    }

    /// Invariant for "no change": another engine's notification is not ours, so nothing is restarted.
    @Test func anotherEnginesChangeIsIgnored() async throws {
        let engine = FakeCaptureEngine()
        let center = NotificationCenter()
        let (mic, _) = try started(engine, center: center)
        center.post(name: .AVAudioEngineConfigurationChange, object: NSObject())
        try await Task.sleep(for: .milliseconds(100))
        #expect(mic.restarts == 0 && !mic.interrupted && engine.startCalls == 1)
        _ = try await mic.stop()
    }

    @Test func theBoxAcceptsOnlyTheFilesRateAndChannels() throws {
        let box = RecordingBox()
        let mono = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let url = try MusicTestAudio.folder().appendingPathComponent("accepts.m4a")
        try box.open(url, format: mono, maxSeconds: 60)
        #expect(box.accepts(AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!), "no file yet: anything goes")
        let engine = FakeCaptureEngine()
        let buffer = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: 4410)!
        buffer.frameLength = 4410
        for i in 0..<4410 { buffer.floatChannelData![0][i] = 0.3 * sin(Float(i) * 0.1) }
        box.write(buffer)
        #expect(box.accepts(mono))
        #expect(!box.accepts(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!))
        #expect(!box.accepts(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!))
        _ = engine
        try box.close()
    }
}
