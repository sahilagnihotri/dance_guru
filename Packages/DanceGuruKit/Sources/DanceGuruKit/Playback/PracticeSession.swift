/// What the beat tracker knows at one moment. Times are seconds on the audio clock.
public struct TrackerReading: Equatable, Sendable {
    public var time: Double
    public var bpm: Double
    public var beatTimes: [Double]
    public var downbeatTimes: [Double]
    public var confidence: Double

    public init(time: Double, bpm: Double, beatTimes: [Double], downbeatTimes: [Double], confidence: Double) {
        self.time = time
        self.bpm = bpm
        self.beatTimes = beatTimes
        self.downbeatTimes = downbeatTimes
        self.confidence = confidence
    }
}

/// Dancing to live music: listen until the beat is trusted, start the figures on the next downbeat, follow
/// the tempo, and pause when the tracker loses confidence. Pausing depends on confidence only, never on
/// beats arriving: when music stops the tracker can still place one tentative beat (DG-6).
public struct PracticeSession: Equatable, Sendable {
    public enum State: Equatable, Sendable { case listening, locked, paused }

    /// Confidence needed, held for `lockHold` seconds, before the figures start.
    public static let lockConfidence = 0.6
    public static let lockHold = 2.0
    /// Below this the figures pause at once.
    public static let pauseConfidence = 0.3

    public private(set) var state: State = .listening
    /// Audio time of beat 0 of the sequence.
    public private(set) var startTime: Double?
    public private(set) var bpm: Double = 0
    private var confidentSince: Double?
    /// The last tracked beat and its number in the sequence, so tempo changes keep the numbering.
    private var anchor: (time: Double, beat: Double)?

    public init() {}

    public static func == (a: Self, b: Self) -> Bool {
        a.state == b.state && a.startTime == b.startTime && a.bpm == b.bpm
            && a.confidentSince == b.confidentSince && a.anchor?.time == b.anchor?.time && a.anchor?.beat == b.anchor?.beat
    }

    public mutating func update(_ r: TrackerReading) {
        switch state {
        case .listening, .paused:
            guard r.confidence >= Self.lockConfidence else {
                confidentSince = nil
                return
            }
            let since = confidentSince ?? r.time
            confidentSince = since
            if r.time - since >= Self.lockHold - 1e-9 { lock(r) }
        case .locked:
            if r.confidence < Self.pauseConfidence {
                state = .paused
                confidentSince = nil
                anchor = nil
                startTime = nil
                return
            }
            follow(r)
        }
    }

    /// The sequence beat at an audio time; negative before the start, nil unless locked.
    public func beat(at time: Double) -> Double? {
        guard state == .locked, let anchor, bpm > 0 else { return nil }
        return anchor.beat + (time - anchor.time) * bpm / 60
    }

    private mutating func lock(_ r: TrackerReading) {
        bpm = r.bpm
        let period = 60 / r.bpm
        // The next downbeat after now. Downbeats repeat each bar, so step the last one forward.
        let barSeconds = barLength(r) ?? period * 4
        var start = r.downbeatTimes.last ?? r.beatTimes.last ?? r.time
        while start <= r.time + 1e-9 { start += barSeconds }
        startTime = start
        anchor = (start, 0)
        state = .locked
        confidentSince = nil
    }

    private func barLength(_ r: TrackerReading) -> Double? {
        let d = r.downbeatTimes
        guard d.count >= 2 else { return nil }
        return d[d.count - 1] - d[d.count - 2]
    }

    /// Re-anchor on the newest tracked beat, numbering it by counting the tracked beats since the anchor.
    /// Counting, not extrapolating at the old tempo, keeps the numbers right when the music speeds up.
    /// The tracker refines recent beats by a few milliseconds, so a beat within half a period of the
    /// anchor is the anchor itself, not a new one.
    private mutating func follow(_ r: TrackerReading) {
        guard let anchor, r.bpm > 0, let last = r.beatTimes.last else { return }
        let half = 30 / r.bpm
        guard last > anchor.time + half else { return }
        let newer = r.beatTimes.filter { $0 > anchor.time + half }.count
        bpm = r.bpm
        self.anchor = (last, anchor.beat + Double(newer))
    }
}
