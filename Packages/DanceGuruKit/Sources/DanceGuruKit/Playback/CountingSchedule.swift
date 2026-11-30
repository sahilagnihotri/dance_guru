/// What the counting aids do on one beat: speak the count when a count starts, tap on a strong beat.
public struct CountingEvent: Equatable, Sendable {
    /// Whole beat from the start of phrase 0.
    public var beat: Double
    /// The count to say (1...8) when this beat starts a count, otherwise nil.
    public var spokenCount: Int?
    /// A haptic tap, only on the style's strong beats.
    public var haptic: Bool

    public init(beat: Double, spokenCount: Int?, haptic: Bool) {
        self.beat = beat
        self.spokenCount = spokenCount
        self.haptic = haptic
    }
}

/// Plans spoken counts and haptic taps. The app calls it each frame with the beats just reached, shifted
/// ahead by each output's latency, so a half-open window keeps any beat from firing twice.
public enum CountingSchedule {
    /// One event per whole beat in `fromBeat..<toBeat`. Empty when the window is empty or reversed.
    public static func events(meter: Meter, fromBeat: Double, toBeat: Double) -> [CountingEvent] {
        let first = Int(max(0, fromBeat).rounded(.up))
        guard Double(first) < toBeat else { return [] }
        let last = Int((toBeat - 1).rounded(.up))
        guard first <= last else { return [] }
        return (first...last).map { index in
            let beat = Double(index)
            let countsIn = beat / meter.beatsPerCount
            let startsCount = countsIn == countsIn.rounded(.down)
            return CountingEvent(beat: beat,
                                 spokenCount: startsCount ? meter.position(atBeat: beat).count : nil,
                                 haptic: meter.isStrong(beatIndex: index))
        }
    }
}
