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

    @Test func valsBoxIsForwardSideCloseBackSideClose() throws {
        let step = try Self.bundled("vals.box")
        #expect(step.movements.count == 6)
        #expect(step.movements.allSatisfy { $0.beats == 1 })
        #expect(step.durationCounts == 2)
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
}
