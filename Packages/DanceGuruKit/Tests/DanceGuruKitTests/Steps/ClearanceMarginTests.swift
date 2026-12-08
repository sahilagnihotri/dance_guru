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
/// left walk (ballroom.tango.rock.turn, 0.065 m) is not on the list: see agent-notes/content-r4.md, and the DG-143
/// exemptions below.
@Suite("Clearance margins")
struct ClearanceMarginTests {
    let solver = CouplePoseSolver()

    /// The rule plus the room the foot path change needs.
    static let margined = LegClearanceTests.minimumClearance + 0.012

    static let tight = ["ballroom.tango.side.step", "tango.sanguchito", "tango.ochos.forward"]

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

    /// DG-143: figures under the 0.072 m margin but over the 0.06 m rule, kept as they are by ruling
    /// (agent-notes/research-ballroom.md, DG-143). Real partners' legs come closer than this: in the ballroom
    /// tango hold "their knees and thighs are touching, or at least very close to each other"
    /// (https://rounddancing.net/dance/articles/guest/hilton/tango.html), and in close embrace "each has their
    /// right foot in between the feet of their partner" (https://en.wikipedia.org/wiki/Close_embrace). So the
    /// margin is a render safety margin for the foot path, not a dance rule, and moving the charted marks apart
    /// would make these figures less true to the dance. Values are the closest approach measured on 2026-12-04
    /// (agent-notes/content-r9.md); each may not fall more than 3 mm below it, nor below the rule. The ruling
    /// named five figures; baldosa (0.088), basic8 and salida cruzada (0.073) now clear the margin and are held
    /// to it by `everyFigureClearsTheMarginOrIsExempt`. So does the ocho cortado since DG-69 moved her forward ocho
    /// step 0.02 m back for heels (0.077 barefoot, 0.075 in the 7.5 cm sandal, agent-notes/heels-r15.md).
    ///
    /// DG-60 adds the four step giro to the right (0.0662 m), measured 2026-12-05 (agent-notes/content-r12.md): in a
    /// close embrace giro "leg contact is not something to fear" and stepping wide to avoid his leg is "a common
    /// mistake" (Paul Yang, quoted in documentation/research/2026-12-03-tango-geometry-research.json), so the
    /// margin gives way there while the 0.06 m rule still holds.
    ///
    /// DG-181 adds the giro to the left (0.0629 m at beat 6.35, his right thigh to her right thigh as her second side
    /// step lands), measured 2026-12-08 with straight steps, his free right collected behind his standing left at her
    /// side-step landings and her hips toward him at the first (ruling U1: Wikipedia molinete, "foot stays behind the
    /// body"; tangoe14 giro teaching notes; agent-notes/giro2-r14.md). It does not move with his free foot (0.0629 to
    /// 0.0645 over nine places), and the marks are T1's. Since his collected pivots rest at the collect point as they
    /// end (CouplePoseSolver.restedPivot, DG-181, agent-notes/luna-r15.md) it reads 0.0638 at the same beat.
    ///
    /// DG-181 also adds the vals turn (0.0644 m at beat 3.85, his standing left shin to her left shin in her first side
    /// step), measured 2026-12-08 with straight steps and his free right collected behind his standing left at her
    /// side-step landings (ruling U4: Wikipedia molinete; Fredosaurus leader footwork; agent-notes/giro2-r14.md). His
    /// free foot cannot move his standing shin, and the marks are T1's.
    ///
    /// DG-184 adds the open reverse turn (0.0660 m at beat 1.20, his left shin to her left shin; it was on `tight`),
    /// measured 2026-12-08 (agent-notes/ballroom-r15.md). The pinch is static, beats 0.75 to 1.20, both standing: his
    /// left has walked forward in CBMP 0.232 m, the shortest walk ruling T8 allows ("Tango walk, big step. Don't cut it
    /// short", https://www.dancecentral.info/ballroom/international-style/tango/tango-technique), and stands 0.06 m
    /// across and 0.03 m behind her standing left ankle, as in the rock turn above. Only his step length moves it: at
    /// 0.30 m, in a probe, the figure came to 0.058 m and his pelvis moved 0.033 m against its 0.014 pin.
    static let exempt: [String: Double] = ["ballroom.tango.rock.turn": 0.0649,
                                           "tango.giro.right": 0.0662, "tango.giro.left": 0.0638, "vals.turn": 0.0644,
                                           "ballroom.tango.open.reverse.turn": 0.0660]

    @Test func exemptFiguresHoldTheirMeasuredGap() throws {
        for (id, pinned) in Self.exempt.sorted(by: { $0.key < $1.key }) {
            let m = try minimum(id)
            print("CLEARANCE-EXEMPT \(id) \(String(format: "%.4f", m.distance)) m at beat \(String(format: "%.2f", m.beat)), \(m.pair)")
            #expect(m.distance >= max(pinned - 0.003, LegClearanceTests.minimumClearance),
                    "\(id): legs \(String(format: "%.4f", m.distance)) m apart at beat \(m.beat), pinned \(pinned)")
        }
    }

    /// Every bundled figure either clears the margin, is one of the tight figures above, or is exempt by the
    /// DG-143 ruling with its reason. A new figure under the margin must be fixed or ruled on, not slip in.
    @Test func everyFigureClearsTheMarginOrIsExempt() throws {
        var under: [String] = []
        for step in CouplePoseSolverTests.library where Self.exempt[step.id] == nil {
            let m = try minimum(step.id)
            if m.distance < Self.margined {
                under.append("\(step.id) \(String(format: "%.4f", m.distance))")
            }
        }
        #expect(under.isEmpty, "under the \(Self.margined) m margin with no ruling: \(under)")
    }
}
