import Foundation

/// Drives the figures' beat position from wall clock time, at a practice speed, optionally looping a
/// range of counts. The beat tracker can pull it into line with the music through `sync(toBeat:)`.
public struct PlaybackClock: Equatable, Sendable {
    public static let speedRange = 0.1...1.25
    /// The practice speeds the stage's slower and faster buttons step through.
    public static let speedSteps: [Double] = [0.1, 0.25, 0.5, 0.75, 1.0, 1.25]

    /// The next step below `speed`, or the slowest step when already there.
    public static func slower(than speed: Double) -> Double {
        speedSteps.last { $0 < speed - 1e-9 } ?? speedSteps[0]
    }

    /// The next step above `speed`, or the fastest step when already there.
    public static func faster(than speed: Double) -> Double {
        speedSteps.first { $0 > speed + 1e-9 } ?? speedSteps[speedSteps.count - 1]
    }

    public var tempoBPM: Double
    /// Fraction of the music's tempo, clamped to `speedRange`.
    public var speed: Double {
        get { storedSpeed }
        set { storedSpeed = min(max(newValue, Self.speedRange.lowerBound), Self.speedRange.upperBound) }
    }
    /// Counts to repeat, 1-based within whichever phrase is playing. Nil plays straight through.
    public var loop: ClosedRange<Int>?
    /// Show the figures mirrored left to right. The clock only carries the flag for the view.
    public var mirrored: Bool
    public private(set) var beat: Double = 0

    private var storedSpeed = 1.0

    public init(tempoBPM: Double, speed: Double = 1, loop: ClosedRange<Int>? = nil, mirrored: Bool = false) {
        self.tempoBPM = tempoBPM
        self.loop = loop
        self.mirrored = mirrored
        self.speed = speed
    }

    public mutating func advance(seconds: Double, meter: Meter) {
        guard seconds > 0, tempoBPM > 0 else { return }
        let before = beat
        beat += seconds * tempoBPM / 60 * speed
        guard let loop else { return }
        let first = min(max(loop.lowerBound, 1), meter.countsPerPhrase)
        let last = min(max(loop.upperBound, first), meter.countsPerPhrase)
        let phraseStart = (before / meter.beatsPerPhrase).rounded(.down) * meter.beatsPerPhrase
        let start = phraseStart + Double(first - 1) * meter.beatsPerCount
        let end = phraseStart + Double(last) * meter.beatsPerCount
        // Only a crossing of the loop's end wraps, so a beat before the loop plays into it.
        if before < end, beat >= end {
            beat = start + (beat - end).truncatingRemainder(dividingBy: end - start)
        }
    }

    public mutating func sync(toBeat newBeat: Double) {
        beat = max(0, newBeat)
    }
}
