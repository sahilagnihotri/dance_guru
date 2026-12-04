import Foundation

/// Where each repeat of a looped figure stands on the floor. A figure that ends turned (the open reverse
/// turn by 270 degrees, the back corte by 135) must start its next repeat where the last one ended, or
/// the couple snaps back by the turn at the loop point (DG-101). Repeat `n` is the figure placed `n`
/// times in a chain, so repeat `n + 1` starts exactly at the pose repeat `n` ends in.
///
/// Carrying is safe on the floor: each repeat rotates the next one by the net turn, so the per repeat
/// travel is rotated around and the chain closes after 360 / gcd turns. Measured with the bundled
/// figures, the open reverse turn stays within 0.84 m of where it began (cycle of 4 repeats) and the back
/// corte within 0.31 m (cycle of 8), so no recentring is needed. A figure whose net turn is a whole
/// number of turns (or none) is not carried: its repeats already join in shape, and a travelling one
/// would walk off the floor guide, so it keeps looping from its own start as before.
public struct LoopCarry: Equatable, Sendable {
    public let step: Step

    public init(step: Step) { self.step = step }

    /// Whether repeats of this figure continue from each other.
    public var carries: Bool {
        let turn = step.netTurn.truncatingRemainder(dividingBy: 360)
        return abs(turn) > 1e-9
    }

    /// The step placed for repeat `loop` (0 is the first), starting at beat 0 of its own sequence.
    public func placed(atLoop loop: Int) -> PlacedStep {
        var current = PlacedStep(step: step, startBeat: 0, offset: .zero)
        guard carries, loop > 0 else { return current }
        for _ in 0..<loop { current = current.placing(step, atBeat: 0) }
        return current
    }

    /// The single figure sequence for repeat `loop`.
    public func sequence(atLoop loop: Int) -> PracticeSequence {
        PracticeSequence(style: step.style, placed: [placed(atLoop: loop)], durationBeats: step.durationBeats)
    }
}
