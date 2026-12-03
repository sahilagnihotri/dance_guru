import AVFoundation
import DanceGuruAudio
import DanceGuruKit
import Foundation

/// The beat tracker behind a lock, so the audio thread feeds it and the main actor can send tap corrections.
/// Audio time is seconds since the first sample the tracker heard.
private final class TrackerBox: @unchecked Sendable {
    private let lock = NSLock()
    private var tracker: BeatTracker?
    private var samplesSeen = 0
    private var sampleRate = 44100.0

    func reset(sampleRate: Double, pattern: RhythmPattern) {
        lock.withLock {
            tracker = BeatTracker(sampleRate: sampleRate, pattern: pattern)
            self.sampleRate = sampleRate
            samplesSeen = 0
        }
    }

    /// Feeds samples and returns what the tracker knows afterwards, nil until it has an estimate.
    func process(_ samples: [Float]) -> TrackerReading? {
        lock.withLock {
            guard let tracker else { return nil }
            tracker.process(samples)
            samplesSeen += samples.count
            guard let e = tracker.estimate else { return nil }
            return TrackerReading(time: Double(samplesSeen) / sampleRate, bpm: e.bpm, beatTimes: e.beatTimes,
                                  downbeatTimes: e.downbeatTimes, confidence: e.confidence)
        }
    }

    func correct(withTaps taps: [Double]) {
        lock.withLock { tracker?.correct(withTaps: taps) }
    }
}

/// Listens to the music in the room through the microphone and reports the tracker's readings.
/// Audio is set to measurement mode (no voice processing) and mixes with other apps, so music
/// playing from another app on the same phone keeps going.
@MainActor
final class MicListener {
    enum Permission { case undetermined, granted, denied }

    private let engine = AVAudioEngine()
    private let box = TrackerBox()
    /// Host time, in seconds, of the first sample heard: audio time 0.
    private var originHostSeconds: Double?
    private(set) var running = false
    /// Sets up the audio session for `startActivatingSession`, run off the main thread. Tests swap it.
    private let sessionSetup: @Sendable () throws -> Void
    /// Bumped by every start and stop, so a stop while the session is still coming up cancels that start.
    private var ticket = 0

    init(sessionSetup: @escaping @Sendable () throws -> Void = { try AudioSessionActivation.configure(.measurement) }) {
        self.sessionSetup = sessionSetup
    }

    static var permission: Permission {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: .granted
        case .denied: .denied
        default: .undetermined
        }
    }

    static func requestPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    /// Activates the audio session off the main thread, then starts as `start` does. A stop or another
    /// start while the session comes up wins: this start then does nothing.
    func startActivatingSession(style: Style, onReading: @escaping @MainActor (TrackerReading) -> Void) async throws {
        stop()
        let mine = ticket
        try await AudioSessionActivation.offMain(sessionSetup)
        guard mine == ticket else { return }
        try start(style: style, activateSession: false, onReading: onReading)
    }

    /// Starts listening. `onReading` runs on the main actor for each tracker update. `activateSession`
    /// is off only in `startActivatingSession`, which has activated it already off the main thread.
    func start(style: Style, activateSession: Bool = true, onReading: @escaping @MainActor (TrackerReading) -> Void) throws {
        stop()
        if activateSession { try AudioSessionActivation.configure(.measurement) }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListenError.noInput }
        box.reset(sampleRate: format.sampleRate, pattern: PracticeTimeline.pattern(for: style))
        originHostSeconds = nil
        let box = self.box
        Self.installTap(on: input, format: format, process: { box.process($0) }) { [weak self] hostSeconds, reading in
            guard let self else { return }
            if self.originHostSeconds == nil { self.originHostSeconds = hostSeconds }
            if let reading { onReading(reading) }
        }
        engine.prepare()
        try engine.start()
        running = true
    }

    func stop() {
        ticket += 1
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        running = false
        originHostSeconds = nil
    }

    /// The audio clock now, in the tracker's seconds; nil before the first buffer arrives.
    func audioTime(atHostSeconds now: Double = AVAudioTime.seconds(forHostTime: mach_absolute_time())) -> Double? {
        originHostSeconds.map { now - $0 }
    }

    /// Tap-to-correct, with tap times on the audio clock.
    func correct(withTaps taps: [Double]) {
        box.correct(withTaps: taps)
    }

    /// Installs the microphone tap. AVAudioEngine calls the tap on its own audio thread, so the tap is
    /// written outside the main actor: written inside a main actor method it would be main actor
    /// isolated, and Swift 6 stops the app the moment the audio thread calls it. Each buffer is
    /// processed on the audio thread, then `onHeard` gets the buffer's host time and the reading on
    /// the main actor.
    nonisolated static func installTap(
        on node: AVAudioNode, format: AVAudioFormat?,
        process: @escaping @Sendable ([Float]) -> TrackerReading?,
        onHeard: @escaping @MainActor @Sendable (Double, TrackerReading?) -> Void
    ) {
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, when in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            let hostSeconds = AVAudioTime.seconds(forHostTime: when.hostTime)
            let reading = process(samples)
            Task { @MainActor in onHeard(hostSeconds, reading) }
        }
    }

    enum ListenError: Error { case noInput }
}
