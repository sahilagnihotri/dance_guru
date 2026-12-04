import Testing
@testable import DanceGuruKit

/// Builders for a small valid tango step: two walking steps of one beat each, one count in all.
enum Fixture {
    static func foot(_ x: Double, _ y: Double, _ angle: Double) -> FootPlacement {
        FootPlacement(pos: SIMD2(x, y), angle: angle)
    }

    static func leader(_ l: (Double, Double), _ r: (Double, Double), _ w: Foot) -> DancerPose {
        DancerPose(left: foot(l.0, l.1, 0), right: foot(r.0, r.1, 0), weight: w, torso: 0, pivot: 0)
    }

    static func follower(_ l: (Double, Double), _ r: (Double, Double), _ w: Foot) -> DancerPose {
        DancerPose(left: foot(l.0, l.1, 180), right: foot(r.0, r.1, 180), weight: w, torso: 180, pivot: 0)
    }

    static let cue = Cue(leader: "walk", follower: "walk")

    static func step(id: String = "test.walk") -> Step {
        Step(
            schemaVersion: 1, id: id, dance: .tango, style: .tango, level: .beginner,
            name: "Test walk", embrace: .close, reviewed: false,
            start: CouplePose(leader: leader((-0.06, 0), (0.06, 0), .left),
                              follower: follower((0.06, 0.35), (-0.06, 0.35), .right)),
            movements: [
                Movement(startBeat: 0, beats: 1,
                         leader: leader((-0.06, 0), (0.06, 0.30), .right),
                         follower: follower((0.06, 0.65), (-0.06, 0.35), .left), cue: cue),
                Movement(startBeat: 1, beats: 1,
                         leader: leader((-0.06, 0.30), (0.06, 0.30), .left),
                         follower: follower((0.06, 0.65), (-0.06, 0.65), .right), cue: cue),
            ],
            teachingNotes: []
        )
    }

    static func dancer(_ l: (Double, Double, Double), _ r: (Double, Double, Double), _ w: Foot, torso: Double) -> DancerPose {
        DancerPose(left: foot(l.0, l.1, l.2), right: foot(r.0, r.1, r.2), weight: w, torso: torso, pivot: 0)
    }

    /// The fixture's start, then two steps that leave the couple a quarter turn to the left (counterclockwise)
    /// of where it began, every foot a real step from the one before and no weighted foot moving. The end is
    /// the start turned 90 degrees about the leader's centre and moved to (0.06, 0.24): the leader's feet
    /// (-0.06, 0) and (0.06, 0) become (0.06, 0.18) and (0.06, 0.30), the follower's (0.06, 0.35) and
    /// (-0.06, 0.35) become (-0.29, 0.30) and (-0.29, 0.18), and every angle grows by 90. Declares
    /// `endsTurnedBy` only when `declared` is given.
    static func quarterTurnLeft(id: String = "test.quarterTurnLeft", declared: Double? = 90) -> Step {
        var s = step(id: id)
        s.movements = [
            Movement(startBeat: 0, beats: 1,
                     leader: dancer((-0.06, 0, 45), (0.06, 0.30, 90), .right, torso: 45),
                     follower: dancer((-0.29, 0.30, 225), (-0.06, 0.35, 225), .left, torso: 225), cue: cue),
            Movement(startBeat: 1, beats: 1,
                     leader: dancer((0.06, 0.18, 90), (0.06, 0.30, 90), .left, torso: 90),
                     follower: dancer((-0.29, 0.30, 270), (-0.29, 0.18, 270), .right, torso: 270), cue: cue),
        ]
        s.endsTurnedBy = declared
        return s
    }
}

@Suite("Step validator")
struct StepValidatorTests {
    @Test func validFixtureHasNoIssues() {
        #expect(StepValidator.issues(in: Fixture.step()) == [])
    }

    @Test func gapBetweenMovements() {
        var s = Fixture.step()
        s.movements[1].startBeat = 1.5
        #expect(StepValidator.issues(in: s).contains(.movementsNotContiguous(index: 1)))
    }

    @Test func firstMovementMustStartAtZero() {
        var s = Fixture.step()
        s.movements[0].startBeat = 0.5
        s.movements[1].startBeat = 1.5
        #expect(StepValidator.issues(in: s).contains(.movementsNotContiguous(index: 0)))
    }

    @Test func beatsMustBeHalfBeatMultiples() {
        var s = Fixture.step()
        s.movements[0].beats = 0.75
        s.movements[1].startBeat = 0.75
        s.movements[1].beats = 1.25
        let issues = StepValidator.issues(in: s)
        #expect(issues.contains(.durationNotHalfBeat(index: 0)))
        #expect(issues.contains(.durationNotHalfBeat(index: 1)))
    }

    @Test func zeroLengthMovementIsRejected() {
        var s = Fixture.step()
        s.movements[1].beats = 0
        #expect(StepValidator.issues(in: s).contains(.durationNotHalfBeat(index: 1)))
    }

    @Test func totalMustBeWholeCounts() {
        var s = Fixture.step()
        s.movements[1].beats = 2 // 3 beats is one and a half tango counts
        #expect(StepValidator.issues(in: s).contains(.durationNotWholeCounts))
    }

    @Test func emptyStepIsNotWholeCounts() {
        var s = Fixture.step()
        s.movements = []
        #expect(StepValidator.issues(in: s).contains(.durationNotWholeCounts))
    }

    @Test func weightedFootMustNotMove() {
        var s = Fixture.step()
        // Leader stands on the left at the start of movement 0; slide it.
        s.movements[0].leader.left.pos = SIMD2(-0.06, 0.10)
        #expect(StepValidator.issues(in: s).contains(.weightedFootMoved(role: .leader, index: 0)))
    }

    @Test func pivotOnWeightedFootIsAllowed() {
        var s = Fixture.step()
        s.movements[0].leader.left.angle = 45
        #expect(StepValidator.issues(in: s) == [])
    }

    @Test func followerWeightedFootIsCheckedToo() {
        var s = Fixture.step()
        // Follower stands on the left at the start of movement 1.
        s.movements[1].follower.left.pos = SIMD2(0.06, 0.70)
        #expect(StepValidator.issues(in: s).contains(.weightedFootMoved(role: .follower, index: 1)))
    }

    @Test func stepLongerThanLimit() {
        var s = Fixture.step()
        s.movements[0].leader.right.pos = SIMD2(0.06, 1.0)
        let tooLong = StepValidator.issues(in: s).contains { issue in
            if case let .stepTooLong(role, foot, index, metres) = issue {
                return role == .leader && foot == .right && index == 0 && abs(metres - 1.0) < 1e-9
            }
            return false
        }
        #expect(tooLong)
    }

    @Test func stepAtLimitIsAllowed() {
        var s = Fixture.step()
        s.movements[0].leader.right.pos = SIMD2(0.06, 0.9)
        s.movements[1].leader.left.pos = SIMD2(-0.06, 0.9)
        s.movements[1].leader.right.pos = SIMD2(0.06, 0.9)
        let long = StepValidator.issues(in: s).contains { if case .stepTooLong = $0 { true } else { false } }
        #expect(!long)
    }

    @Test func mustStartCollected() {
        var s = Fixture.step()
        s.start.follower.right.pos = SIMD2(-0.30, 0.35)
        #expect(StepValidator.issues(in: s).contains(.notCollected(role: .follower, atEnd: false)))
    }

    @Test func mustEndCollected() {
        var s = Fixture.step()
        s.movements[1].leader.left.pos = SIMD2(-0.30, 0.30)
        #expect(StepValidator.issues(in: s).contains(.notCollected(role: .leader, atEnd: true)))
    }

    @Test func duplicateIdsAcrossSteps() {
        let issues = StepValidator.issues(in: [Fixture.step(id: "a"), Fixture.step(id: "b"), Fixture.step(id: "a")])
        #expect(issues == [.duplicateId("a")])
    }

    @Test func millimetreNoiseIsNotMovement() {
        var s = Fixture.step()
        s.movements[0].leader.left.pos = SIMD2(-0.06 + 1e-12, 0)
        #expect(StepValidator.issues(in: s) == [])
    }

    @Test func mustEndInStartShape() {
        // Sequences chain steps by the leader's centre only, so a step that ends in another shape makes a dancer jump.
        var s = Fixture.step()
        s.movements[1].follower.right.pos = SIMD2(-0.16, 0.65)
        s.movements[1].follower.left.pos = SIMD2(-0.04, 0.65)
        #expect(StepValidator.issues(in: s).contains(.endShapeDiffers(role: .follower)))
        #expect(!StepValidator.issues(in: s).contains(.endShapeDiffers(role: .leader)))
    }

    @Test func endTurnedDiffersFromStart() {
        var s = Fixture.step()
        s.movements[1].leader.torso = 90
        #expect(StepValidator.issues(in: s).contains(.endShapeDiffers(role: .leader)))
    }

    @Test func fullTurnEndsInStartShape() {
        var s = Fixture.step()
        for role in Role.allCases {
            var p = s.movements[1].end.pose(for: role)
            p.torso += 360
            p.left.angle += 360
            p.right.angle += 360
            if role == .leader { s.movements[1].leader = p } else { s.movements[1].follower = p }
        }
        #expect(StepValidator.issues(in: s) == [])
    }

    @Test func declaredTurnEndsInStartShapeTurned() {
        // A quarter turn to the left that says so is a valid figure, with nothing else wrong with it.
        #expect(StepValidator.issues(in: Fixture.quarterTurnLeft()) == [])
        // The same end shape reached by the other way round is not the turn that was danced.
        #expect(StepValidator.issues(in: Fixture.quarterTurnLeft(declared: -270)).contains(
            .turnDiffersFromDanced(declared: -270, danced: 90)))
    }

    @Test func undeclaredTurnStillFails() {
        let issues = StepValidator.issues(in: Fixture.quarterTurnLeft(declared: nil))
        #expect(issues == [.endShapeDiffers(role: .leader), .endShapeDiffers(role: .follower),
                           .turnDiffersFromDanced(declared: 0, danced: 90)])
    }

    @Test func wronglyDeclaredTurnFails() {
        // Declared to the right, danced to the left.
        let issues = StepValidator.issues(in: Fixture.quarterTurnLeft(declared: -90))
        #expect(issues == [.endShapeDiffers(role: .leader), .endShapeDiffers(role: .follower),
                           .turnDiffersFromDanced(declared: -90, danced: 90)])
        // A figure that does not turn but declares a turn fails too.
        var straight = Fixture.step()
        straight.endsTurnedBy = 45
        #expect(StepValidator.issues(in: straight) == [.endShapeDiffers(role: .leader), .endShapeDiffers(role: .follower),
                                                       .turnDiffersFromDanced(declared: 45, danced: 0)])
    }

    /// A left three quarter turn (+270) in three 90 degree movements, built from the quarter turn fixture's
    /// shape rotated about the leader's centre. Declares `declared`.
    static func threeQuarterLeft(declared: Double?) -> Step {
        var s = Fixture.step()
        let end = CouplePose(leader: s.start.leader, follower: s.start.follower).rotated(by: 270)
        func torsoOnly(_ p: DancerPose, _ t: Double) -> DancerPose { var q = p; q.torso = t; return q }
        s.movements = [
            Movement(startBeat: 0, beats: 1, leader: torsoOnly(s.start.leader, 90),
                     follower: torsoOnly(s.start.follower, 270), cue: Fixture.cue),
            Movement(startBeat: 1, beats: 1, leader: torsoOnly(s.start.leader, 180),
                     follower: torsoOnly(s.start.follower, 360), cue: Fixture.cue),
            Movement(startBeat: 2, beats: 1, leader: torsoOnly(end.leader, 270),
                     follower: torsoOnly(end.follower, 450), cue: Fixture.cue),
        ]
        s.endsTurnedBy = declared
        return s
    }

    @Test func threeQuarterTurnDirectionIsChecked() {
        let danced = StepValidator.dancedTurn(Self.threeQuarterLeft(declared: 270))
        #expect(danced == 270)
        func turnIssues(_ d: Double) -> [StepIssue] {
            StepValidator.issues(in: Self.threeQuarterLeft(declared: d)).filter {
                if case .turnDiffersFromDanced = $0 { return true }
                return false
            }
        }
        #expect(turnIssues(270) == [])
        #expect(turnIssues(-90) == [.turnDiffersFromDanced(declared: -90, danced: 270)])
        #expect(turnIssues(630) == [.turnDiffersFromDanced(declared: 630, danced: 270)])
    }

    /// One movement that turns the couple `turn` degrees about the leader's centre (the start shape
    /// rotated), the leader's standing foot pivoting `pivot` degrees. Declares `declared`.
    static func oneMovementTurn(_ turn: Double, pivot: Double, declared: Double?) -> Step {
        var s = Fixture.step()
        let end = s.start.rotated(by: turn)
        var leader = end.leader, follower = end.follower
        leader.pivot = pivot
        follower.pivot = pivot
        s.movements = [Movement(startBeat: 0, beats: 2, leader: leader, follower: follower, cue: Fixture.cue)]
        s.endsTurnedBy = declared
        return s
    }

    static func turnIssues(_ s: Step) -> [StepIssue] {
        StepValidator.issues(in: s).filter {
            if case .turnDiffersFromDanced = $0 { return true }
            return false
        }
    }

    @Test func singleMovementTurnBeyondHalfLeftIsRead() {
        // The torso ends at 270, which wrapped alone looks like minus 90; the pivot shows the way round.
        #expect(StepValidator.dancedTurn(Self.oneMovementTurn(270, pivot: 270, declared: 270)) == 270)
        #expect(Self.turnIssues(Self.oneMovementTurn(270, pivot: 270, declared: 270)) == [])
        #expect(Self.turnIssues(Self.oneMovementTurn(270, pivot: 270, declared: -90))
                == [.turnDiffersFromDanced(declared: -90, danced: 270)])
    }

    @Test func singleMovementTurnBeyondHalfRightIsRead() {
        #expect(StepValidator.dancedTurn(Self.oneMovementTurn(-270, pivot: -270, declared: -270)) == -270)
        #expect(Self.turnIssues(Self.oneMovementTurn(-270, pivot: -270, declared: -270)) == [])
        #expect(Self.turnIssues(Self.oneMovementTurn(-270, pivot: -270, declared: 90))
                == [.turnDiffersFromDanced(declared: 90, danced: -270)])
    }

    @Test func halfTurnDirectionComesFromPivotOrDeclared() {
        // The pivot's sign decides, so the opposite declared direction fails.
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 180, declared: 180)) == [])
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 180, declared: -180))
                == [.turnDiffersFromDanced(declared: -180, danced: 180)])
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: -180, declared: -180)) == [])
        // With no pivot the turn alone matches either half turn, but a turn that is not a half fails.
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 0, declared: 180)) == [])
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 0, declared: -180)) == [])
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 0, declared: 0))
                == [.turnDiffersFromDanced(declared: 0, danced: 180)])
        #expect(Self.turnIssues(Self.oneMovementTurn(180, pivot: 0, declared: 90)).count == 1)
    }

    /// A half turn with no pivot says nothing about its direction, so a wrong declared direction would
    /// pass the turn check; the movement itself is reported instead, in either declared direction (DG-137).
    /// With the pivot set it is not. The fixture turns the whole couple about the leader's centre, so its
    /// standing feet move too (`weightedFootMoved`); only the pivot issue is read here.
    @Test func halfTurnWithoutPivotIsReported() {
        func pivotIssues(_ s: Step) -> [StepIssue] {
            StepValidator.issues(in: s).filter {
                if case .halfTurnWithoutPivot = $0 { return true }
                return false
            }
        }
        for declared in [180.0, -180] {
            #expect(pivotIssues(Self.oneMovementTurn(180, pivot: 0, declared: declared)) == [.halfTurnWithoutPivot(index: 0)])
        }
        #expect(pivotIssues(Self.oneMovementTurn(180, pivot: 180, declared: 180)) == [])
        #expect(pivotIssues(Self.oneMovementTurn(-180, pivot: -180, declared: -180)) == [])
        #expect(pivotIssues(Self.oneMovementTurn(90, pivot: 0, declared: 90)) == [])
    }

    /// Past half a turn with no pivot the content holds only where the torso ends, so the movement reads
    /// the short way round, and a declared turn the long way round is reported against it (DG-137).
    @Test func turnPastHalfWithoutPivotReadsTheShortWay() {
        #expect(StepValidator.dancedTurn(Self.oneMovementTurn(270, pivot: 0, declared: 270)) == -90)
        #expect(Self.turnIssues(Self.oneMovementTurn(270, pivot: 0, declared: 270))
                == [.turnDiffersFromDanced(declared: 270, danced: -90)])
    }

    @Test func wholeTurnsDeclaredAsNoTurnAreAccepted() {
        // Two 180 steps would be ambiguous, so use four 90 degree movements of the same torso (a full circle).
        var s = Fixture.step()
        func torso(_ p: DancerPose, _ t: Double) -> DancerPose { var q = p; q.torso = t; return q }
        s.movements = (0..<4).map { i in
            Movement(startBeat: Double(i), beats: 1, leader: torso(s.start.leader, Double(i + 1) * 90),
                     follower: torso(s.start.follower, 180 + Double(i + 1) * 90), cue: Fixture.cue)
        }
        #expect(StepValidator.dancedTurn(s) == 360)
        func turnIssues(_ d: Double?) -> [StepIssue] {
            s.endsTurnedBy = d
            return StepValidator.issues(in: s).filter {
                if case .turnDiffersFromDanced = $0 { return true }
                return false
            }
        }
        #expect(turnIssues(nil) == [])
        #expect(turnIssues(360) == [])
        #expect(turnIssues(-360) == [.turnDiffersFromDanced(declared: -360, danced: 360)])
    }

    @Test func turnMustBeMultipleOf45() {
        var s = Fixture.step()
        s.endsTurnedBy = 100
        #expect(StepValidator.issues(in: s).contains(.turnNotMultipleOf45(declared: 100)))
        s.endsTurnedBy = 135
        #expect(!StepValidator.issues(in: s).contains(.turnNotMultipleOf45(declared: 135)))
        s.endsTurnedBy = -45
        #expect(!StepValidator.issues(in: s).contains(.turnNotMultipleOf45(declared: -45)))
    }

    @Test func declaredTurnKeepsRelativeGeometry() {
        // Turning the leader alone by the declared amount is not enough: the follower must go round too.
        var s = Fixture.quarterTurnLeft()
        s.movements[1].follower = Fixture.dancer((0.06, 0.65, 180), (-0.06, 0.65, 180), .right, torso: 180)
        s.movements[0].follower = Fixture.dancer((0.06, 0.65, 180), (-0.06, 0.35, 180), .left, torso: 180)
        let issues = StepValidator.issues(in: s)
        #expect(issues.contains(.endShapeDiffers(role: .follower)))
        #expect(!issues.contains(.endShapeDiffers(role: .leader)))
    }

    @Test func endWeightMustMatchStart() {
        var s = Fixture.step()
        s.movements[1].leader.weight = .right
        #expect(StepValidator.issues(in: s).contains(.endShapeDiffers(role: .leader)))
    }
}
