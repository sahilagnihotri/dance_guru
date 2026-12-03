import AVFoundation
import DanceGuruAudio
import DanceGuruKit

/// Plays the synthesised practice rhythm on a seamless loop. The beat comes from the player's own
/// sample clock less the output latency, so the figures are on the rhythm the dancer hears.
@MainActor
final class RhythmPlayer {
    private let engine: AVAudioEngine
    private let player = AVAudioPlayerNode()
    private(set) var bpm: Double = 120
    private(set) var running = false

    /// Seconds between rendering a sample and the dancer hearing it, read on every `seconds`.
    private let latency: () -> Double
    /// Sets up the audio session for `startActivatingSession`, run off the main thread. Tests swap it.
    private let sessionSetup: @Sendable () throws -> Void
    /// Bumped by every start and stop, so a stop while the session is still coming up cancels that start.
    private var ticket = 0

    init(engine: AVAudioEngine = AVAudioEngine(), latency: @escaping () -> Double = SongPlayer.outputLatency,
         sessionSetup: @escaping @Sendable () throws -> Void = { try AudioSessionActivation.configure(.playback) }) {
        self.engine = engine
        self.latency = latency
        self.sessionSetup = sessionSetup
        engine.attach(player)
    }

    /// Activates the audio session off the main thread, then starts as `start` does. A stop or another
    /// start while the session comes up wins: this start then does nothing.
    func startActivatingSession(style: Style, bpm: Double) async throws {
        stop()
        let mine = ticket
        try await AudioSessionActivation.offMain(sessionSetup)
        guard mine == ticket else { return }
        try start(style: style, bpm: bpm, activateSession: false)
    }

    /// `activateSession` is off in tests, which render offline with no audio session, and in
    /// `startActivatingSession`, which has activated it already off the main thread.
    func start(style: Style, bpm: Double, activateSession: Bool = true) throws {
        stop()
        if activateSession { try AudioSessionActivation.configure(.playback) }
        let rate = 44100.0
        let rhythm = RhythmSynth.renderLoop(pattern: PracticeTimeline.pattern(for: style), bpm: bpm, bars: 4, sampleRate: rate)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rhythm.samples.count))
        else { throw PlayError.noBuffer }
        buffer.frameLength = AVAudioFrameCount(rhythm.samples.count)
        rhythm.samples.withUnsafeBufferPointer { src in
            buffer.floatChannelData?[0].update(from: src.baseAddress!, count: src.count)
        }
        engine.connect(player, to: engine.mainMixerNode, format: format)
        if TestAudio.muted && !engine.isInManualRenderingMode { engine.mainMixerNode.outputVolume = 0 }
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        engine.prepare()
        try engine.start()
        player.play()
        self.bpm = bpm
        running = true
    }

    func stop() {
        ticket += 1
        guard running else { return }
        player.stop()
        engine.stop()
        running = false
    }

    /// Seconds of rhythm the dancer has heard so far: the player's sample clock less the output
    /// latency (larger on Bluetooth), so the figures match the click. Nil until it renders.
    /// `AVAudioSession.ioBufferDuration` is deliberately not subtracted: Apple's documentation does not
    /// say whether `outputLatency` already includes it (DG-49, unverified; judge on a phone).
    var seconds: Double? {
        guard running, let node = player.lastRenderTime, let time = player.playerTime(forNodeTime: node),
              time.sampleRate > 0 else { return nil }
        return max(0, Double(time.sampleTime) / time.sampleRate - latency())
    }

    enum PlayError: Error { case noBuffer }
}
