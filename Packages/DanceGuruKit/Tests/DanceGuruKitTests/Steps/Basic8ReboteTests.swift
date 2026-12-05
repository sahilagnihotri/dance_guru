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

    /// Basic 8: one weight change per count. Count 2: he steps at least as far to his left as she steps to
    /// her right. Count 3: his right walks forward outside her RIGHT leg, on the open side of the embrace
    /// (negative x, beyond both her feet), about one track from her right foot. Count 4: his left walks
    /// forward and does not go further out. Count 5: he only closes, his right beside his left with no forward
    /// travel, back in front of her, and she crosses left in front of right with a very small step. Count 6:
    /// his left walks forward in line, onto the track of her right foot, which reaches straight back by the
    /// same length. Counts 7 and 8: his right to the side, his left closes, back in the start shape.
    @Test func basic8WalksOutsideHerRightOnThreeClosesOnFiveAndWalksInLineOnSix() throws {
        let step = try StepTechniqueTests.bundled("tango.basic8")
        #expect(step.movements.count == 8)
        #expect(StepTechniqueTests.weights(step, .leader) == [.right, .left, .right, .left, .right, .left, .right, .left])
        #expect(StepTechniqueTests.weights(step, .follower) == [.left, .right, .left, .right, .left, .right, .left, .right])
        let m = step.movements
        // Count 2: both step to the open side; he goes at least as far as she does, by less than one track.
        let two = m[1]
        #expect(two.leader.left.pos.x < step.start.leader.left.pos.x - 0.2)
        #expect(two.leader.left.pos.x <= two.follower.right.pos.x)
        #expect(two.follower.right.pos.x - two.leader.left.pos.x < 0.12)
        // Count 3: his right walks forward and lands outside her right foot: beyond both her feet on the
        // negative x side (his left, her right), one track (0.12 m) from her right foot. It was 0.14 m while
        // one track brought the legs under the 0.06 m rule; it measures 0.074 m now (DG-62).
        let three = m[2]
        #expect(three.leader.right.pos.y - two.leader.right.pos.y > 0.3)
        #expect(three.leader.right.pos.x < min(three.follower.left.pos.x, three.follower.right.pos.x))
        let outside = three.follower.right.pos.x - three.leader.right.pos.x
        #expect(abs(outside - 0.12) < 0.005, "count 3 lands \(outside) m outside her right foot, not one track")
        // Count 4: his left walks forward and goes no further out than his right did.
        let four = m[3]
        #expect(four.leader.left.pos.y - three.leader.left.pos.y > 0.3)
        #expect(four.leader.left.pos.x >= three.leader.right.pos.x)
        // Count 5, leader: a pure close. The left stays, the right arrives beside it at the same depth and
        // takes the weight, and he is back in front of her: his feet stand either side of her right foot's track.
        let five = m[4]
        #expect(five.leader.left.pos == four.leader.left.pos)
        #expect(abs(five.leader.right.pos.y - five.leader.left.pos.y) < 0.001)
        #expect(five.leader.weight == .right && StepValidator.isCollected(five.leader))
        #expect(five.leader.left.pos.x < five.follower.right.pos.x && five.follower.right.pos.x < five.leader.right.pos.x)
        // Count 5, follower: the left crosses in front of the right (she faces -y, her right side is -x), a
        // very small step that ends with her feet together.
        let cross = five.follower
        #expect(cross.weight == .left && cross.right.pos == four.follower.right.pos)
        #expect(cross.left.pos.x < cross.right.pos.x && cross.left.pos.y < cross.right.pos.y)
        #expect(StepValidator.distance(cross.left.pos, cross.right.pos) < 0.15)
        // Count 6: her right reaches straight back with the left still crossed; his left walks forward by
        // the same length and lands in line, on the track of her right foot.
        let six = m[5]
        #expect(six.follower.left.pos == cross.left.pos)
        #expect(abs(six.follower.right.pos.x - cross.right.pos.x) < 0.001)
        let reach = six.follower.right.pos.y - cross.right.pos.y, stride = six.leader.left.pos.y - five.leader.left.pos.y
        #expect(stride >= 0.3 - 1e-9 && abs(reach - stride) < 0.001)
        #expect(abs(six.leader.left.pos.x - six.follower.right.pos.x) < 0.005)
        // Counts 7 and 8: his right steps to the side, his left closes, and the couple is in the start shape.
        let seven = m[6], eight = m[7]
        #expect(seven.leader.right.pos.x > six.leader.right.pos.x + 0.1)
        #expect(abs(seven.leader.right.pos.y - six.leader.left.pos.y) < 0.001)
        #expect(StepValidator.isCollected(eight.leader) && StepValidator.isCollected(eight.follower))
        #expect(StepValidator.issues(in: step).isEmpty)
    }
}
