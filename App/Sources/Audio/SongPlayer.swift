import AVFoundation

/// Plays a saved song once. The beat comes from the player's own sample clock, like RhythmPlayer,
/// so the figures are on the song exactly as the dancer hears it.
@MainActor
final class SongPlayer {
    private let engine: AVAudioEngine
    private let player = AVAudioPlayerNode()
    private(set) var running = false
    /// Called on the main actor when the whole file has played.
    var onFinish: (() -> Void)?
    /// Bumped on every start, so the end of an earlier song never stops a later one.
    private var generation = 0

    /// Seconds between rendering a sample and the dancer hearing it, read on every `seconds`.
    private let latency: () -> Double

    init(engine: AVAudioEngine = AVAudioEngine(), latency: @escaping () -> Double = SongPlayer.outputLatency) {
        self.engine = engine
        self.latency = latency
        engine.attach(player)
    }

    /// The audio route's output latency (largest on Bluetooth headphones and speakers).
    nonisolated static func outputLatency() -> Double {
        #if os(iOS)
        AVAudioSession.sharedInstance().outputLatency
        #else
        0
        #endif
    }

    /// `activateSession` is off only in tests, which render offline with no audio session.
    func start(file url: URL, activateSession: Bool = true) throws {
        stop()
        #if os(iOS)
        if activateSession {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        }
        #endif
        let file = try AVAudioFile(forReading: url)
        engine.connect(player, to: engine.mainMixerNode, format: file.processingFormat)
        if TestAudio.muted && !engine.isInManualRenderingMode { engine.mainMixerNode.outputVolume = 0 }
        generation += 1
        player.scheduleFile(file, at: nil, completionCallbackType: .dataPlayedBack,
                            completionHandler: Self.finished(self, generation: generation))
        engine.prepare()
        try engine.start()
        player.play()
        running = true
    }

    func stop() {
        guard running else { return }
        running = false
        player.stop()
        engine.stop()
    }

    /// Seconds of the song the dancer has heard so far: the player's sample clock less the output
    /// latency, so the figures do not run ahead of the speaker. Nil until it renders.
    var seconds: Double? {
        guard running, let node = player.lastRenderTime, let time = player.playerTime(forNodeTime: node),
              time.sampleRate > 0 else { return nil }
        return max(0, Double(time.sampleTime) / time.sampleRate - latency())
    }

    /// AVFoundation calls this on its own audio queue, so it is built here, outside the main actor: a
    /// closure formed inside a main actor method would be main actor isolated and stop the app under
    /// Swift 6 when the queue calls it.
    nonisolated static func finished(_ player: SongPlayer, generation: Int)
        -> @Sendable (AVAudioPlayerNodeCompletionCallbackType) -> Void {
        let ref = WeakPlayer(player)
        return { _ in
            Task { @MainActor in ref.player?.finish(generation: generation) }
        }
    }

    private func finish(generation: Int) {
        // player.stop() also completes the file: only a song still playing has ended by itself.
        guard running, generation == self.generation else { return }
        onFinish?()
    }

    private final class WeakPlayer: @unchecked Sendable {
        weak var player: SongPlayer?
        init(_ player: SongPlayer) { self.player = player }
    }
}
