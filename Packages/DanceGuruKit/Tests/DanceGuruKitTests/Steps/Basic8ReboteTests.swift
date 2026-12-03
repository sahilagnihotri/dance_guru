import Foundation
import Testing
@testable import DanceGuruKit

/// The basic 8 and the rebote: each test pins the figure as researched (agent-notes/basic8-rebote.md).
@Suite("Basic 8 and rebote")
struct Basic8ReboteTests {
    /// Rebote: a short step forward, a quick rebound of the weight with no foot moving, then a close that
    /// returns to the start shape. The standing foot never moves, so the couple ends where it began.
    @Test func reboteIsForwardReboundClose() throws {
        let step = try StepTechniqueTests.bundled("tango.rebote")
        #expect(step.movements.map(\.beats) == [2, 1, 1])
        #expect(StepTechniqueTests.weights(step, .leader) == [.right, .left, .left])
        #expect(StepTechniqueTests.weights(step, .follower) == [.left, .right, .right])
        let m = step.movements, start = step.start
        // Leader forward onto the right, a short step; follower back onto the left by the same amount.
        let reach = m[0].leader.right.pos.y - start.leader.right.pos.y
        #expect(reach > 0.1 && reach < 0.3)
        #expect(abs((m[0].follower.left.pos.y - start.follower.left.pos.y) - reach) < 0.001)
        // The rebound moves no foot (only the weight bounces): the invariant is that a rebote stays in place.
        for role in Role.allCases {
            #expect(m[1].end.pose(for: role).left.pos == m[0].end.pose(for: role).left.pos)
            #expect(m[1].end.pose(for: role).right.pos == m[0].end.pose(for: role).right.pos)
        }
        // The standing foot (leader left, follower right) never moves through the whole step.
        #expect(m.allSatisfy { $0.leader.left.pos == start.leader.left.pos })
        #expect(m.allSatisfy { $0.follower.right.pos == start.follower.right.pos })
        // The close brings the feet together without changing weight, back on the start shape.
        #expect(StepValidator.isCollected(m[2].leader) && StepValidator.isCollected(m[2].follower))
        #expect(step.end == start)
    }

    /// Basic 8: one weight change per count, the cruzada on count 5, and on count 6 the leader's forward left
    /// lands short of the follower's crossed foot, so his knee never passes hers (LegClearanceTests).
    @Test func basic8CrossesOnFiveAndTheLeaderStopsShortOfTheCross() throws {
        let step = try StepTechniqueTests.bundled("tango.basic8")
        #expect(step.movements.count == 8)
        #expect(StepTechniqueTests.weights(step, .leader) == [.right, .left, .right, .left, .right, .left, .right, .left])
        #expect(StepTechniqueTests.weights(step, .follower) == [.left, .right, .left, .right, .left, .right, .left, .right])
        let m = step.movements
        // Count 5: the follower's left crosses in front of her right (she faces -y, her right side is -x).
        let cross = m[4].follower
        #expect(cross.weight == .left)
        #expect(cross.left.pos.x < cross.right.pos.x && cross.left.pos.y < cross.right.pos.y)
        // Count 6: she steps back on the right with the left still crossed; he walks forward on the left.
        #expect(m[5].follower.left.pos == cross.left.pos)
        #expect(m[5].follower.right.pos.y > cross.right.pos.y + 0.2)
        #expect(m[5].leader.left.pos.y > m[4].leader.left.pos.y + 0.2)
        #expect(m[5].leader.left.pos.y <= cross.left.pos.y)
    }
}
