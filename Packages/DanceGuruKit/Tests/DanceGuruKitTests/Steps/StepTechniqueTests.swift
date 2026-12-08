import Foundation
import Testing
@testable import DanceGuruKit

/// The defining feature of each library step, so a step that loses its character fails here and not only
/// the generic validator (which accepts any physically possible figure).
@Suite("Step technique")
struct StepTechniqueTests {
    static func bundled(_ id: String) throws -> Step {
        try #require(try StepLibrary.loadBundled().first { $0.id == id }, "missing step \(id)")
    }

    static func weights(_ step: Step, _ role: Role) -> [Foot] {
        step.movements.map { $0.end.pose(for: role).weight }
    }

    /// Timing per the DG-40 ruling (d), agent-notes/research-argentine.md: "one, three, one" (learntodancetango.com
    /// vals timing video): forward on beat 1, side on beat 3, close on the next beat 1, then the same going back,
    /// four bars of 3/4.
    @Test func valsBoxIsForwardSideCloseBackSideClose() throws {
        let step = try Self.bundled("vals.box")
        #expect(step.movements.count == 6)
        #expect(step.movements.map(\.beats) == [2, 1, 3, 2, 1, 3], "beats \(step.movements.map(\.beats))")
        let perBar = Double(step.style.meter.beatsPerBar)
        #expect(step.movements.map { $0.startBeat.truncatingRemainder(dividingBy: perBar) + 1 } == [1, 3, 1, 1, 3, 1],
                "steps on beats of the bar")
        #expect(step.durationCounts == 4)
        #expect(Self.weights(step, .leader) == [.right, .left, .right, .left, .right, .left])
        #expect(Self.weights(step, .follower) == [.left, .right, .left, .right, .left, .right])
        let m = step.movements
        // Leader forward, then back; follower the opposite.
        #expect(m[0].leader.right.pos.y > step.start.leader.right.pos.y)
        #expect(m[3].leader.left.pos.y < m[2].leader.left.pos.y)
        #expect(m[0].follower.left.pos.y > step.start.follower.left.pos.y)
        #expect(m[3].follower.right.pos.y < m[2].follower.right.pos.y)
        // The side steps go to the leader's left and back to the right, both partners the same way.
        #expect(m[1].leader.left.pos.x < m[0].leader.right.pos.x - 0.2)
        #expect(m[1].follower.right.pos.x < m[0].follower.right.pos.x - 0.1)
        #expect(m[4].leader.right.pos.x > m[3].leader.right.pos.x + 0.15)
        // The closes bring the feet together and take weight.
        for i in [2, 5] {
            #expect(StepValidator.isCollected(m[i].leader))
            #expect(StepValidator.isCollected(m[i].follower))
        }
    }

    @Test func milongaSyncopatedWalkIsQuickQuickSlowTwice() throws {
        let step = try Self.bundled("milonga.walk.syncopa")
        #expect(step.style == .milonga)
        #expect(step.movements.map(\.beats) == [0.5, 0.5, 1, 0.5, 0.5, 1])
        #expect(step.durationCounts == 2)
        #expect(Self.weights(step, .leader) == [.right, .left, .right, .left, .right, .left])
        #expect(Self.weights(step, .follower) == [.left, .right, .left, .right, .left, .right])
        // Leader walks forward on every step but the last, which is a close; the follower walks back.
        let m = step.movements
        let leaderY = m.map { $0.leader.placement($0.leader.weight).pos.y }
        let followerY = m.map { $0.follower.placement($0.follower.weight).pos.y }
        for i in 1..<5 {
            #expect(leaderY[i] > leaderY[i - 1], "leader step \(i)")
            #expect(followerY[i] > followerY[i - 1], "follower step \(i)")
        }
        #expect(StepValidator.isCollected(m[5].leader))
        #expect(abs(leaderY[5] - leaderY[4]) < 0.001)
    }

    @Test func milongaTraspieSideIsSideCloseSideAndTravelsRight() throws {
        let step = try Self.bundled("milonga.traspie.side")
        #expect(step.movements.map(\.beats) == [0.5, 0.5, 1, 2])
        #expect(Self.weights(step, .leader) == [.right, .left, .right, .left])
        #expect(Self.weights(step, .follower) == [.left, .right, .left, .right])
        let m = step.movements
        // Side steps move to the leader's right (+x) and never forward or back.
        #expect(m[0].leader.right.pos.x > step.start.leader.right.pos.x + 0.2)
        #expect(m[2].leader.right.pos.x > m[0].leader.right.pos.x + 0.1)
        #expect(m[2].leader.right.pos.y == 0 && m[0].leader.right.pos.y == 0)
        // The second step is a close that takes weight: feet together, weight on the closing left.
        #expect(StepValidator.isCollected(m[1].leader))
        #expect(StepValidator.isCollected(m[1].follower))
        #expect(m[1].leader.left.pos.x > step.start.leader.right.pos.x)
        #expect(step.end.leader.left.pos.x > 0.25)
    }

    @Test func tangoWalkSyncopaIsSlowFourQuicksSlow() throws {
        let step = try Self.bundled("tango.walk.syncopa")
        #expect(step.style == .tango)
        #expect(step.movements.map(\.beats) == [2, 1, 1, 1, 1, 2])
        #expect(step.durationCounts == 4)
        #expect(Self.weights(step, .leader) == [.right, .left, .right, .left, .right, .left])
        #expect(Self.weights(step, .follower) == [.left, .right, .left, .right, .left, .right])
        let m = step.movements
        let leaderY = m.map { $0.leader.placement($0.leader.weight).pos.y }
        let followerY = m.map { $0.follower.placement($0.follower.weight).pos.y }
        for i in 1..<5 {
            #expect(leaderY[i] > leaderY[i - 1], "leader step \(i)")
            #expect(followerY[i] > followerY[i - 1], "follower step \(i)")
        }
        #expect(StepValidator.isCollected(m[5].leader) && StepValidator.isCollected(m[5].follower))
        #expect(abs(leaderY[5] - leaderY[4]) < 0.001)
    }
    /// Cross system: on the two cross system walks both partners step onto the same foot. Every foot the leader puts
    /// down lands at least 0.1 m from both of the follower's feet, so he never steps onto her trailing foot
    /// mark (two legs in one track meet at the knee).
    @Test func crosswalkIsSameFootAndTheLeaderNeverLandsOnHerFoot() throws {
        let step = try Self.bundled("tango.crosswalk")
        #expect(step.movements.count == 7)
        let lw = Self.weights(step, .leader), fw = Self.weights(step, .follower)
        // Two cross system steps (an even number, see the teaching note): same foot for both partners.
        #expect(Array(lw[2...3]) == [.right, .left])
        #expect(Array(lw[2...3]) == Array(fw[2...3]))
        // Parallel before and after: opposite feet, from the exit weight change to the end.
        #expect(lw[0] != fw[0])
        for i in 4...6 { #expect(lw[i] != fw[i], "movement \(i) is still in cross system") }
        var before = step.start.leader
        for (i, m) in step.movements.enumerated() {
            for foot in Foot.allCases where before.placement(foot).pos != m.leader.placement(foot).pos {
                let landing = m.leader.placement(foot).pos
                for herFoot in Foot.allCases {
                    let d = StepValidator.distance(landing, m.follower.placement(herFoot).pos)
                    #expect(d >= 0.1, "movement \(i): leader \(foot) lands \(d) m from follower \(herFoot)")
                }
            }
            before = m.leader
        }
        #expect(StepValidator.issues(in: step).isEmpty)
    }

    // The turns circling the leader's axis are pinned in GiroAxisTests.

    static let embraceLessons = ["tango.lesson.embrace.close", "tango.lesson.embrace.open", "tango.lesson.embrace.v"]

    /// Shoulder to shoulder gaps at the start of a lesson, on the models' proportions.
    static func gaps(_ id: String) throws -> (closedSide: Double, openSide: Double) {
        let solver = CouplePoseSolver()
        let seq = CouplePoseSolverTests.single(try bundled(id))
        func fit(_ role: Role) -> BodyPose {
            HumanRetarget.refit(solver.pose(sequence: seq, atBeat: 0, role: role), to: .for(role),
                                solverAnkleHeight: solver.dimensions.ankleHeight)
        }
        return HumanRetarget.chestGaps(leader: fit(.leader), follower: fit(.follower))
    }

    /// Close is square (both sides equal); open stands further apart on both sides; the V is closer on the
    /// leader's right and the follower's left than on the joined hands side.
    @Test func embraceLessonsDistance() throws {
        let close = try Self.gaps("tango.lesson.embrace.close"), open = try Self.gaps("tango.lesson.embrace.open")
        let v = try Self.gaps("tango.lesson.embrace.v")
        print("EMBRACE lesson gaps: close \(close), open \(open), v \(v)")
        #expect(abs(close.closedSide - close.openSide) < 0.005)
        #expect(open.closedSide > close.closedSide + 0.05 && open.openSide > close.openSide + 0.05)
        #expect(abs(open.closedSide - open.openSide) < 0.005)
        #expect(v.openSide - v.closedSide > 0.08, "the V must be closer on the leader's right side")
        for id in Self.embraceLessons {
            let step = try Self.bundled(id)
            #expect(step.isLesson, "\(id) is not marked a lesson")
            #expect(step.embrace.rawValue == String(id.split(separator: ".").last ?? ""))
        }
    }

    /// The open embrace lesson stands at the open figures' distance, which gives the sourced chest gap of 4 to 6
    /// inches (tangotopics; research R9 and T12, DG-179). The notes give the distance the data uses and how much
    /// further apart than close embrace it is, cite the band and the Tango-L minority view, and ask a teacher to
    /// confirm. No source gives a lean, so the note must not claim one.
    @Test func openLessonNoteGivesTheSourcedDistance() throws {
        let step = try Self.bundled("tango.lesson.embrace.open")
        let apart = step.start.follower.left.pos.y - step.start.leader.left.pos.y
        let distance = String(format: "%.2f m", apart)
        let note = try #require(step.teachingNotes.first { $0.contains(distance) }, "no note gives the \(distance) distance")
        let close = try Self.bundled("tango.lesson.embrace.close")
        let extra = Int(((apart - (close.start.follower.left.pos.y - close.start.leader.left.pos.y)) * 100).rounded())
        #expect(note.contains("\(extra) cm"), "the note must say how much further apart than close embrace (\(extra) cm)")
        #expect(!step.teachingNotes.contains { $0.contains("lean") }, "no source gives a lean in open embrace (T14)")
        let band = try #require(step.teachingNotes.first { $0.contains("4 to 6 inches") }, "no note gives the sourced band")
        #expect(band.contains("tangotopics") && band.contains("Tango-L"), "the band note must cite both views")
        #expect(band.contains("teacher") && band.contains("confirm"), "the note must ask a teacher to confirm the space")
    }

    /// Every lesson movement tells each role something different, and the notes say where teachers differ.
    @Test func embraceLessonsCuesPerRole() throws {
        for id in Self.embraceLessons + ["tango.lesson.walk", "milonga.lesson.walk", "vals.lesson.walk"] {
            let step = try Self.bundled(id)
            for (i, m) in step.movements.enumerated() {
                let leader = m.cue.leader.trimmingCharacters(in: .whitespaces)
                let follower = m.cue.follower.trimmingCharacters(in: .whitespaces)
                #expect(!leader.isEmpty && !follower.isEmpty, "\(id) movement \(i) has an empty cue")
                #expect(leader != follower, "\(id) movement \(i) says the same to both roles")
            }
            #expect(step.teachingNotes.count >= 2, "\(id) needs notes")
            #expect(step.teachingNotes.contains { $0.contains("Where teachers differ") }, "\(id) hides a choice")
        }
    }
    /// The walk broken into its phases, two beats each: collect, extend with the weight still back, the weight
    /// arriving with the feet still, then collect again. Leader forward, follower back, parallel system.
    @Test func walkLessonPhases() throws {
        let step = try Self.bundled("tango.lesson.walk")
        #expect(step.isLesson)
        #expect(step.embrace == .close)
        #expect(step.movements.allSatisfy { $0.beats == 2 })
        #expect(Self.weights(step, .leader) == [.left, .left, .right, .right, .right, .left, .left])
        #expect(Self.weights(step, .follower) == [.right, .right, .left, .left, .left, .right, .right])
        #expect(step.durationCounts == 7)
        try #require(step.movements.count == 7, "one movement per phase")
        let m = step.movements
        func before(_ i: Int, _ role: Role) -> DancerPose { i == 0 ? step.start.pose(for: role) : m[i - 1].end.pose(for: role) }
        func moved(_ a: DancerPose, _ b: DancerPose, _ f: Foot) -> Double {
            StepValidator.distance(a.placement(f).pos, b.placement(f).pos)
        }
        for role in Role.allCases {
            // Extend: the free foot travels one step toward +y (his forward, her back, as she faces -y); the
            // weight stays put.
            for i in [1, 4] {
                let a = before(i, role), b = m[i].end.pose(for: role)
                #expect(b.weight == a.weight, "\(role) extension \(i) moved the weight")
                let free = a.weight.other
                #expect(abs(moved(a, b, free) - 0.35) < 0.01, "\(role) extension \(i)")
                #expect(b.placement(free).pos.y - a.placement(free).pos.y > 0.3, "\(role) extension \(i) goes the wrong way")
                #expect(moved(a, b, a.weight) < 0.001)
            }
            // Weight arrives: the feet stay where they are and only the weight changes.
            for i in [2, 5] {
                let a = before(i, role), b = m[i].end.pose(for: role)
                #expect(b.weight != a.weight, "\(role) arrival \(i) kept the weight")
                #expect(moved(a, b, .left) < 0.001 && moved(a, b, .right) < 0.001, "\(role) arrival \(i) moved a foot")
            }
            // Collected at the start and after each step.
            for i in [0, 3, 6] {
                #expect(StepValidator.isCollected(m[i].end.pose(for: role)), "\(role) not collected after \(i)")
            }
        }
        // The couple travels two steps toward the follower's back.
        #expect(abs(m[6].leader.left.pos.y - step.start.leader.left.pos.y - 0.70) < 0.001)
        #expect(abs(m[6].follower.left.pos.y - step.start.follower.left.pos.y - 0.70) < 0.001)
    }

    /// The milonga lesson: a collect, then a step on every beat (one 2/4 bar is two beats), then a close that
    /// takes weight. Quicker and shorter than the tango walk.
    @Test func milongaWalkLessonStepsOnEveryBeat() throws {
        let step = try Self.bundled("milonga.lesson.walk")
        let tango = try Self.bundled("tango.lesson.walk")
        #expect(step.isLesson && step.style == .milonga && step.embrace == .close)
        #expect(step.movements.map(\.beats) == [2, 1, 1, 1, 1, 1, 1])
        #expect(step.durationCounts == 4)
        #expect(Self.weights(step, .leader) == [.left, .right, .left, .right, .left, .right, .left])
        #expect(Self.weights(step, .follower) == [.right, .left, .right, .left, .right, .left, .right])
        let m = step.movements
        for role in Role.allCases {
            // Every walking step moves the free foot one stride past the standing one; the stride is shorter
            // than the tango lesson's 0.35 m.
            for i in 1...5 {
                let a = m[i - 1].end.pose(for: role), b = m[i].end.pose(for: role)
                let free = a.weight.other
                #expect(abs(b.placement(free).pos.y - b.placement(a.weight).pos.y - 0.30) < 0.001,
                        "\(role) step \(i) is not one 0.30 m stride")
                #expect(b.weight == free, "\(role) step \(i) did not take weight")
            }
            #expect(StepValidator.isCollected(m[6].end.pose(for: role)))
        }
        let stride = m[1].leader.right.pos.y - step.start.leader.right.pos.y
        let tangoStride = tango.movements[1].leader.right.pos.y - tango.start.leader.right.pos.y
        #expect(abs(stride - 0.30) < 0.001 && stride < tangoStride)
        #expect(step.teachingNotes.contains { $0.contains("every beat") && $0.contains("2/4") })
    }

    /// The vals lesson: one step per 3/4 bar (beat 1, held through 2 and 3), then three steps in one bar, then
    /// a collect. Bars are three beats, so the movements fall on the bar lines.
    @Test func valsWalkLessonIsBarThenBeat() throws {
        let step = try Self.bundled("vals.lesson.walk")
        #expect(step.isLesson && step.style == .vals && step.embrace == .close)
        #expect(step.movements.map(\.beats) == [3, 3, 3, 3, 1, 1, 1, 3])
        #expect(step.durationCounts == 6)
        #expect(Self.weights(step, .leader) == [.left, .right, .left, .right, .left, .right, .left, .left])
        #expect(Self.weights(step, .follower) == [.right, .left, .right, .left, .right, .left, .right, .right])
        let m = step.movements
        for i in [1, 2, 3, 4, 5, 6] {
            #expect(m[i].end.leader.weight != m[i - 1].end.leader.weight, "step \(i) did not take weight")
        }
        // One-per-bar steps start on a bar line.
        for i in 0...4 { #expect(m[i].startBeat.truncatingRemainder(dividingBy: 3) == 0, "movement \(i)") }
        for role in Role.allCases {
            #expect(StepValidator.isCollected(m[7].end.pose(for: role)))
        }
        // The collect takes no weight and moves only the free foot.
        let a = m[6].end.leader, b = m[7].end.leader
        #expect(b.weight == a.weight)
        #expect(StepValidator.distance(a.placement(a.weight).pos, b.placement(b.weight).pos) < 0.001)
        #expect(step.teachingNotes.contains { $0.contains("3/4") })
    }

    /// DG-43: the walk lesson states the extension figure the data uses and the alternatives, so a teacher
    /// has the exact number to correct.
    @Test func walkLessonNotesStateTheExtensionFigure() throws {
        let step = try Self.bundled("tango.lesson.walk")
        let ext = abs(step.movements[1].leader.right.pos.y - step.movements[0].leader.right.pos.y)
        let figure = String(format: "%.2f m", ext)
        let note = try #require(step.teachingNotes.first { $0.contains(figure) }, "no note gives \(figure)")
        #expect(note.contains("Where teachers differ"))
        #expect(note.contains("chest"))
    }

    // MARK: Via points and collect (DG-96)

    /// A bundled step's JSON with `edit` applied to its first movement, decoded the way the library does.
    static func decodeFirstMovement(_ id: String, _ edit: (inout [String: Any]) -> Void) throws -> Movement {
        let url = try #require(try StepLibrary.bundledFileURLs().first { $0.deletingPathExtension().lastPathComponent == id })
        var json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var movements = try #require(json["movements"] as? [[String: Any]])
        edit(&movements[0])
        json["movements"] = movements
        return try #require(try StepLibrary.decode(JSONSerialization.data(withJSONObject: json)).movements.first)
    }

    /// Steps written before via points still decode, with neither field, so they move as they always did.
    @Test func movementWithoutViaOrCollectDecodesAsBefore() throws {
        let m = try Self.decodeFirstMovement("vals.box") { _ in }
        #expect(m.via == nil)
        #expect(m.collect == nil)
        #expect(try Self.bundled("vals.box").movements[0] == m)
    }

    /// `via` takes a list of `[x, y]` points per role and `collect` a flag per role; either role may be
    /// left out.
    @Test func movementDecodesViaPointsAndCollectPerRole() throws {
        let m = try Self.decodeFirstMovement("vals.box") {
            $0["via"] = ["leader": [[0.1, 0.2], [0.15, 0.3]]]
            $0["collect"] = ["follower": false]
        }
        #expect(m.via == PerRole(leader: [SIMD2(0.1, 0.2), SIMD2(0.15, 0.3)]))
        #expect(m.via?.value(for: .follower) == nil)
        #expect(m.collect?.value(for: .follower) == false)
        #expect(m.collect?.value(for: .leader) == nil)
    }
}
