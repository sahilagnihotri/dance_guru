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

    @Test func endWeightMustMatchStart() {
        var s = Fixture.step()
        s.movements[1].leader.weight = .right
        #expect(StepValidator.issues(in: s).contains(.endShapeDiffers(role: .leader)))
    }
}
