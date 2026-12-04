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

    /// Salida cruzada: the basic eight with counts 3 and 4 in cross system. After the side step the leader
    /// changes weight alone (she neither moves nor changes weight), they walk counts 3 and 4 on the same feet,
    /// his left outside her right, and on count 5 he closes without weight as she crosses. From there on his
    /// feet and weight match the basic eight, and hers do from count 6. Every other movement is in parallel
    /// system. Eight counts, the change on the and of count 2.
    @Test func salidaCruzadaWalksCountsThreeAndFourInCrossSystem() throws {
        let step = try Self.bundled("tango.salida.cruzada"), basic = try Self.bundled("tango.basic8")
        let m = step.movements
        #expect(m.count == 9)
        let cross = m.map { $0.leader.weight == $0.follower.weight }
        #expect(cross == [false, false, true, true, true, false, false, false, false], "cross system at \(cross)")
        #expect(m[2].follower == m[1].follower && m[2].leader.weight != m[1].leader.weight, "his change is not his alone")
        #expect(m.map(\.startBeat) == [0, 2, 3, 4, 6, 8, 10, 12, 14])
        for i in [3, 4] {
            #expect(m[i].follower.right.pos.x - m[i].leader.left.pos.x >= 0.1,
                    "count \(i): his left is not outside her right")
        }
        for (mine, theirs) in zip(m.suffix(4), basic.movements.suffix(4)) {
            #expect(mine.leader.left == theirs.leader.left && mine.leader.right == theirs.leader.right
                    && mine.leader.weight == theirs.leader.weight, "beat \(mine.startBeat): he is off the basic eight")
        }
        for (mine, theirs) in zip(m.suffix(3), basic.movements.suffix(3)) {
            #expect(mine.follower.left == theirs.follower.left && mine.follower.right == theirs.follower.right
                    && mine.follower.weight == theirs.follower.weight, "beat \(mine.startBeat): she is off the basic eight")
        }
        #expect(step.durationCounts == 8)
    }

    /// Baldosa, the six count box (Dance Central): his right back, left side, right forward outside her right,
    /// left forward into her track, right side, left close, one step and one weight change per count, in
    /// parallel system all the way. Counts 1 to 3 are the basic eight's; on count 4 his left lands on the line
    /// her right foot travels back on (the signal that there is no cross), and her feet never cross.
    @Test func baldosaIsASixStepBoxWithoutTheCross() throws {
        let step = try Self.bundled("tango.baldosa"), basic = try Self.bundled("tango.basic8")
        let m = step.movements
        #expect(m.count == 6)
        #expect(m.map(\.startBeat) == [0, 2, 4, 6, 8, 10])
        #expect(m.allSatisfy { $0.leader.weight != $0.follower.weight }, "out of parallel system")
        let his: [(Foot, String)] = [(.right, "back"), (.left, "side"), (.right, "forward"), (.left, "forward"),
                                     (.right, "side"), (.left, "close")]
        var standing = step.start.leader.weight
        for (i, mv) in m.enumerated() {
            #expect(mv.leader.weight == his[i].0 && standing != his[i].0, "count \(i + 1): his weight")
            #expect(mv.cue.leader.contains(his[i].1), "count \(i + 1): '\(mv.cue.leader)' is not \(his[i].1)")
            standing = mv.leader.weight
        }
        for (mine, theirs) in zip(m.prefix(3), basic.movements.prefix(3)) {
            #expect(mine.leader.left == theirs.leader.left && mine.leader.right == theirs.leader.right
                    && mine.follower.left == theirs.follower.left && mine.follower.right == theirs.follower.right,
                    "beat \(mine.startBeat): off the basic eight")
        }
        #expect(m[2].follower.right.pos.x - m[2].leader.right.pos.x >= 0.1, "count 3: his right is not outside her")
        #expect(abs(m[3].leader.left.pos.x - m[3].follower.right.pos.x) < 0.03, "count 4: his left is not in her track")
        #expect(m.allSatisfy { $0.follower.right.pos.x < $0.follower.left.pos.x }, "her feet cross")
        #expect(step.durationCounts == 6)
    }

    /// Traspie in the walk: a triple step, three weight changes in double time across two counts (quick on 2,
    /// quick on the and, slow on 3; DG-83 ruling, agent-notes/research-argentine.md) between slow walking steps,
    /// then a close with weight and a hold, six counts in all. Only the first step of the triple travels; the
    /// other two change weight on the spot, for both dancers at the same moment, and both stay in parallel
    /// system. The hold on count 6 keeps every foot and the weight where the close left them.
    @Test func tangoTraspieChangesWeightThreeTimesInTwoCounts() throws {
        let step = try Self.bundled("tango.traspie")
        let m = step.movements
        try #require(m.map(\.beats) == [2, 1, 1, 2, 2, 2, 2], "beats \(m.map(\.beats))")
        var lead = step.start.leader.weight, follow = step.start.follower.weight
        for (i, mv) in m.dropLast().enumerated() {
            #expect(mv.leader.weight != lead && mv.follower.weight != follow, "movement \(i): not a weight change")
            #expect(mv.leader.weight != mv.follower.weight, "movement \(i): out of parallel system")
            lead = mv.leader.weight; follow = mv.follower.weight
        }
        let counts = m[1...3].map { $0.startBeat / step.style.meter.beatsPerCount }
        #expect(counts == [1, 1.5, 2], "the triple starts on counts \(counts), not 2, and, 3")
        for i in 2...3 {
            #expect(m[i].leader.left == m[i - 1].leader.left && m[i].leader.right == m[i - 1].leader.right
                    && m[i].follower.left == m[i - 1].follower.left && m[i].follower.right == m[i - 1].follower.right,
                    "movement \(i): a foot travelled in the triple")
        }
        #expect(m[1].leader.left.pos.y - m[0].leader.left.pos.y > 0.1, "the triple's first step does not travel")
        #expect(m[6].leader == m[5].leader && m[6].follower == m[5].follower, "count 6 is not a hold")
        #expect(m[6].leader.weight == .left, "the figure does not end on the leader's left")
        #expect(step.durationCounts == 6)
    }

    /// DG-40 ruling (b), agent-notes/research-argentine.md: the milonga baldosa is the tango baldosa danced as
    /// milonga lisa, a step on every beat. Same six marks for both roles, one beat each, six beats (three 2/4 bars),
    /// starting and ending with the leader's weight on his left.
    @Test func milongaBaldosaIsTheTangoBoxOneStepPerBeat() throws {
        let milonga = try Self.bundled("milonga.baldosa"), tango = try Self.bundled("tango.baldosa")
        #expect(milonga.style == .milonga && milonga.level == .beginner)
        #expect(milonga.movements.map(\.beats) == Array(repeating: 1.0, count: 6), "beats \(milonga.movements.map(\.beats))")
        #expect(milonga.start == tango.start)
        try #require(milonga.movements.count == tango.movements.count)
        for (m, t) in zip(milonga.movements, tango.movements) {
            #expect(m.leader == t.leader && m.follower == t.follower, "movement at beat \(m.startBeat) differs from the tango box")
        }
        #expect(milonga.start.leader.weight == .left && milonga.movements.last?.leader.weight == .left)
        #expect(milonga.durationBeats == 6)
    }

    /// DG-40 ruling (c), agent-notes/research-argentine.md: the vals ocho is one pivot and step per bar, on beat 1,
    /// three beats each. The vals back ochos keep the tango back ochos' marks and pivots, one movement per bar.
    @Test func valsBackOchosStepOnBeatOneOfEachBar() throws {
        let vals = try Self.bundled("vals.ochos.back"), tango = try Self.bundled("tango.ochos.back")
        #expect(vals.style == .vals)
        #expect(vals.movements.map(\.beats) == [3, 3, 3, 3], "beats \(vals.movements.map(\.beats))")
        let bar = Double(vals.style.meter.beatsPerBar)
        #expect(vals.movements.allSatisfy { $0.startBeat.truncatingRemainder(dividingBy: bar) == 0 }, "a step is off beat 1")
        try #require(vals.movements.count == tango.movements.count)
        #expect(vals.start == tango.start)
        for (v, t) in zip(vals.movements, tango.movements) {
            #expect(v.leader == t.leader && v.follower == t.follower, "movement at beat \(v.startBeat) differs from the tango ochos")
        }
    }

    /// The milonga traspies (research 3a and 3b): a quick step and a quick rebound that sends the weight back to
    /// the foot it came from without moving the feet, then a slow, both dancers at the same moment in parallel
    /// system. On the box the quick step lands beside his right, to his left; going back his right lands
    /// straight behind his left, and the slow takes the weight onto it again. Each ends in the start shape in two counts.
    @Test(arguments: [("milonga.traspie.box", [1.0, 0.5, 0.5, 2], SIMD2(-0.36, 0.0)),
                      ("milonga.traspie.back", [0.5, 0.5, 1, 2], SIMD2(0.12, -0.25))])
    func milongaTraspieRebounds(id: String, beats: [Double], quick: SIMD2<Double>) throws {
        let step = try Self.bundled(id)
        let m = step.movements
        #expect(m.map(\.beats) == beats, "\(id): beats \(m.map(\.beats))")
        #expect(m.allSatisfy { $0.leader.weight != $0.follower.weight }, "\(id): out of parallel system")
        let k = try #require(m.firstIndex { $0.beats == 0.5 }), rebound = m[k + 1]
        let before = k == 0 ? step.start : m[k - 1].end
        // Where his quick foot lands, measured from his other foot: beside it on the box, behind it going back.
        let foot = m[k].leader.weight, other: Foot = foot == .left ? .right : .left
        let moved = m[k].leader.placement(foot).pos - m[k].leader.placement(other).pos
        #expect(((moved - quick) * (moved - quick)).sum() < 1e-12, "\(id): his quick step landed at \(moved)")
        #expect(rebound.beats == 0.5 && rebound.leader.weight == before.leader.weight
                && rebound.follower.weight == before.follower.weight, "\(id): no rebound to the foot before")
        #expect(rebound.leader.left == m[k].leader.left && rebound.leader.right == m[k].leader.right
                && rebound.follower.left == m[k].follower.left && rebound.follower.right == m[k].follower.right,
                "\(id): a foot moved on the rebound")
        #expect(step.durationCounts == 2)
    }
}
