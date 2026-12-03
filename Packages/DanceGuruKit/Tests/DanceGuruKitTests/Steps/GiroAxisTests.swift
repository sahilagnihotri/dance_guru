import Foundation
import Testing
@testable import DanceGuruKit

/// The turns walk the follower round the leader's axis, his standing left foot, and not round the middle of
/// the couple (agent-notes/giro.md, DG-42). Taught that way: he turns on his standing foot and she circles it.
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

    /// He stays on his left foot, which never moves, and his chest turns counterclockwise a little on every
    /// movement, one full turn in all. At every movement end the foot she stands on sits where it stood in the
    /// hold, turned round his standing foot by as much as his chest has turned: so she circles his axis and
    /// stays in front of him. It may sit up to 0.06 m further out than in the hold (the far side room, which
    /// depends on the embrace and the leader), never closer in.
    @Test(arguments: ["tango.giro.left", "vals.turn"])
    func turnsCircleTheLeadersAxis(id: String) throws {
        let step = try Self.bundled(id)
        #expect(step.movements.allSatisfy { $0.leader.weight == .left }, "\(id): he must stay on his left")
        let axis = step.start.leader.left.pos
        #expect(step.movements.allSatisfy { $0.leader.left.pos == axis }, "\(id): his standing foot moved")
        var chest = step.start.leader.torso, nearest = Double.infinity, farthest = 0.0, worstBearing = 0.0
        for (i, m) in step.movements.enumerated() {
            #expect(m.leader.torso > chest - 1e-9, "\(id) movement \(i): his chest turned back")
            chest = m.leader.torso
            let foot = m.follower.weight
            let hold = step.start.follower.placement(foot).pos - axis, now = m.follower.placement(foot).pos - axis
            let out = (now * now).sum().squareRoot() - (hold * hold).sum().squareRoot()
            nearest = min(nearest, out); farthest = max(farthest, out)
            let off = Self.wrapped(Self.bearing(now) - Self.bearing(hold) - (chest - step.start.leader.torso))
            worstBearing = max(worstBearing, abs(off))
            #expect(abs(off) < 1, "\(id) movement \(i): her \(foot) foot is \(off) degrees off his chest")
            #expect(out >= -0.005, "\(id) movement \(i): her \(foot) foot is \(-out) m inside the hold")
            #expect(out <= 0.06, "\(id) movement \(i): her \(foot) foot is \(out) m outside the hold")
        }
        print("GIRO-AXIS \(id) her standing foot from his axis, against the hold: \(nearest) to \(farthest) m, "
              + "bearing off his chest at most \(worstBearing) degrees")
        #expect(abs(chest - step.start.leader.torso - 360) < 1e-6, "\(id): turned \(chest) degrees")
        // Back in the hold: her feet end on their start marks, on the same foot.
        for foot in [Foot.left, .right] {
            let d = step.end.follower.placement(foot).pos - step.start.follower.placement(foot).pos
            #expect((d * d).sum().squareRoot() < 0.002, "\(id): her \(foot) foot ends off its start mark")
        }
        #expect(step.end.follower.weight == step.start.follower.weight)
    }

    /// The vals turn takes more, smaller steps rather than larger ones: one step a beat, whole bars of three,
    /// and no step turns the couple more than 45 degrees round his axis.
    @Test func valsTurnTakesSmallStepsOnEveryBeat() throws {
        let step = try Self.bundled("vals.turn")
        #expect(step.movements.allSatisfy { $0.beats == 1 })
        #expect(step.durationBeats.truncatingRemainder(dividingBy: 3) == 0, "\(step.durationBeats) beats")
        let chests = [step.start.leader.torso] + step.movements.map(\.leader.torso)
        let turns = zip(chests, chests.dropFirst()).map { $1 - $0 }
        print("GIRO-AXIS vals.turn \(turns.filter { $0 > 1 }.count) turning steps, largest \(turns.max()!) degrees")
        #expect(turns.max()! <= 45 + 1e-6, "a step turns the couple \(turns.max()!) degrees")
    }
}
