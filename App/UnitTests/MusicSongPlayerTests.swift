import AVFoundation
import Foundation
import Testing
@testable import DanceGuru

/// SongPlayer renders offline here: the engine runs in manual rendering mode, so the test drives the
/// player's sample clock frame by frame with no speaker and no audio session.
@MainActor
struct MusicSongPlayerTests {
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
            let status = try engine.renderOffline(n, to: buffer)
            #expect(status == .success)
            left -= n
        }
    }

    /// The audio session comes up off the main thread, then the song plays as it does from `start`.
    @Test func startActivatingSessionSetsUpOffTheMainThreadThenPlays() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let engine = try offlineEngine()
        let probe = SessionSetupProbe()
        let player = SongPlayer(engine: engine, latency: { 0 }, sessionSetup: { probe.run() })
        try await player.startActivatingSession(file: url)
        defer { player.stop() }
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        try render(engine, seconds: 1)
        #expect(player.running && player.seconds != nil)
    }

    /// A stop while the session is still coming up wins: the song does not start afterwards.
    @Test func aStopWhileTheSessionComesUpCancelsTheStart() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let probe = SessionSetupProbe(hold: true)
        let player = SongPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { probe.run() })
        let start = Task { try await player.startActivatingSession(file: url) }
        try await probe.waitUntilEntered()
        player.stop()
        probe.release()
        try await start.value
        #expect(!player.running, "the stop came last, so nothing plays")
    }

    /// A session that will not come up fails the start, as the synchronous `start` did, and nothing plays.
    @Test func aFailedSessionSetupFailsTheStart() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let player = SongPlayer(engine: try offlineEngine(), latency: { 0 }, sessionSetup: { throw SessionSetupFailure() })
        defer { player.stop() }
        await #expect(throws: SessionSetupFailure.self) { try await player.startActivatingSession(file: url) }
        #expect(!player.running && player.seconds == nil)
    }

    @Test func secondsComeFromTheSamplesPlayed() throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 5)

        let engine = try offlineEngine()
        let player = SongPlayer(engine: engine, latency: { 0 })
        try player.start(file: url, activateSession: false)
        defer { player.stop() }
        try render(engine, seconds: 2)
        let after2 = try #require(player.seconds)
        #expect(abs(after2 - 2) < 0.1, "2 s rendered reads as about 2 s: \(after2)")
        try render(engine, seconds: 1.5)
        let after35 = try #require(player.seconds)
        #expect(abs(after35 - 3.5) < 0.1, "the clock keeps counting: \(after35)")
    }

    @Test func theOutputLatencyIsTakenOffSoFiguresMatchWhatIsHeard() throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 5)

        let engine = try offlineEngine()
        let player = SongPlayer(engine: engine, latency: { 0.25 })
        try player.start(file: url, activateSession: false)
        defer { player.stop() }
        try render(engine, seconds: 0.1)
        #expect(player.seconds == 0, "nothing is heard yet while the first samples are on their way")
        try render(engine, seconds: 1.9)
        let heard = try #require(player.seconds)
        #expect(abs(heard - 1.75) < 0.1, "2 s rendered with 0.25 s latency is 1.75 s heard: \(heard)")
    }

    @Test func aStoppedPlayerHasNoTime() throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 2)

        let engine = try offlineEngine()
        let player = SongPlayer(engine: engine, latency: { 0 })
        try player.start(file: url, activateSession: false)
        try render(engine, seconds: 0.5)
        #expect(player.seconds != nil)
        player.stop()
        #expect(player.seconds == nil, "after stop the figures hold still")
        #expect(!player.running)
    }

    @Test func aFileThatIsNotAudioDoesNotPlay() throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.m4a")
        try Data("not audio".utf8).write(to: url)
        let player = SongPlayer(engine: try offlineEngine(), latency: { 0 })
        #expect(throws: (any Error).self) { try player.start(file: url, activateSession: false) }
        #expect(!player.running)
    }
}
