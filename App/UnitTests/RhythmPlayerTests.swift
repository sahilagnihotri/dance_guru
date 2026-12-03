import AVFoundation
import DanceGuruKit
import Foundation
import Testing
@testable import DanceGuru

/// RhythmPlayer renders offline here, like MusicSongPlayerTests: the test drives the sample clock.
@MainActor
struct RhythmPlayerTests {
    private func offlineEngine() throws -> AVAudioEngine {
        let engine = AVAudioEngine()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        return engine
    }

    private func render(_ engine: AVAudioEngine, seconds: Double) throws {
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat,
                                                   frameCapacity: engine.manualRenderingMaximumFrameCount))
        var left = AVAudioFrameCount(seconds * 44_100)
        while left > 0 {
            let n = min(left, buffer.frameCapacity)
            #expect(try engine.renderOffline(n, to: buffer) == .success)
            left -= n
        }
    }

    @Test func withNoLatencySecondsAreTheSamplesPlayed() throws {
        let engine = try offlineEngine()
        let player = RhythmPlayer(engine: engine, latency: { 0 })
        try player.start(style: .tango, bpm: 120, activateSession: false)
        defer { player.stop() }
        try render(engine, seconds: 2)
        let s = try #require(player.seconds)
        #expect(abs(s - 2) < 0.1, "2 s rendered reads as about 2 s: \(s)")
    }

    @Test func theOutputLatencyIsTakenOffSoFiguresMatchTheClick() throws {
        let engine = try offlineEngine()
        let player = RhythmPlayer(engine: engine, latency: { 0.25 })
        try player.start(style: .tango, bpm: 120, activateSession: false)
        defer { player.stop() }
        try render(engine, seconds: 0.1)
        #expect(player.seconds == 0, "nothing is heard yet while the first samples are on their way")
        try render(engine, seconds: 1.9)
        let heard = try #require(player.seconds)
        #expect(abs(heard - 1.75) < 0.1, "2 s rendered with 0.25 s latency is 1.75 s heard: \(heard)")
    }

    /// The audio session comes up off the main thread (the system warns that `setActive` on the main
    /// thread can hang the UI), and the rhythm then plays as it does from `start`.
    @Test func startActivatingSessionSetsUpOffTheMainThreadThenPlays() async throws {
        let engine = try offlineEngine()
        let probe = SessionSetupProbe()
        let player = RhythmPlayer(engine: engine, latency: { 0 }, sessionSetup: { probe.run() })
        try await player.startActivatingSession(style: .tango, bpm: 120)
        defer { player.stop() }
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        try render(engine, seconds: 1)
        #expect(player.running && player.seconds != nil)
    }

    /// A stop while the session is still coming up wins: the rhythm does not start afterwards.
    @Test func aStopWhileTheSessionComesUpCancelsTheStart() async throws {
        let engine = try offlineEngine()
        let probe = SessionSetupProbe(hold: true)
        let player = RhythmPlayer(engine: engine, latency: { 0 }, sessionSetup: { probe.run() })
        let start = Task { try await player.startActivatingSession(style: .tango, bpm: 120) }
        try await probe.waitUntilEntered()
        player.stop()
        probe.release()
        try await start.value
        #expect(!player.running, "the stop came last, so nothing plays")
        #expect(player.seconds == nil)
    }

    @Test func aStoppedPlayerHasNoTime() throws {
        let engine = try offlineEngine()
        let player = RhythmPlayer(engine: engine, latency: { 0 })
        try player.start(style: .tango, bpm: 120, activateSession: false)
        try render(engine, seconds: 0.5)
        #expect(player.seconds != nil)
        player.stop()
        #expect(player.seconds == nil)
    }
}

/// MicListener's off main thread start. Only the cancelled path runs here: a full start needs the microphone.
@MainActor
struct MicListenerSessionTests {
    @Test func aStopWhileTheSessionComesUpCancelsTheListening() async throws {
        let probe = SessionSetupProbe(hold: true)
        let listener = MicListener(sessionSetup: { probe.run() })
        let start = Task { try await listener.startActivatingSession(style: .tango) { _ in } }
        try await probe.waitUntilEntered()
        listener.stop()
        probe.release()
        try await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(!listener.running, "the stop came last, so nothing listens")
    }
}

/// Stands in for the audio session setup: notes whether it ran on the main thread and can hold until
/// released, so a test can act while the session is "coming up".
final class SessionSetupProbe: @unchecked Sendable {
    private let lock = NSLock()
    private let gate = DispatchSemaphore(value: 0)
    private let hold: Bool
    private var onMain: Bool?
    private var entered = false

    init(hold: Bool = false) { self.hold = hold }

    var ranOnMain: Bool? { lock.withLock { onMain } }

    func run() {
        lock.withLock {
            onMain = Thread.isMainThread
            entered = true
        }
        if hold { gate.wait() }
    }

    func release() { gate.signal() }

    func waitUntilEntered() async throws {
        for _ in 0..<400 where !lock.withLock({ entered }) { try await Task.sleep(for: .milliseconds(5)) }
        #expect(lock.withLock { entered }, "the session setup ran")
    }
}
