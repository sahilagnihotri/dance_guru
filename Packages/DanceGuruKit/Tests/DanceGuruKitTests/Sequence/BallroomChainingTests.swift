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

    /// DG-123: the five step (advanced, not bundled in release 1, DG-160) only follows a figure de Boer lists before
    /// it. The figure itself is not in the bundle, so the test stands one in: the bundled closed promenade under the
    /// five step's id and level, which has the same start and end weights and a whole number of counts.
    @Test func fiveStepOnlyFollowsItsChartedPredecessors() throws {
        var stand = try #require(Self.library.first { $0.id == "ballroom.tango.promenade" })
        stand.id = "ballroom.tango.five.step"
        stand.level = .advanced
        let library = Self.library + [stand]
        let allowed: Set = ["ballroom.tango.walks", "ballroom.tango.promenade", "ballroom.tango.rock.turn",
                            "ballroom.tango.side.step", "ballroom.tango.open.reverse.turn", "ballroom.tango.back.corte"]
        var placed = 0, wrong: [String] = []
        for seed in UInt64(0)..<200 {
            let ids = try SequenceGenerator.generate(SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 3,
                                                                     focusStepId: nil, seed: seed), library: library)
                .placed.map(\.step.id)
            for (i, id) in ids.enumerated() where id == stand.id {
                placed += 1
                if i > 0 && !allowed.contains(ids[i - 1]) { wrong.append("\(seed): after \(ids[i - 1])") }
            }
        }
        #expect(placed > 50, "the five step was hardly used: \(placed)")
        #expect(wrong.isEmpty, "\(wrong.count) after a figure the chart does not list, first \(wrong.prefix(3))")
    }

    /// DG-163: de Boer lists only the RF walk and the closed promenade before the open reverse turn among library
    /// figures (http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html).
    @Test func openReverseTurnOnlyFollowsItsChartedPredecessors() throws {
        let allowed: Set = ["ballroom.tango.walks", "ballroom.tango.promenade", "ballroom.tango.five.step"]
        var placed = 0, wrong: [String] = []
        for level in [Level.intermediate, .advanced] {
            for seed in UInt64(0)..<200 {
                let ids = try make(level, seed: seed).placed.map(\.step.id)
                for (i, id) in ids.enumerated() where id == "ballroom.tango.open.reverse.turn" {
                    placed += 1
                    if i > 0 && !allowed.contains(ids[i - 1]) { wrong.append("\(level) \(seed): after \(ids[i - 1])") }
                }
            }
        }
        #expect(placed > 50, "the open reverse turn was hardly used: \(placed)")
        #expect(wrong.isEmpty, "\(wrong.count) after a figure the chart does not list, first \(wrong.prefix(3))")
    }
}
