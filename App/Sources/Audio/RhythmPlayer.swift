import AVFoundation
import DanceGuruAudio
import DanceGuruKit

/// Plays the synthesised practice rhythm on a seamless loop. The beat comes from the player's own
/// sample clock, so the figures are exactly on the rhythm the dancer hears.
@MainActor
final class RhythmPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private(set) var bpm: Double = 120
    private(set) var running = false

    init() {
        engine.attach(player)
    }

    func start(style: Style, bpm: Double) throws {
        stop()
        #if os(iOS)
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try AVAudioSession.sharedInstance().setActive(true)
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

    /// Seconds of rhythm played so far, from the player's sample clock; nil until it renders.
    var seconds: Double? {
        guard running, let node = player.lastRenderTime, let time = player.playerTime(forNodeTime: node),
              time.sampleRate > 0 else { return nil }
        return Double(time.sampleTime) / time.sampleRate
    }

    enum PlayError: Error { case noBuffer }
}
