import Foundation
import Testing
@testable import DanceGuruKit

/// Leg clearance margins for the figures that sit closest to the 0.06 m rule (LegClearanceTests).
///
/// DG-108 rank 1 changes how the free foot travels between its marks (it brushes through the collect point
/// instead of stopping there). Round 1's best variant took the open reverse turn to 0.055 m, the progressive
/// side step to 0.054 m and the sanguchito to 0.057 m (agent-notes/movement-engine.md), about 0.007 m below
/// what the straight path gives them. These figures therefore keep at least 0.012 m above the rule with the
/// current path, so a foot path change of that size still leaves them clear. Each fix moves where a foot goes
/// or how it gets there, never the rule: see SIDE_STEP_EASE and ROCK1_TRACK, ORT5_VIA_FROM_LEFT
/// (scripts/content/author_steps_ballroom.py), and SANDWICH_OUT, HL_TURN and the sanguchito's straight routes
/// (author_steps_sacada.py). The forward ochos joined for DG-118, whose trial curve through the collect point took
/// them to 0.0595 m: OCHOS_FWD_LEFT and OCHOS_FWD_RIGHT (author_steps.py) give 0.076 m now. The rock turn after a
/// left walk (ballroom.tango.rock.turn, 0.065 m) is not on the list: see agent-notes/content-r4.md.
@Suite("Clearance margins")
struct ClearanceMarginTests {
    let solver = CouplePoseSolver()

    /// The rule plus the room the foot path change needs.
    static let margined = LegClearanceTests.minimumClearance + 0.012

    static let tight = ["ballroom.tango.open.reverse.turn", "ballroom.tango.side.step", "tango.sanguchito",
                        "tango.ochos.forward"]

    /// The closest leg approach over one bundled step on its own, sampled every 0.05 beat after refit, the way
    /// LegClearanceTests samples it, and the beat and bone pair where it happens.
    func minimum(_ id: String) throws -> (distance: Double, beat: Double, pair: String) {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == id }, "\(id) is bundled")
        let seq = CouplePoseSolverTests.single(step)
        var worst = (Double.infinity, 0.0, ""), beat = 0.0
        while beat <= seq.durationBeats + 1e-9 {
            let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .leader,
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .follower,
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let c = LegClearanceTests.closest(l, f)
            if c.distance < worst.0 { worst = (c.distance, beat, c.pair) }
            beat += 0.05
        }
        return worst
    }

    @Test(arguments: tight)
    func figureKeepsRoomForTheFootPathChange(_ id: String) throws {
        let m = try minimum(id)
        print("CLEARANCE-MARGIN \(id) \(String(format: "%.3f", m.distance)) m at beat \(String(format: "%.2f", m.beat)), \(m.pair)")
        #expect(m.distance >= Self.margined,
                "\(id): legs \(String(format: "%.3f", m.distance)) m apart at beat \(m.beat), \(m.pair)")
    }

    /// DG-127: the DG-118 foot curve left the progressive side step 0.0001 m over the margin (0.0721 m at beat
    /// 11.55), so the next small path change would have broken it unnoticed. ROCK6_VIA_FROM_RIGHT
    /// (scripts/content/author_steps_ballroom.py, the near side route since DG-127) brings it to 0.092 m; it must keep
    /// 0.01 m over the margin.
    @Test func sideStepKeepsRoomOverTheMargin() throws {
        let m = try minimum("ballroom.tango.side.step")
        #expect(m.distance >= Self.margined + 0.01,
                "side step: legs \(String(format: "%.4f", m.distance)) m apart at beat \(m.beat), \(m.pair)")
    }
}
