import Testing
import DanceGuruKit
@testable import DanceGuru

struct LearnLayoutTests {
    static func step(_ id: String) throws -> Step {
        try #require(StepCatalog.library.first { $0.id == id })
    }

    // Count bar snapshots. Columns are half beats; B strong, b weak; S a slow step, Q quicker.

    @Test func countBarTango() throws {
        // 4/4, a count is 2 beats, strong beats 1 and 3: walking steps take a whole count each.
        #expect(CountBarLayout(step: try Self.step("tango.walk")).text == """
            1   2   3   4
            B b B b B b B b
            S---S---S---S---
            """)
    }

    @Test func countBarMilonga() throws {
        // 2/4, a count is one bar of 2 beats, strong beat 1: traspie is quick, quick, slow.
        #expect(CountBarLayout(step: try Self.step("milonga.traspie")).text == """
            1
            B b
            QQS-
            """)
    }

    @Test func countBarMilongaWalkIsSlowOnEveryBeat() throws {
        #expect(CountBarLayout(step: try Self.step("milonga.walk")).text == """
            1   2
            B b B b
            S-S-S-S-
            """)
    }

    @Test func countBarVals() throws {
        // 3/4, a count is one bar of 3 beats, strong beat 1.
        #expect(CountBarLayout(step: try Self.step("vals.walk")).text == """
            1     2     3     4
            B b b B b b B b b B b b
            S-----S-----S-----S-----
            """)
    }

    @Test func basic8CountsOneToEightWithAMarkPerMovement() throws {
        let step = try Self.step("tango.basic8")
        let layout = CountBarLayout(step: step)
        #expect(layout.counts.map(\.number) == Array(1...8))
        #expect(layout.marks.count == step.movements.count)
    }

    // Footprints.

    @Test func basic8FirstPrintsMatchTheCues() throws {
        // Basic 8 count 1: the leader steps back with the right foot, the follower forward with the left.
        let step = try Self.step("tango.basic8")
        let leader = FootprintLayout.prints(step: step, role: .leader)
        #expect(leader.filter { $0.number == 0 }.count == 2)
        let lead1 = try #require(leader.first { $0.number == 1 })
        #expect(lead1.foot == .right && lead1.pos == step.movements[0].leader.right.pos)
        let follow1 = try #require(FootprintLayout.prints(step: step, role: .follower).first { $0.number == 1 })
        #expect(follow1.foot == .left && follow1.pos == step.movements[0].follower.left.pos)
    }

    @Test func everyFootThatMovesGetsOnePrint() throws {
        for step in StepCatalog.library {
            for role in Role.allCases {
                var before = step.start.pose(for: role)
                var moved = 0
                for m in step.movements {
                    let after = m.end.pose(for: role)
                    for foot in Foot.allCases {
                        let d = before.placement(foot).pos - after.placement(foot).pos
                        if (d * d).sum().squareRoot() > FootprintLayout.movedMetres { moved += 1 }
                    }
                    before = after
                }
                let prints = FootprintLayout.prints(step: step, role: role)
                #expect(prints.count == 2 + moved, "\(step.id) \(role)")
            }
        }
    }

    @Test func pauseLeavesOnlyTheStartingFeet() throws {
        #expect(FootprintLayout.prints(step: try Self.step("tango.pause"), role: .leader).allSatisfy { $0.number == 0 })
    }

    @Test func mirrorFlipsLeftToRight() throws {
        var turned = 0
        for step in StepCatalog.library {
            let plain = FootprintLayout.prints(step: step, role: .leader)
            let flipped = FootprintLayout.prints(step: step, role: .leader, mirrored: true)
            #expect(plain.count == flipped.count)
            for (a, b) in zip(plain, flipped) {
                #expect(b.pos.x == -a.pos.x && b.pos.y == a.pos.y && b.angle == -a.angle && b.foot == a.foot,
                        "\(step.id) print \(a.number)")
                if abs(a.angle) > 0.01 { turned += 1 }
            }
        }
        #expect(turned > 0, "the library needs a turned foot, or a missing angle flip goes unseen")
    }

    @Test func liveWeightIsOnTheFootTheStepEndsOn() throws {
        let step = try Self.step("tango.basic8")
        let solver = CouplePoseSolver()
        let sequence = PracticeSequence.single(step)
        for m in step.movements {
            for role in Role.allCases {
                let body = solver.pose(sequence: sequence, atBeat: m.endBeat, role: role)
                #expect(FootprintLayout.live(body).weighted == m.end.pose(for: role).weight,
                        "\(role) at beat \(m.endBeat)")
            }
        }
    }

    @Test func liveFeetSitOnTheFloorPlan() throws {
        let step = try Self.step("tango.basic8")
        let body = CouplePoseSolver().pose(sequence: .single(step), atBeat: step.movements[0].endBeat, role: .leader)
        let live = FootprintLayout.live(body)
        let mark = step.movements[0].leader.right.pos
        #expect(abs(live.right.x - mark.x) < 0.001 && abs(live.right.y - mark.y) < 0.001)
        #expect(FootprintLayout.live(body, mirrored: true).right.x == -live.right.x)
    }

    @Test func boundsHoldEveryPrint() throws {
        for step in StepCatalog.library {
            let prints = FootprintLayout.prints(step: step, role: .follower)
            let box = FootprintLayout.bounds(prints)
            #expect(prints.allSatisfy { $0.pos.x > box.min.x && $0.pos.x < box.max.x
                && $0.pos.y > box.min.y && $0.pos.y < box.max.y }, "\(step.id)")
        }
    }
}
