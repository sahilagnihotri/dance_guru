import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// The parada with pasada, the sacada and the sanguchito (DG-65): each figure does what the teaching
/// sources describe, not merely something that passes the generic checks.
@Suite("Parada, sacada and sanguchito")
struct SacadaFamilyTests {
    let solver = CouplePoseSolver()

    func step(_ id: String) throws -> Step {
        try #require(CouplePoseSolverTests.library.first { $0.id == id }, "\(id) is not bundled")
    }

    static func gap(_ a: FootPlacement, _ b: FootPlacement) -> Double { simd_distance(a.pos, b.pos) }

    /// Parada: the leader keeps his weight on his left through the whole figure (sources: "the leader
    /// leaves weight on the non-parada foot"), his right comes to rest at her right foot while she waits
    /// on it, and her pasada is a step with her left while his foot is still there.
    @Test func paradaStopsHerRightFootWithHisRightAndSheStepsPast() throws {
        let s = try step("tango.parada")
        #expect(s.level == .beginner)
        for m in s.movements { #expect(m.leader.weight == .left, "leader steps onto a foot at beat \(m.startBeat)") }
        let stop = try #require(s.movements.firstIndex {
            $0.follower.weight == .right && Self.gap($0.leader.right, $0.follower.right) < 0.21
        }, "his right never reaches her right foot")
        let pasada = s.movements[stop + 1]
        #expect(pasada.follower.weight == .left, "her next step after the stop is not with her left")
        #expect(Self.gap(pasada.leader.right, s.movements[stop].leader.right) < 1e-6,
                "his foot leaves before she steps past it")
        let her = s.movements[stop].follower.left.pos, there = pasada.follower.left.pos
        #expect(simd_distance(her, there) > 0.2, "her pasada is not a step")
    }

    /// Sacada: after her right steps across, his right steps WITH weight into the place her trailing left
    /// is leaving (sources: "step into the space that she vacates"), landing close to it but not past it.
    @Test func sacadaStepsIntoTheSpaceHerTrailingLeftLeaves() throws {
        let s = try step("tango.sacada")
        #expect(s.level == .intermediate)
        let i = try #require(s.movements.indices.dropFirst().first {
            s.movements[$0].leader.weight == .right
        }, "the leader never steps onto his right")
        let before = s.movements[i - 1], sac = s.movements[i]
        #expect(before.follower.weight == .right, "she is not on her right when he steps in")
        #expect(sac.follower.weight == .right, "she is not still on her right as he arrives")
        let vacated = before.follower.left.pos
        let reach = simd_distance(sac.leader.right.pos, vacated)
        #expect(reach < 0.1, "his right lands \(reach) m from where her left stood")
        #expect(simd_distance(sac.follower.left.pos, vacated) > 0.1, "her left has not left the space")
        let stride = simd_distance(sac.leader.right.pos, before.leader.right.pos)
        #expect(stride > 0.3, "his sacada is not a step")
    }

    /// The joined hands stay out to the leader's left while she travels round him, as for every figure
    /// in HumanRigTests; this names the figure and beat when it fails.
    @Test(arguments: ["tango.parada", "tango.sacada"])
    func holdStaysOutBeyondHisShoulder(id: String) throws {
        let s = try step(id)
        let seq = CouplePoseSolverTests.single(s)
        var out = (9.0, 0.0)
        for i in 0..<32 {
            let beat = seq.durationBeats * Double(i) / 31
            let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .for(.leader),
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .for(.follower),
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let t = HumanRetarget.embrace(s.embrace, leader: l, follower: f)
            let ls = HumanRetarget.shoulders(l, rig: .leader)
            let lRight = simd_cross(HumanRetarget.forward(yaw: l.torsoYaw), SIMD3(0, 1, 0))
            let beyond = simd_dot(t.leaderLeft.hand - ls.left, -lRight)
            if beyond < out.0 { out = (beyond, beat) }
        }
        print("HOLD \(id): joined hands at least \(out.0) m out at beat \(out.1)")
        #expect(out.0 > 0.06, "joined hands cramped at the leader's shoulder in \(id) at beat \(out.1)")
    }
}
