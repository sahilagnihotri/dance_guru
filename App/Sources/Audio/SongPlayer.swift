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

    init(engine: AVAudioEngine = AVAudioEngine()) {
        self.engine = engine
        engine.attach(player)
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

    /// Seconds of the song played so far, from the player's sample clock; nil until it renders.
    var seconds: Double? {
        guard running, let node = player.lastRenderTime, let time = player.playerTime(forNodeTime: node),
              time.sampleRate > 0 else { return nil }
        return Double(time.sampleTime) / time.sampleRate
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
