import Foundation
import DanceGuruKit

/// What the Learn screen is showing: one step, whose part is highlighted, and where playback is.
/// Plain data, so it stays off the main actor and is tested without a screen.
struct LearnSession: Equatable {
    let step: Step
    /// The part being shown. Changing it never touches the clock, so the figures keep their place.
    var role: Role
    var clock: PlaybackClock
    var playing = true
    /// Counts to repeat, 1-based within the step. Starts as the whole step.
    private(set) var loopCounts: ClosedRange<Int>
    /// How many times the whole step has wrapped, so a turned figure's next repeat starts where the last
    /// ended (DG-101). Stays 0 while only part of the step loops, since that part does not end turned.
    private(set) var repeats = 0

    /// The floor sequence for the repeat now playing.
    var sequence: PracticeSequence { LoopCarry(step: step).sequence(atLoop: repeats) }

    /// Typical practice tempos, the middle of each style's range in the rhythm synth. Ballroom tango is
    /// the middle of its 31 to 33 bars a minute, 128 quicks.
    static func defaultTempo(_ style: Style) -> Double {
        switch style {
        case .tango: 120
        case .milonga: 100
        case .vals: 160
        case .ballroomTango: 128
        }
    }

    init(step: Step, role: Role, speed: Double = 0.5) {
        self.step = step
        self.role = role
        clock = PlaybackClock(tempoBPM: Self.defaultTempo(step.style), speed: speed)
        loopCounts = 1...Self.counts(in: step)
    }

    static func counts(in step: Step) -> Int {
        max(1, Int(step.durationCounts.rounded(.up)))
    }

    var stepCounts: Int { Self.counts(in: step) }
    var meter: Meter { step.style.meter }
    var beat: Double { clock.beat }
    var position: CountPosition { meter.position(atBeat: beat) }

    /// The beats the loop plays, start inclusive, end exclusive.
    var loopBeats: Range<Double> {
        let perCount = meter.beatsPerCount
        let start = Double(loopCounts.lowerBound - 1) * perCount
        let end = min(Double(loopCounts.upperBound) * perCount, max(step.durationBeats, perCount))
        return start..<max(end, start + perCount / 2)
    }

    /// Repeat only these counts. Out of range values are pulled into the step; a beat outside the new
    /// loop jumps to its start.
    mutating func setLoop(_ counts: ClosedRange<Int>) {
        let first = min(max(counts.lowerBound, 1), stepCounts)
        let last = min(max(counts.upperBound, first), stepCounts)
        loopCounts = first...last
        // Only a part of the step stops carrying the turn. Setting the whole step again keeps the frame.
        if loopCounts != 1...stepCounts { repeats = 0 }
        if !loopBeats.contains(beat) { clock.sync(toBeat: loopBeats.lowerBound) }
    }

    mutating func advance(seconds: Double) {
        guard playing else { return }
        clock.advance(seconds: seconds, meter: meter)
        let loop = loopBeats
        if beat >= loop.upperBound {
            let length = loop.upperBound - loop.lowerBound
            // One call can span several loops, and each wrap carries the turn.
            if loopCounts == 1...stepCounts { repeats += max(1, Int(((beat - loop.lowerBound) / length).rounded(.down))) }
            clock.sync(toBeat: loop.lowerBound + (beat - loop.upperBound).truncatingRemainder(dividingBy: length))
        } else if beat < loop.lowerBound {
            clock.sync(toBeat: loop.lowerBound)
        }
    }

    /// The movement playing now, or nil for a step with none.
    var movementIndex: Int? {
        guard !step.movements.isEmpty else { return nil }
        return step.movements.firstIndex { beat < $0.endBeat } ?? step.movements.count - 1
    }

    /// What to do now, in words, for the part being shown.
    var cue: String {
        guard let index = movementIndex else { return "" }
        return step.movements[index].cue.text(for: role)
    }
}

/// Seconds of playback since the previous display frame. The first frame after a start only sets the
/// mark, and a frame that does not move time forward gives nothing, so a frame delivered twice advances
/// the clock once.
struct FrameStep: Equatable {
    private(set) var last: Date?

    /// Forget the mark, so the next frame starts a fresh run instead of counting the paused time.
    mutating func reset() { last = nil }

    mutating func elapsed(at now: Date) -> TimeInterval? {
        guard let last else {
            self.last = now
            return nil
        }
        guard now > last else { return nil }
        self.last = now
        return now.timeIntervalSince(last)
    }
}
