import Foundation

/// A step placed in a practice sequence: it starts at `startBeat` and its coordinates are shifted by `offset`.
public struct PlacedStep: Equatable, Sendable {
    public var step: Step
    public var startBeat: Double
    public var offset: SIMD2<Double>

    public init(step: Step, startBeat: Double, offset: SIMD2<Double>) {
        self.step = step
        self.startBeat = startBeat
        self.offset = offset
    }
}

public struct PracticeSequence: Equatable, Sendable {
    public var style: Style
    public var placed: [PlacedStep]
    public var durationBeats: Double

    public init(style: Style, placed: [PlacedStep], durationBeats: Double) {
        self.style = style
        self.placed = placed
        self.durationBeats = durationBeats
    }

    /// One step on its own, at the origin, for learning it in isolation.
    public static func single(_ step: Step) -> PracticeSequence {
        PracticeSequence(style: step.style, placed: [PlacedStep(step: step, startBeat: 0, offset: .zero)],
                         durationBeats: step.durationBeats)
    }
}

public struct SequenceRequest: Equatable, Sendable {
    public var style: Style
    public var level: Level
    public var phrases: Int
    public var focusStepId: String?
    public var seed: UInt64

    public init(style: Style, level: Level, phrases: Int, focusStepId: String? = nil, seed: UInt64) {
        self.style = style
        self.level = level
        self.phrases = phrases
        self.focusStepId = focusStepId
        self.seed = seed
    }
}

public enum SequenceError: Error, Equatable {
    /// No step in the library matches the style at or below the requested level.
    case noStepsForStyle(Style)
    /// The matching steps cannot add up to a whole phrase from the current weight.
    case cannotFillPhrase(Style)
}

/// Deterministic, seedable generator (Steele, Lea and Flood, 2014).
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform in (0, 1].
    mutating func unit() -> Double {
        (Double(next() >> 11) + 1) / 9_007_199_254_740_992
    }
}

/// Builds practice sequences that fill whole phrases with steps the dancer can do.
public enum SequenceGenerator {
    /// The point a step is placed by: the middle of the leader's feet.
    static func centre(_ pose: CouplePose) -> SIMD2<Double> {
        (pose.leader.left.pos + pose.leader.right.pos) / 2
    }

    private struct Weights: Equatable {
        var leader: Foot
        var follower: Foot
        init(_ pose: CouplePose) {
            leader = pose.leader.weight
            follower = pose.follower.weight
        }
    }

    public static func generate(_ request: SequenceRequest, library: [Step]) throws -> PracticeSequence {
        let meter = request.style.meter
        let candidates = library
            .filter { !$0.isLesson && $0.style == request.style && $0.level <= request.level && $0.durationBeats > 0 }
            .sorted { $0.id < $1.id }
        guard !candidates.isEmpty else { throw SequenceError.noStepsForStyle(request.style) }

        var rng = SplitMix64(seed: request.seed)
        let focus = request.level == .beginner ? request.focusStepId : nil
        let countsPerPhrase = meter.countsPerPhrase

        var steps: [Step] = []
        var weights: Weights?
        for _ in 0..<max(0, request.phrases) {
            guard let phrase = fill(counts: countsPerPhrase, from: weights, candidates: candidates,
                                    focus: focus, rng: &rng) else {
                throw SequenceError.cannotFillPhrase(request.style)
            }
            steps += phrase
            weights = phrase.last.map { Weights($0.end) }
        }

        var placed: [PlacedStep] = []
        var beat = 0.0
        var offset = SIMD2<Double>(0, 0)
        for (i, step) in steps.enumerated() {
            if i > 0 {
                let prev = placed[i - 1]
                offset = prev.offset + centre(prev.step.end) - centre(step.start)
            }
            placed.append(PlacedStep(step: step, startBeat: beat, offset: offset))
            beat += step.durationBeats
        }
        return PracticeSequence(style: request.style, placed: placed, durationBeats: beat)
    }

    /// Depth first search for steps that add up to exactly `counts`, trying choices in a random order.
    private static func fill(counts: Int, from weights: Weights?, candidates: [Step], focus: String?,
                             rng: inout SplitMix64) -> [Step]? {
        if counts == 0 { return [] }
        let fitting = candidates.filter { step in
            let c = step.durationCounts
            let whole = Int(c.rounded())
            return abs(c - Double(whole)) < StepValidator.tolerance && whole >= 1 && whole <= counts
                && (weights == nil || Weights(step.start) == weights)
        }
        for step in order(fitting, focus: focus, rng: &rng) {
            let used = Int(step.durationCounts.rounded())
            if let rest = fill(counts: counts - used, from: Weights(step.end), candidates: candidates,
                               focus: focus, rng: &rng) {
                return [step] + rest
            }
        }
        return nil
    }

    /// Weighted shuffle (Efraimidis and Spirakis): longer steps tend to come first, so a phrase is not
    /// mostly pauses. With a focus step, it goes first half the time.
    private static func order(_ steps: [Step], focus: String?, rng: inout SplitMix64) -> [Step] {
        var keyed = steps.map { step in (step, -log(rng.unit()) / step.durationCounts) }
        keyed.sort { $0.1 < $1.1 }
        var ordered = keyed.map(\.0)
        if let focus, let i = ordered.firstIndex(where: { $0.id == focus }), rng.unit() <= 0.5 {
            ordered.insert(ordered.remove(at: i), at: 0)
        }
        return ordered
    }
}
