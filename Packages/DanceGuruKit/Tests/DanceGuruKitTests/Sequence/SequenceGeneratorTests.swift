import Testing
@testable import DanceGuruKit

/// Synthetic milonga steps (one movement per count) whose end weight differs from their start weight,
/// so a generator that ignores weight would break continuity. Real content always ends where it starts.
enum SwitchLibrary {
    static let cue = Cue(leader: "", follower: "")

    static func make(id: String, startOnLeft: Bool, counts: Int, endOnLeft: Bool, level: Level = .beginner) -> Step {
        let lw: Foot = startOnLeft ? .left : .right
        let start = CouplePose(leader: Fixture.leader((-0.06, 0), (0.06, 0), lw),
                               follower: Fixture.follower((0.06, 0.35), (-0.06, 0.35), lw.other))
        var movements: [Movement] = []
        var w = lw
        let perCount = Style.milonga.meter.beatsPerCount
        for i in 0..<counts {
            if i == counts - 1 { w = endOnLeft ? .left : .right } else { w = w.other }
            movements.append(Movement(startBeat: Double(i) * perCount, beats: perCount,
                                      leader: Fixture.leader((-0.06, 0), (0.06, 0), w),
                                      follower: Fixture.follower((0.06, 0.35), (-0.06, 0.35), w.other),
                                      cue: cue))
        }
        return Step(schemaVersion: 1, id: id, dance: .tango, style: .milonga, level: level, name: id,
                    embrace: .close, reviewed: false, start: start, movements: movements, teachingNotes: [])
    }

    static let steps: [Step] = [
        make(id: "s.leftToRight", startOnLeft: true, counts: 1, endOnLeft: false),
        make(id: "s.rightToLeft", startOnLeft: false, counts: 1, endOnLeft: true),
        make(id: "s.leftToLeft3", startOnLeft: true, counts: 3, endOnLeft: true),
        make(id: "s.rightToRight2", startOnLeft: false, counts: 2, endOnLeft: false),
    ]
}

@Suite("Sequence generator")
struct SequenceGeneratorTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []

    func request(_ style: Style, _ level: Level, phrases: Int = 3, focus: String? = nil, seed: UInt64) -> SequenceRequest {
        SequenceRequest(style: style, level: level, phrases: phrases, focusStepId: focus, seed: seed)
    }

    func ids(_ s: PracticeSequence) -> [String] { s.placed.map(\.step.id) }

    /// The figures of one style and exactly one level that fit inside a phrase: the ones the generator can place.
    static func figureIDs(_ style: Style, _ level: Level) -> Set<String> {
        let counts = Double(style.meter.countsPerPhrase)
        return Set(library.filter {
            !$0.isLesson && $0.style == style && $0.level == level
                && $0.durationBeats / style.meter.beatsPerCount <= counts + 1e-9
        }.map(\.id))
    }

    @Test func sameSeedSameSequence() throws {
        let a = try SequenceGenerator.generate(request(.tango, .intermediate, seed: 42), library: Self.library)
        let b = try SequenceGenerator.generate(request(.tango, .intermediate, seed: 42), library: Self.library)
        #expect(a == b)
        let others = try (1...10).map { try ids(SequenceGenerator.generate(request(.tango, .intermediate, seed: $0), library: Self.library)) }
        #expect(Set(others).count > 1, "every seed gave the same sequence")
    }

    @Test func respectsLevel() throws {
        for seed in UInt64(0)..<200 {
            for style in Style.allCases {
                let s = try SequenceGenerator.generate(request(style, .beginner, seed: seed), library: Self.library)
                for p in s.placed {
                    #expect(p.step.level == .beginner, "\(p.step.id) at seed \(seed)")
                    #expect(p.step.style == style)
                }
            }
        }
    }

    @Test func intermediateUsesIntermediateSteps() throws {
        var seen = Set<String>()
        for seed in UInt64(0)..<200 {
            let s = try SequenceGenerator.generate(request(.tango, .intermediate, seed: seed), library: Self.library)
            seen.formUnion(s.placed.filter { $0.step.level == .intermediate }.map(\.step.id))
        }
        // Every intermediate figure that fits a phrase turns up, so a new figure is checked without editing this list.
        #expect(seen == Self.figureIDs(.tango, .intermediate))
        #expect(seen.isSuperset(of: ["tango.crosswalk", "tango.giro.left", "tango.ocho.cortado", "tango.ochos.back", "tango.ochos.forward", "tango.walk.syncopa"]))
    }

    @Test func fillsWholePhrases() throws {
        for style in Style.allCases {
            let perPhrase = style.meter.beatsPerPhrase
            for level in [Level.beginner, .intermediate] {
                for seed in UInt64(0)..<200 {
                    let s = try SequenceGenerator.generate(request(style, level, phrases: 3, seed: seed), library: Self.library)
                    #expect(abs(s.durationBeats - 3 * perPhrase) < 1e-9)
                    var beat = 0.0
                    for p in s.placed {
                        #expect(abs(p.startBeat - beat) < 1e-9, "gap or overlap at \(p.step.id)")
                        let end = beat + p.step.durationBeats
                        let phraseOfStart = (beat / perPhrase + 1e-9).rounded(.down)
                        let phraseOfLastBeat = ((end - 1e-9) / perPhrase).rounded(.down)
                        // Ballroom figures do not add up to a phrase (DG-112, BallroomChaining), so only the
                        // sequence as a whole fills whole phrases there.
                        if style.dance != .ballroom {
                            #expect(phraseOfStart == phraseOfLastBeat, "\(p.step.id) crosses a phrase boundary at seed \(seed)")
                        }
                        beat = end
                    }
                    #expect(abs(beat - s.durationBeats) < 1e-9)
                }
            }
        }
    }

    @Test func weightIsContinuous() throws {
        for seed in UInt64(0)..<200 {
            for library in [Self.library, SwitchLibrary.steps] {
                let s = try SequenceGenerator.generate(request(.milonga, .beginner, phrases: 4, seed: seed), library: library)
                for (prev, next) in zip(s.placed, s.placed.dropFirst()) {
                    #expect(prev.step.end.leader.weight == next.step.start.leader.weight, "seed \(seed): \(prev.step.id) to \(next.step.id)")
                    #expect(prev.step.end.follower.weight == next.step.start.follower.weight)
                }
            }
        }
    }

    @Test func switchLibraryActuallySwitches() throws {
        // Guard on the fixture: without the switching steps the weight test above would be vacuous.
        var used = Set<String>()
        for seed in UInt64(0)..<50 {
            used.formUnion(try ids(SequenceGenerator.generate(request(.milonga, .beginner, phrases: 4, seed: seed), library: SwitchLibrary.steps)))
        }
        #expect(used.contains("s.leftToRight") && used.contains("s.rightToLeft"))
    }

    @Test func centreIsContinuous() throws {
        for seed in UInt64(0)..<200 {
            let s = try SequenceGenerator.generate(request(.tango, .intermediate, seed: seed), library: Self.library)
            #expect(s.placed.first?.offset == SIMD2(0, 0))
            for (prev, next) in zip(s.placed, s.placed.dropFirst()) {
                let ended = prev.world(SequenceGenerator.centre(prev.step.end))
                let starts = next.world(SequenceGenerator.centre(next.step.start))
                #expect(StepValidator.distance(ended, starts) < 1e-9, "seed \(seed): \(prev.step.id) to \(next.step.id)")
            }
        }
    }

    /// True when every foot of both dancers is in the same place (within `metres`) pointing the same way,
    /// with the same torso facing and weight.
    static func samePlace(_ a: CouplePose, _ b: CouplePose, metres: Double = 1e-9) -> Bool {
        Role.allCases.allSatisfy { role in
            let pa = a.pose(for: role), pb = b.pose(for: role)
            return pa.weight == pb.weight && StepValidator.sameAngle(pa.torso, pb.torso)
                && Foot.allCases.allSatisfy { foot in
                    StepValidator.distance(pa.placement(foot).pos, pb.placement(foot).pos) < metres
                        && StepValidator.sameAngle(pa.placement(foot).angle, pb.placement(foot).angle)
                }
        }
    }

    @Test func turnedFigureHandsOverInTheTurnedFrame() {
        // Figure one ends a quarter turn to the left; figure two (a walk forward) must start there, facing
        // that way, and walk along the turned forward, which on the floor is -x.
        let turn = Fixture.quarterTurnLeft(), walk = Fixture.step()
        let placed = SequenceGenerator.chain([turn, walk])
        #expect(placed.map(\.rotation) == [0, 90])
        #expect(placed[1].startBeat == turn.durationBeats)
        #expect(Self.samePlace(placed[0].world(turn.end), placed[1].world(walk.start)))
        let start = placed[1].world(walk.start), end = placed[1].world(walk.end)
        #expect(StepValidator.sameAngle(start.leader.torso, 90) && StepValidator.sameAngle(start.follower.torso, 270))
        let travel = SequenceGenerator.centre(end) - SequenceGenerator.centre(start)
        #expect(StepValidator.distance(travel, SIMD2(-0.30, 0)) < 1e-9, "\(travel)")
        // Turns add up: a second quarter turn leaves the couple facing the other way.
        let twice = SequenceGenerator.chain([turn, turn, walk])
        #expect(twice.map(\.rotation) == [0, 90, 180])
        #expect(Self.samePlace(twice[1].world(turn.end), twice[2].world(walk.start)))
    }

    @Test func everyFootIsContinuousAcrossTurns() throws {
        // Generated sequences, from the bundled figures and from a library with a turning figure in it:
        // where one figure ends, the next begins, every foot of both dancers, not only the leader's centre.
        let turning = [Fixture.quarterTurnLeft(id: "t.turn"), Fixture.step(id: "t.walk")]
        var turned = 0
        for seed in UInt64(0)..<100 {
            for (style, library) in [(Style.tango, Self.library), (.ballroomTango, Self.library), (.tango, turning)] {
                let s = try SequenceGenerator.generate(request(style, .advanced, seed: seed), library: library)
                for (prev, next) in zip(s.placed, s.placed.dropFirst()) {
                    #expect(Self.samePlace(prev.world(prev.step.end), next.world(next.step.start), metres: 0.002),
                            "seed \(seed): \(prev.step.id) to \(next.step.id)")
                    if next.rotation != 0 { turned += 1 }
                }
            }
        }
        #expect(turned > 0, "no sequence placed a figure after a turn, so the check above proved nothing")
    }

    /// Words that name a place in the room. The generator chains any ballroom figure after any other and
    /// turns each one by what the figures before it turned (DG-103), so a figure does not start in the room
    /// alignment it was charted from: the back corte, charted backing the line of dance, can follow a figure
    /// that ends facing diagonally to the wall. A cue that names the room is then false, so cues say where to
    /// go relative to the dancer instead.
    static let roomWords = ["line of dance", "wall", "centre", "center", "diagonal"]

    @Test func ballroomCuesHoldAfterAnyPredecessor() throws {
        var chainedAfter: Set<String> = [], naming: Set<String> = []
        for seed in UInt64(0)..<200 {
            let s = try SequenceGenerator.generate(request(.ballroomTango, .advanced, seed: seed), library: Self.library)
            for (i, placed) in s.placed.enumerated() {
                if i > 0 { chainedAfter.insert(placed.step.id) }
                for m in placed.step.movements {
                    for text in [m.cue.leader, m.cue.follower]
                    where Self.roomWords.contains(where: text.lowercased().contains) {
                        naming.insert("\(placed.step.id): \(text)")
                    }
                }
            }
        }
        #expect(naming.isEmpty, "cues that name the room: \(naming.sorted())")
        // Every ballroom figure was placed after another figure at least once, so the check above saw each
        // one in a position where its charted room alignment does not hold.
        let figures = Set(Self.library.filter { !$0.isLesson && $0.style == .ballroomTango }.map(\.id))
        #expect(figures.subtracting(chainedAfter).isEmpty, "never chained after another: \(figures.subtracting(chainedAfter).sorted())")
    }

    @Test func fillsPhraseWithPausesWhenFewSteps() throws {
        let pausesOnly = Self.library.filter { $0.id == "milonga.pause" }
        let s = try SequenceGenerator.generate(request(.milonga, .beginner, phrases: 2, seed: 7), library: pausesOnly)
        #expect(ids(s) == Array(repeating: "milonga.pause", count: 16))

        var seen = Set<String>()
        for seed in UInt64(0)..<100 {
            seen.formUnion(try ids(SequenceGenerator.generate(request(.milonga, .beginner, seed: seed), library: Self.library)))
        }
        #expect(seen == Self.figureIDs(.milonga, .beginner))
        #expect(seen.isSuperset(of: ["milonga.pause", "milonga.side", "milonga.walk"]))
    }

    @Test func focusStepRepeatsAtBeginner() throws {
        func count(_ focus: String?) throws -> Int {
            var total = 0
            for seed in UInt64(0)..<100 {
                let s = try SequenceGenerator.generate(request(.tango, .beginner, phrases: 2, focus: focus, seed: seed), library: Self.library)
                total += ids(s).filter { $0 == "tango.rock" }.count
            }
            return total
        }
        let without = try count(nil)
        let with = try count("tango.rock")
        #expect(with > 2 * without, "focus \(with) vs without \(without)")
    }

    @Test func throwsWhenNoSteps() {
        let tangoOnly = Self.library.filter { $0.style == .tango }
        #expect(throws: SequenceError.noStepsForStyle(.vals)) {
            try SequenceGenerator.generate(request(.vals, .advanced, seed: 1), library: tangoOnly)
        }
        let intermediateOnly = Self.library.filter { $0.level == .intermediate && $0.style == .tango }
        #expect(throws: SequenceError.noStepsForStyle(.tango)) {
            try SequenceGenerator.generate(request(.tango, .beginner, seed: 1), library: intermediateOnly)
        }
    }

    @Test func throwsWhenPhraseCannotBeFilled() {
        // Three count steps can never fill an eight count phrase.
        let threes = [SwitchLibrary.make(id: "s.three", startOnLeft: true, counts: 3, endOnLeft: true)]
        #expect(throws: SequenceError.cannotFillPhrase(.milonga)) {
            try SequenceGenerator.generate(request(.milonga, .beginner, seed: 1), library: threes)
        }
    }

    /// Lessons are for Learn only: a lesson copy of a real beginner figure in every style, valid and
    /// placeable, never appears in a generated sequence, not even when it is the focus step.
    @Test func neverPlacesLessons() throws {
        var lessons: [Step] = []
        for style in Style.allCases {
            var lesson = try #require(Self.library.first { $0.style == style && $0.level == .beginner && !$0.isLesson })
            lesson.id = "lesson.\(lesson.id)"
            lesson.kind = .lesson
            lessons.append(lesson)
        }
        let library = Self.library + lessons
        var placed = 0
        for seed in UInt64(0)..<200 {
            for style in Style.allCases {
                for level in [Level.beginner, .intermediate] {
                    for focus in [nil, lessons.first { $0.style == style }?.id] {
                        let s = try SequenceGenerator.generate(request(style, level, focus: focus, seed: seed), library: library)
                        placed += s.placed.count
                        let placedLessons = s.placed.filter(\.step.isLesson).map(\.step.id)
                        #expect(placedLessons.isEmpty, "lessons placed at seed \(seed)")
                    }
                }
            }
        }
        #expect(placed > 0)
    }

    @Test func zeroPhrasesIsEmpty() throws {
        let s = try SequenceGenerator.generate(request(.tango, .beginner, phrases: 0, seed: 1), library: Self.library)
        #expect(s.placed.isEmpty && s.durationBeats == 0)
    }
}
