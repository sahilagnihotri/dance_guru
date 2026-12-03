import Foundation
import Testing
@testable import DanceGuruKit

/// The DG-65 tango figures authored in `scripts/content/author_steps.py`: each one is checked for the shape
/// its teachers describe (documentation/research/2026-12-03-new-steps-research.json, ochos-traspie-etc).
@Suite("Tango figures")
struct TangoFigureTests {
    static func bundled(_ id: String) throws -> Step { try GiroAxisTests.bundled(id) }

    /// Media luna, half a giro there and back (Dance Central). She walks back left, side right, forward left
    /// round to his left side, quick, quick, slow, which turns the couple half way round to his left; then
    /// back right, side left, forward right brings her home, and her left closes without weight. He stays on
    /// his left foot, which never moves, and she stays in front of his chest at the hold distance, within
    /// 0.005 m, all the way.
    @Test func mediaLunaGoesHalfWayRoundToHisLeftAndBack() throws {
        let step = try Self.bundled("tango.media.luna")
        let axis = step.start.leader.left.pos
        #expect(step.movements.allSatisfy { $0.leader.weight == .left && $0.leader.left.pos == axis },
                "he must stay on his left foot, which never moves")
        let steps = GiroAxisTests.travelling(step)
        let words = steps.map { String($0.cue.follower.split(separator: " ").dropFirst().first ?? "") }
        #expect(words == ["back", "side", "forward", "back", "side", "forward"], "her steps are \(words)")
        #expect(steps.map(\.follower.weight) == [.left, .right, .left, .right, .left, .right])
        #expect(steps.map(\.beats) == [1, 1, 2, 1, 1, 1], "quick, quick, slow, then quick steps home")
        let chests = step.movements.map { $0.leader.torso - step.start.leader.torso }
        #expect(chests == [60, 120, 180, 120, 60, 0, 0], "his chest turns \(chests)")
        for (i, m) in step.movements.enumerated() {
            let foot = m.follower.weight
            let hold = step.start.follower.placement(foot).pos - axis, now = m.follower.placement(foot).pos - axis
            let out = (now * now).sum().squareRoot() - (hold * hold).sum().squareRoot()
            let off = GiroAxisTests.wrapped(GiroAxisTests.bearing(now) - GiroAxisTests.bearing(hold) - chests[i])
            #expect(abs(out) < 0.005, "movement \(i): her \(foot) foot is \(out) m off the hold distance")
            #expect(abs(off) < 1, "movement \(i): her \(foot) foot is \(off) degrees off his chest")
        }
        let close = try #require(step.movements.last)
        #expect(close.follower.weight == .right && close.cue.follower.contains("without weight"))
        #expect(step.durationCounts == 4)
    }
}
