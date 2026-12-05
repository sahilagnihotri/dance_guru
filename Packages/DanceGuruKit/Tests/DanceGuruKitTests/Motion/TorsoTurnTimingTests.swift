import Foundation
import Testing
@testable import DanceGuruKit

/// When the ballroom torso turns within a movement (DG-119, DG-108 rank 11).
@Suite("Torso turn timing")
struct TorsoTurnTimingTests {
    let solver = CouplePoseSolver()

    /// In ballroom tango the torso turns with the body, not with the staccato foot and not ahead of it.
    /// Sources, as quoted in agent-notes/research-ballroom.md (DG-119): "The body and the leg must move at
    /// the same time, and not one after the other" (https://en.wikipedia.org/wiki/Contra_body_movement);
    /// "Footwork is staccato (sharp), body is legato (fluid)"
    /// (https://rounddancing.net/dance/articles/guest/garza/tango.html). The research ruling (confidence
    /// medium) drops the movement audit's 35 percent at t 0.25 target and asks for this instead: on every
    /// ballroom movement whose torso turns more than 20 degrees, the torso's share of its turn stays within
    /// 0.10 of the body's share of its floor travel at t 0.25 and t 0.5. The 0.10 is the research agent's
    /// choice, unsourced. Both sides count: a torso ahead of the body fails as a torso behind it does.
    ///
    /// The ruling's two points alone could be met by a torso that only lines up there, so the same 0.10
    /// also holds at every 0.02 of the movement, and the torso never turns past either end of its turn.
    /// Before DG-119 was fixed (cab6430) 28 of the 78 ruling checks were over 0.10, worst 0.266.
    @Test func ballroomTorsoTurnsWithTheBody() {
        var checked = 0, apart = 0, worst = (0.0, ""), worstAnywhere = (0.0, ""), overshoot = 0.0
        for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
            let seq = CouplePoseSolverTests.single(step)
            for role in Role.allCases {
                for (index, m) in step.movements.enumerated() {
                    // The body path itself: the floor point over the weighted foot and the torso yaw.
                    func at(_ t: Double) -> (floor: SIMD2<Double>, torso: Double) {
                        solver.bodyPath(seq, beat: m.startBeat + min(t, 1 - 1e-6) * m.beats, role: role)!
                    }
                    let start = at(0), end = at(1)
                    let turn = CouplePoseSolver.wrap(end.torso - start.torso)
                    let chord = end.floor - start.floor
                    let length = (chord * chord).sum().squareRoot()
                    // A turn on the spot has no floor share to compare with.
                    guard abs(turn) > 20, length > 0.05 else { continue }
                    func shares(_ t: Double) -> (torso: Double, body: Double) {
                        let now = at(t)
                        return (CouplePoseSolver.wrap(now.torso - start.torso) / turn,
                                ((now.floor - start.floor) * chord).sum() / (length * length))
                    }
                    func describe(_ t: Double) -> String {
                        let (torso, body) = shares(t)
                        return "\(step.id) \(role) movement \(index) t \(t): torso \(FeetMotionTests.f3(torso)), "
                            + "body \(FeetMotionTests.f3(body))"
                    }
                    for t in [0.25, 0.5] {
                        checked += 1
                        let (torso, body) = shares(t)
                        if abs(torso - body) > 0.10 { apart += 1 }
                        if abs(torso - body) > worst.0 { worst = (abs(torso - body), describe(t)) }
                    }
                    for k in 0...50 {
                        let t = Double(k) / 50
                        let (torso, body) = shares(t)
                        if abs(torso - body) > worstAnywhere.0 { worstAnywhere = (abs(torso - body), describe(t)) }
                        overshoot = max(overshoot, -torso, torso - 1)
                    }
                }
            }
        }
        print("TORSO-TIMING \(checked) checks, \(apart) more than 0.10 apart, worst \(FeetMotionTests.f3(worst.0)) "
              + worst.1 + "; anywhere \(FeetMotionTests.f3(worstAnywhere.0)) " + worstAnywhere.1
              + "; overshoot \(FeetMotionTests.f3(overshoot))")
        #expect(checked >= 40, "too few turning ballroom movements")
        #expect(apart == 0, "\(apart) of \(checked) checks more than 0.10 apart, worst \(worst.0): \(worst.1)")
        #expect(worstAnywhere.0 <= 0.10, "torso and body apart by \(worstAnywhere.0) of the turn, \(worstAnywhere.1)")
        #expect(overshoot <= 0.01, "the torso turns \(overshoot) of its turn past an end of it")
    }
}
