import Testing
@testable import DanceGuruKit

/// DG-112. The ballroom generator chained any figure after any other and filled each 16 beat phrase to the
/// brim, so the figures that do not add up to a phrase were padded with one count pauses, and the same figure
/// could repeat. Chaining now follows the syllabus order that is sourced: two walks and the progressive link
/// are "usually followed by closed promenade" (de Boer, dance.djurredeboer.nl/standard/tango.html, and the
/// ISTD Bronze tango technique as quoted in agent-notes/ballroom-research.md line 53).
@Suite("Ballroom chaining")
struct BallroomChainingTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []
    static let pause = "ballroom.tango.pause"

    func make(_ level: Level, seed: UInt64, phrases: Int = 3) throws -> PracticeSequence {
        try SequenceGenerator.generate(SequenceRequest(style: .ballroomTango, level: level, phrases: phrases,
                                                       focusStepId: nil, seed: seed), library: Self.library)
    }

    func pauseShare(_ s: PracticeSequence) -> Double {
        let pauses = s.placed.filter { $0.step.id == Self.pause }.reduce(0.0) { $0 + $1.step.durationBeats }
        return pauses / s.durationBeats
    }

    @Test func sequencesAreNotMostlyPauses() throws {
        var total = 0.0, worst = 0.0
        for level in [Level.beginner, .intermediate] {
            for seed in UInt64(0)..<200 {
                let share = pauseShare(try make(level, seed: seed))
                total += share
                worst = max(worst, share)
            }
        }
        let mean = total / 400
        #expect(mean < 0.08, "mean pause share \(mean)")
        #expect(worst <= 0.25, "worst pause share \(worst)")
    }

    @Test func noFigureRepeatsBackToBack() throws {
        var repeats: [String] = []
        for level in [Level.beginner, .intermediate] {
            for seed in UInt64(0)..<200 {
                let ids = try make(level, seed: seed).placed.map(\.step.id)
                for (a, b) in zip(ids, ids.dropFirst()) where a == b && a != Self.pause { repeats.append("\(level) \(seed): \(a)") }
            }
        }
        #expect(repeats.isEmpty, "\(repeats.count) repeats, first \(repeats.prefix(3))")
    }

    @Test func intermediateDiffersFromBeginner() throws {
        var differing = 0, usingOwnLevel = 0
        for seed in UInt64(0)..<200 {
            let b = try make(.beginner, seed: seed), i = try make(.intermediate, seed: seed)
            if b.placed.map(\.step.id) != i.placed.map(\.step.id) { differing += 1 }
            if i.placed.contains(where: { $0.step.level == .intermediate }) { usingOwnLevel += 1 }
            #expect(!b.placed.contains { $0.step.level != .beginner })
        }
        #expect(differing >= 190, "only \(differing) of 200 seeds differ between beginner and intermediate")
        #expect(usingOwnLevel >= 190, "only \(usingOwnLevel) of 200 intermediate sequences use an intermediate figure")
    }

    /// There is no advanced ballroom content yet, so advanced can only equal intermediate. This pins that
    /// reason: the day an advanced figure is added, advanced must differ.
    @Test func advancedEqualsIntermediateOnlyWithoutAdvancedContent() throws {
        let hasAdvanced = Self.library.contains { !$0.isLesson && $0.style == .ballroomTango && $0.level == .advanced }
        let same = try (0..<50).allSatisfy { seed in
            try make(.advanced, seed: UInt64(seed)) == make(.intermediate, seed: UInt64(seed))
        }
        #expect(same == !hasAdvanced)
    }

    @Test func walksAreFollowedByClosedPromenade() throws {
        var afterWalks = 0, promenade = 0
        for level in [Level.beginner, .intermediate] {
            for seed in UInt64(0)..<200 {
                let ids = try make(level, seed: seed).placed.map(\.step.id)
                for (a, b) in zip(ids, ids.dropFirst()) where a == "ballroom.tango.walks" && b != Self.pause {
                    afterWalks += 1
                    if b == "ballroom.tango.promenade" { promenade += 1 }
                }
            }
        }
        #expect(afterWalks > 50, "walks were hardly followed by a figure at all: \(afterWalks)")
        #expect(Double(promenade) / Double(max(afterWalks, 1)) >= 0.5, "\(promenade) of \(afterWalks)")
    }
}
