import AVFoundation
import DanceGuruAudio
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

    /// A session that will not come up fails the start, as the synchronous `start` did, and nothing plays.
    @Test func aFailedSessionSetupFailsTheStart() async throws {
        let player = RhythmPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { throw SessionSetupFailure() })
        defer { player.stop() }
        await #expect(throws: SessionSetupFailure.self) {
            try await player.startActivatingSession(style: .tango, bpm: 120)
        }
        #expect(!player.running && player.seconds == nil)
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

extension MicListenerSessionTests {
    /// A session that will not come up fails the start, and the input is never touched: the setup runs
    /// before the engine is, so this needs no microphone.
    @Test func aFailedSessionSetupFailsTheListening() async throws {
        let listener = MicListener(sessionSetup: { throw SessionSetupFailure() })
        defer { listener.stop() }
        await #expect(throws: SessionSetupFailure.self) {
            try await listener.startActivatingSession(style: .tango) { _ in }
        }
        #expect(!listener.running)
    }
}

/// PracticeModel starts every source through the players' off main thread starters (the system warns that
/// `setActive` on the main thread can hang the UI). Each player gets an offline engine and a stand in
/// session setup, so no test touches the real audio session or plays a sound.
@MainActor
struct PracticeModelSessionTests {
    private func offlineEngine() throws -> AVAudioEngine {
        let engine = AVAudioEngine()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        return engine
    }

    private func grid() -> BeatGrid {
        BeatGrid(bpm: 120, beatTimes: (0..<12).map { Double($0) * 0.5 }, downbeatTimes: [0, 2, 4],
                 confidence: 0.9, durationSeconds: 6)
    }

    @Test func theBuiltInRhythmSetsUpTheSessionOffTheMainThreadThenShows() async throws {
        let probe = SessionSetupProbe(hold: true)
        let player = RhythmPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { probe.run() })
        let model = PracticeModel(style: .tango, level: .beginner, player: player)
        defer { model.stop() }
        let start = model.useBuiltInRhythm()
        try await probe.waitUntilEntered()
        #expect(model.source == nil && !player.running, "nothing shows until the rhythm really plays")
        probe.release()
        await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(model.source == .builtIn && model.phase == .builtIn)
        #expect(player.running && model.error == nil)
    }

    @Test func aStopWhileTheRhythmStartsLeavesPracticeStopped() async throws {
        let probe = SessionSetupProbe(hold: true)
        let player = RhythmPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { probe.run() })
        let model = PracticeModel(style: .tango, level: .beginner, player: player)
        let start = model.useBuiltInRhythm()
        try await probe.waitUntilEntered()
        model.stop()
        probe.release()
        await start.value
        #expect(model.source == nil && model.phase == .choosing, "the stop came last")
        #expect(!player.running)
    }

    /// The stepper changes the tempo before the first start has finished: the rhythm plays at the new one.
    @Test func aTempoChangeWhileTheRhythmStartsPlaysTheNewTempo() async throws {
        let player = RhythmPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: {})
        let model = PracticeModel(style: .tango, level: .beginner, player: player)
        defer { model.stop() }
        let first = model.useBuiltInRhythm()
        let again = try #require(model.setTempo(150), "a tempo change during the start restarts the rhythm")
        await first.value
        await again.value
        #expect(model.source == .builtIn && player.running)
        #expect(player.bpm == 150)
    }

    @Test func aSongSetsUpTheSessionOffTheMainThreadThenShows() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let probe = SessionSetupProbe(hold: true)
        let songPlayer = SongPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { probe.run() })
        let model = PracticeModel(style: .tango, level: .beginner, songPlayer: songPlayer)
        defer { model.stop() }
        let id = UUID()
        let start = try #require(model.useSong(id: id, title: "Test", grid: grid(), file: url))
        try await probe.waitUntilEntered()
        #expect(model.source == nil && !songPlayer.running, "nothing shows until the song really plays")
        probe.release()
        await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(model.source == .song(id) && model.phase == .song(title: "Test"))
        #expect(songPlayer.running)
    }

    @Test func aStopWhileTheSongStartsLeavesPracticeStopped() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let probe = SessionSetupProbe(hold: true)
        let songPlayer = SongPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { probe.run() })
        let model = PracticeModel(style: .tango, level: .beginner, songPlayer: songPlayer)
        let start = try #require(model.useSong(id: UUID(), title: "Test", grid: grid(), file: url))
        try await probe.waitUntilEntered()
        model.stop()
        probe.release()
        await start.value
        #expect(model.source == nil && model.phase == .choosing, "the stop came last")
        #expect(!songPlayer.running)
    }

    /// Only the stopped path: a full start needs the microphone. The session still comes up off main.
    @Test func aStopWhileTheMicrophoneStartsLeavesPracticeStopped() async throws {
        let probe = SessionSetupProbe(hold: true)
        let listener = MicListener(sessionSetup: { probe.run() })
        let model = PracticeModel(style: .tango, level: .beginner, listener: listener, micPermission: { .granted })
        let start = Task { await model.listen() }
        try await probe.waitUntilEntered()
        #expect(model.starting == .mic && model.source == nil)
        model.stop()
        probe.release()
        await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(model.source == nil && model.phase == .choosing && model.starting == nil, "the stop came last")
        #expect(!listener.running && model.error == nil)
    }

    // A session that will not come up: the error reads as the synchronous start's did (the source's
    // failure line with the error's description), and practice stays stopped on the chooser.

    @Test func aFailedSessionSetupStopsTheRhythmWithItsError() async throws {
        let player = RhythmPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { throw SessionSetupFailure() })
        let model = PracticeModel(style: .tango, level: .beginner, player: player)
        defer { model.stop() }
        await model.useBuiltInRhythm().value
        #expect(model.error == "The rhythm could not play: the session would not come up")
        #expect(model.source == nil && model.starting == nil && model.phase == .choosing)
        #expect(!player.running)
    }

    @Test func aFailedSessionSetupStopsTheSongWithItsError() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let songPlayer = SongPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { throw SessionSetupFailure() })
        let model = PracticeModel(style: .tango, level: .beginner, songPlayer: songPlayer)
        defer { model.stop() }
        let start = try #require(model.useSong(id: UUID(), title: "Test", grid: grid(), file: url))
        await start.value
        #expect(model.error == "The song could not play: the session would not come up")
        #expect(model.source == nil && model.starting == nil && model.phase == .choosing)
        #expect(!songPlayer.running)
    }

    @Test func aFailedSessionSetupStopsTheMicrophoneWithItsError() async throws {
        let listener = MicListener(sessionSetup: { throw SessionSetupFailure() })
        let model = PracticeModel(style: .tango, level: .beginner, listener: listener, micPermission: { .granted })
        defer { model.stop() }
        await model.listen()
        #expect(model.error == "The microphone could not start: the session would not come up")
        #expect(model.source == nil && model.starting == nil && model.phase == .choosing)
        #expect(!listener.running)
    }
}

/// Stands in for the audio session setup: notes whether it ran on the main thread and can hold until
/// released, so a test can act while the session is "coming up".
final class SessionSetupProbe: @unchecked Sendable {
    private let lock = NSLock()
    private let gate = DispatchSemaphore(value: 0)
    private let hold: Bool
    private let holdAfter: Int
    private var onMain: Bool?
    private var entered = false
    private var calls = 0

    /// `holdAfter` lets that many calls through first (they do not count as entered), so a test can
    /// start once normally and then hold the next start.
    init(hold: Bool = false, holdAfter: Int = 0) {
        self.hold = hold
        self.holdAfter = holdAfter
    }

    var ranOnMain: Bool? { lock.withLock { onMain } }

    func run() {
        let held = lock.withLock {
            calls += 1
            guard calls > holdAfter else { return false }
            onMain = Thread.isMainThread
            entered = true
            return hold
        }
        if held { gate.wait() }
    }

    func release() { gate.signal() }

    func waitUntilEntered() async throws {
        for _ in 0..<400 where !lock.withLock({ entered }) { try await Task.sleep(for: .milliseconds(5)) }
        #expect(lock.withLock { entered }, "the session setup ran")
    }
}

/// A session setup that fails, as `setCategory` or `setActive` does when another app holds the session.
struct SessionSetupFailure: LocalizedError, Equatable {
    var errorDescription: String? { "the session would not come up" }
}
