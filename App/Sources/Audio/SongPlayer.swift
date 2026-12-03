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
    func startActivatingSession(file url: URL) async throws {
        stop()
        let mine = ticket
        try await AudioSessionActivation.offMain(sessionSetup)
        guard mine == ticket else { return }
        try start(file: url, activateSession: false)
    }

    /// The audio route's output latency (largest on Bluetooth headphones and speakers).
    nonisolated static func outputLatency() -> Double {
        #if os(iOS)
        AVAudioSession.sharedInstance().outputLatency
        #else
        0
        #endif
    }

    /// `activateSession` is off in tests, which render offline with no audio session, and in
    /// `startActivatingSession`, which has activated it already off the main thread.
    func start(file url: URL, activateSession: Bool = true) throws {
        stop()
        if activateSession { try AudioSessionActivation.configure(.playback) }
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
        ticket += 1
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

/// Sets up and activates the shared audio session. `setActive` can block for a while (the system logs
/// "This method can lead to UI unresponsiveness if called on the main thread"), so the async path runs
/// it on a background task and the player starts its engine on the main actor once it returns. The
/// session is active before the engine starts in both paths, as before.
enum AudioSessionActivation {
    enum Use: Sendable {
        /// Playing the rhythm or a song, mixing with other apps.
        case playback
        /// Listening or recording: measurement mode, no voice processing, mixing with other apps.
        case measurement
    }

    /// Sets the category and activates the session on the calling thread.
    nonisolated static func configure(_ use: Use) throws {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        switch use {
        case .playback:
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        case .measurement:
            try session.setCategory(.playAndRecord, mode: .measurement,
                                    options: [.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP])
        }
        try session.setActive(true)
        #endif
    }

    /// Runs `setup` (by default `configure`) on a background task, off the main thread, and waits for it.
    nonisolated static func offMain(_ setup: @escaping @Sendable () throws -> Void) async throws {
        try await Task.detached(priority: .userInitiated) { try setup() }.value
    }
}
