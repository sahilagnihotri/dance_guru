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

    /// Ocho milonguero, lazy back ochos in close embrace: during the ochos the couple is in cross system (his
    /// weight on the same foot as hers), her feet cross behind each other (her right lands on her left side of
    /// her left foot and the other way round), her centre stays on one line, and nobody pivots: her feet and
    /// chest face him and his chest faces her, all the way. Four ochos, the whole figure one phrase.
    @Test func ochoMilongueroCrossesHerFeetWithoutPivoting() throws {
        let step = try Self.bundled("tango.ocho.milonguero")
        let ochos = step.movements.filter { $0.cue.follower.hasPrefix("Lazy ocho") }
        #expect(ochos.count == 4)
        var centres: [Double] = []
        for (i, m) in ochos.enumerated() {
            #expect(m.leader.weight == m.follower.weight, "ocho \(i + 1): not in cross system")
            let l = m.follower.left.pos.x, r = m.follower.right.pos.x
            // She faces down the floor, so uncrossed her right foot is on the leader's left (smaller x).
            #expect(r - l >= 0.1, "ocho \(i + 1): her feet are not crossed, left \(l) right \(r)")
            centres.append((l + r) / 2)
        }
        #expect((centres.max() ?? 0) - (centres.min() ?? 1) < 1e-9, "her centre wanders: \(centres)")
        for (i, m) in step.movements.enumerated() {
            #expect(m.leader.torso == 0 && m.follower.torso == 180, "movement \(i): a chest turned")
            #expect(m.follower.left.angle == 180 && m.follower.right.angle == 180, "movement \(i): her feet pivoted")
        }
        #expect(step.durationCounts == 8)
    }
}
