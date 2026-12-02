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
