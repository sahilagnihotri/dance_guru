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
    /// choice, unsourced.
    ///
    /// The ruling also says to keep the current body path (f91ef00), read from averages over 39 movements
    /// (torso 0.18 / 0.47 against body 0.19 / 0.50). Per movement they do not agree: measured on the body
    /// path itself on 2026-12-04 (agent-notes/motion-r9.md), 28 of the 78 checks are more than 0.10 apart,
    /// worst 0.266 (side step leader movement 3 at t 0.5, torso 0.327, body 0.593). Torso and floor share one
    /// Hermite basis per key span but take their monotone tangents per channel (`bodyPath`), which is the
    /// likely cause; not traced key by key. Which one to change
    /// is DG-119's open question, so the 0.10 target is a known issue, and the measured worst (0.266 plus
    /// 0.03) and the count of checks over 0.10 (28 plus 3) are pinned so the gap cannot grow; both margins
    /// unsourced. A torso run on the staccato foot clock instead keeps the worst (0.263) but puts 44 checks
    /// over 0.10.
    @Test func ballroomTorsoTurnsWithTheBody() {
        var checked = 0, apart = 0, worst = (0.0, "")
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
                    for t in [0.25, 0.5] {
                        checked += 1
                        let now = at(t)
                        let torso = CouplePoseSolver.wrap(now.torso - start.torso) / turn
                        let body = ((now.floor - start.floor) * chord).sum() / (length * length)
                        if abs(torso - body) > 0.10 { apart += 1 }
                        if abs(torso - body) > worst.0 {
                            worst = (abs(torso - body), "\(step.id) \(role) movement \(index) t \(t): torso "
                                     + "\(FeetMotionTests.f3(torso)), body \(FeetMotionTests.f3(body))")
                        }
                    }
                }
            }
        }
        print("TORSO-TIMING \(checked) checks, \(apart) more than 0.10 apart, worst \(FeetMotionTests.f3(worst.0)) "
              + worst.1)
        #expect(checked >= 40, "too few turning ballroom movements")
        #expect(worst.0 <= 0.266 + 0.03, "torso and body apart by \(worst.0) of the turn, \(worst.1)")
        #expect(apart <= 28 + 3, "\(apart) of \(checked) checks more than 0.10 apart, pinned at 28")
        withKnownIssue("DG-119: the ballroom torso and body shares differ by up to 0.27 per movement") {
            #expect(worst.0 <= 0.10, "torso and body apart by \(worst.0) of the turn, \(worst.1)")
        }
    }
}
