import Foundation
import Testing
@testable import DanceGuruKit

/// The turns walk the follower round the leader's axis, his standing left foot, and not round the middle of
/// the couple (agent-notes/giro.md, DG-42). Taught that way: he turns on his standing foot and she circles it,
/// the same distance from him all the way round, in the molinete cycle forward, side, back, side (DG-60).
/// The giro to the right turns the other way round the same axis, side, back, side, forward (DG-65).
@Suite("Giro axis")
struct GiroAxisTests {
    static func bundled(_ id: String) throws -> Step {
        try #require(try StepLibrary.loadBundled().first { $0.id == id }, "missing step \(id)")
    }

    /// Her bearing round his standing foot in degrees, 0 straight ahead of him, counterclockwise positive.
    static func bearing(_ v: SIMD2<Double>) -> Double { atan2(-v.x, v.y) * 180 / .pi }

    static func wrapped(_ d: Double) -> Double {
        var d = d
        while d <= -180 { d += 360 }
        while d > 180 { d -= 360 }
        return d
    }

    /// He stays on his left foot, which never moves, and his chest turns a little on every movement, all one
    /// way, one full turn in all: counterclockwise for `turn` +1 (to his left), clockwise for -1 (to his right). At every movement end the foot she stands on sits where it stood in the
    /// hold, turned round his standing foot by as much as his chest has turned: so she circles his axis and
    /// stays in front of him, at a constant distance. While she circles, the embrace may open by one amount,
    /// the same at every landing within 0.005 m, pushing her straight out from his axis along the line to her
    /// centre: the tango giros open 0.04 m in the sourced band (T16, FWF p.174, agent-notes/research-r14.md),
    /// the vals turn not at all. Her landings on the hold marks (the last travelling step) are at the hold
    /// distance. The turn is one full turn and ends in the shape it started in.
    @Test(arguments: [("tango.giro.left", 1.0, 0.04), ("vals.turn", 1.0, 0.0), ("tango.giro.right", -1.0, 0.04)])
    func turnsCircleTheLeadersAxisAtAConstantDistance(id: String, turn: Double, open: Double) throws {
        let step = try Self.bundled(id)
        #expect(step.movements.allSatisfy { $0.leader.weight == .left }, "\(id): he must stay on his left")
        let axis = step.start.leader.left.pos
        #expect(step.movements.allSatisfy { $0.leader.left.pos == axis }, "\(id): his standing foot moved")
        let centre = (step.start.follower.left.pos + step.start.follower.right.pos) / 2 - axis
        var chest = step.start.leader.torso, nearest = Double.infinity, farthest = 0.0, worstBearing = 0.0
        for (i, m) in step.movements.enumerated() {
            #expect((m.leader.torso - chest) * turn > -1e-9, "\(id) movement \(i): his chest turned back")
            chest = m.leader.torso
            let foot = m.follower.weight
            let hold = step.start.follower.placement(foot).pos - axis, now = m.follower.placement(foot).pos - axis
            // Where the hold puts her standing foot after his chest has turned, and the line out to her centre.
            let t = (chest - step.start.leader.torso) * .pi / 180
            let r = { (v: SIMD2<Double>) in SIMD2(v.x * cos(t) - v.y * sin(t), v.x * sin(t) + v.y * cos(t)) }
            let held = r(hold), outward = r(centre) / (centre * centre).sum().squareRoot()
            let away = now - held, out = (away * outward).sum()
            let home = ((now - hold) * (now - hold)).sum().squareRoot() < 0.002  // back on its hold mark
            nearest = min(nearest, out); farthest = max(farthest, out)
            let off = Self.wrapped(Self.bearing(now - out * outward) - Self.bearing(hold) - (chest - step.start.leader.torso))
            worstBearing = max(worstBearing, abs(off))
            #expect(abs(off) < 1, "\(id) movement \(i): her \(foot) foot is \(off) degrees off his chest")
            let want = home ? 0 : open
            #expect(abs(out - want) <= 0.005, "\(id) movement \(i): her \(foot) foot is \(out) m out from the hold, want \(want)")
        }
        print("GIRO-AXIS \(id) her standing foot from his axis, out from the hold: \(nearest) to \(farthest) m, "
              + "bearing off his chest at most \(worstBearing) degrees")
        #expect(abs(chest - step.start.leader.torso - 360 * turn) < 1e-6, "\(id): turned \(chest) degrees")
        // Back in the hold: her feet end on their start marks, on the same foot.
        for foot in [Foot.left, .right] {
            let d = step.end.follower.placement(foot).pos - step.start.follower.placement(foot).pos
            #expect((d * d).sum().squareRoot() < 0.002, "\(id): her \(foot) foot ends off its start mark")
        }
        #expect(step.end.follower.weight == step.start.follower.weight)
    }

    /// Her travelling steps: the movements that put her weight on the other foot. The closing movement, which
    /// brings her free foot home without weight, is not one.
    static func travelling(_ step: Step) -> [Movement] {
        var standing = step.start.follower.weight
        return step.movements.filter { m in
            defer { standing = m.follower.weight }
            return m.follower.weight != standing
        }
    }

    /// How far his chest turns in each movement, in degrees.
    static func turns(_ step: Step) -> [Double] {
        let chests = [step.start.leader.torso] + step.movements.map(\.leader.torso)
        return zip(chests, chests.dropFirst()).map { $1 - $0 }
    }

    /// One tango giro turn is one molinete cycle, the textbook giro: four travelling steps of 90 degrees each, cued forward,
    /// side, back, side. Turning left, her left foot takes the forward and back steps (it crosses in front of her,
    /// then behind) and her right, the foot that leads round the circle, takes the side steps. Turning right the
    /// feet swap: her left leads round and takes the side steps, her right crosses, and every step turns the
    /// couple 90 degrees clockwise. A last movement closes her left foot without weight and does not turn the
    /// couple. The tango giros took eight steps of 45 degrees while four measured 0.054 m between the legs, under
    /// the 0.06 m of `LegClearanceTests`; on the current rig four measure 0.067 to 0.073 m (DG-60,
    /// agent-notes/content-r12.md). The vals turn keeps two cycles of eight 45 degree steps: four put a kink in her
    /// pelvis height on the quick side step (SolverPelvisRateTests). It starts its cycle on the back step, which is
    /// where teachers put the quick step (DG-61).
    @Test(arguments: [("tango.giro.left", ["Forward", "Side", "Back", "Side"], 1.0, 4),
                      ("vals.turn", ["Back", "Side", "Forward", "Side"], 1.0, 8),
                      ("tango.giro.right", ["Side", "Back", "Side", "Forward"], -1.0, 4)])
    func oneTurnIsWholeMolineteCycles(id: String, cycle: [String], turn: Double, count: Int) throws {
        let sideFoot: Foot = turn > 0 ? .right : .left, crossFoot: Foot = turn > 0 ? .left : .right
        let step = try Self.bundled(id)
        let steps = Self.travelling(step)
        #expect(steps.count == count, "\(id): \(steps.count) travelling steps in one turn")
        #expect(step.movements.count == steps.count + 1, "\(id): one closing movement after the turn")
        for (i, m) in steps.enumerated() {
            let word = cycle[i % 4]
            #expect(m.cue.follower.hasPrefix(word + " "), "\(id) step \(i + 1): cue is '\(m.cue.follower)', cycle says \(word)")
            #expect(m.follower.weight == (word == "Side" ? sideFoot : crossFoot), "\(id) step \(i + 1): \(word) step on her \(m.follower.weight)")
        }
        let turns = Self.turns(step)
        for (i, t) in turns.dropLast().enumerated() {
            #expect(abs(t - 360 / Double(count) * turn) < 0.01, "\(id) step \(i + 1) turns the couple \(t) degrees")
        }
        #expect(abs(turns.last ?? 1) < 1e-9, "\(id): the close turns the couple")
        let close = try #require(step.movements.last)
        #expect(close.follower.weight == .right && close.cue.follower.contains("without weight"))
        print("GIRO-AXIS \(id) \(steps.count) travelling steps, \(turns.dropLast().min()!) to \(turns.dropLast().max()!) degrees each")
    }

    /// The tango giro steps on every count: her four travelling steps start on counts 1 to 4, so the whole turn
    /// is half a phrase of eight counts and the sequence generator can place it. The close has no count of its
    /// own; it takes the second half of count 4.
    @Test(arguments: ["tango.giro.left", "tango.giro.right"])
    func tangoGiroStepsOnEachCountOfOnePhrase(id: String) throws {
        let step = try Self.bundled(id)
        let meter = step.style.meter
        let counts = Self.travelling(step).map { $0.startBeat / meter.beatsPerCount + 1 }
        #expect(counts == [1, 2, 3, 4], "her steps start on counts \(counts)")
        #expect(step.durationCounts * 2 == Double(meter.countsPerPhrase), "\(step.durationCounts) counts")
    }

    /// The vals turn has one quick step in each cycle, on beat 2, and never steps on every beat (DG-61): back
    /// on beat 1, side on beat 2, forward on the next beat 1, side on the beat 1 after, so a cycle takes three
    /// bars and the two cycles of the full turn take six. No step falls on beat 3 and no bar holds more than
    /// two steps. Her last step is on a beat 1 and the close, which has no weight, stays inside that bar, so
    /// the figure is whole bars and the next one starts on a beat 1.
    @Test func valsTurnHasOneQuickOnBeatTwoInEachCycle() throws {
        let step = try Self.bundled("vals.turn")
        let perBar = Double(step.style.meter.beatsPerBar)
        let steps = Self.travelling(step)
        let beatInBar = steps.map { Int($0.startBeat.truncatingRemainder(dividingBy: perBar)) + 1 }
        let bar = steps.map { Int($0.startBeat / perBar) + 1 }
        print("GIRO-AXIS vals.turn steps on beats \(beatInBar) of bars \(bar), \(step.durationBeats) beats in all")
        #expect(beatInBar == [1, 2, 1, 1, 1, 2, 1, 1], "her steps fall on beats \(beatInBar)")
        #expect(bar == [1, 1, 2, 3, 4, 4, 5, 6], "her steps fall in bars \(bar)")
        for (i, m) in steps.enumerated() where beatInBar[i] == 2 {
            #expect(m.beats == 2 && i > 0 && steps[i - 1].beats == 1, "step \(i + 1): the quick pair is one beat then two")
            #expect(steps[i - 1].cue.follower.hasPrefix("Back ") && m.cue.follower.hasPrefix("Side "),
                    "step \(i + 1): the quick is not the back step and the side step after it")
        }
        #expect(step.durationBeats == 6 * perBar, "\(step.durationBeats) beats")
        let close = try #require(step.movements.last)
        #expect(close.follower.weight == steps.last?.follower.weight, "the close takes weight")
        #expect(Int(close.startBeat / perBar) + 1 == bar.last, "the close is outside the bar of her last step")
    }
}
