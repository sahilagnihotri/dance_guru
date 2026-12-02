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

    init(engine: AVAudioEngine = AVAudioEngine(), latency: @escaping () -> Double = SongPlayer.outputLatency) {
        self.engine = engine
        self.latency = latency
        engine.attach(player)
    }

    /// `activateSession` is off only in tests, which render offline with no audio session.
    func start(style: Style, bpm: Double, activateSession: Bool = true) throws {
        stop()
        #if os(iOS)
        if activateSession {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        }
        #endif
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
