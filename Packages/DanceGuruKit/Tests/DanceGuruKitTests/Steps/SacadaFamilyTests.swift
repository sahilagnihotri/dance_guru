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

    /// Which side of the line through a foot, along the way it points, a point lies on.
    static func side(of p: SIMD2<Double>, from f: FootPlacement) -> Double {
        let a = f.angle * .pi / 180
        return simd_dot(p - f.pos, SIMD2(cos(a), sin(a)))
    }

    /// Sanguchito: his right then his left close on the two sides of her left foot (sources: "the leader's
    /// right foot paradas the outside of the follower's left foot. Leader's left foot sandwiches the
    /// follower's left foot"); his right steps back and his left stays; she comes onto her left and closes her
    /// right so her feet are on both sides of his left foot; then her right steps over it.
    @Test func sanguchitoSandwichesHerFootThenHersSandwichHis() throws {
        let s = try step("tango.sanguchito")
        #expect(s.level == .beginner)
        let m = s.movements
        let close = try #require(m.firstIndex {
            Self.gap($0.leader.left, $0.follower.left) < 0.13 && Self.gap($0.leader.right, $0.follower.left) < 0.13
        }, "his feet never close on both sides of her left foot")
        let her = m[close].follower.left
        #expect(m[close].follower.weight == .right, "she is not on her right in the sandwich")
        #expect(Self.gap(m[close].leader.left, m[close].leader.right) > 0.2, "his feet are not either side of hers")
        #expect(Self.gap(m[close - 1].leader.right, her) < 0.13 && Self.gap(m[close - 1].leader.left, her) > 0.2,
                "his right does not arrive first")
        let back = m[close + 1]
        #expect(back.leader.weight == .right, "his right does not step back with weight")
        #expect(Self.gap(back.leader.left, m[close].leader.left) < 1e-6, "his left does not stay")
        #expect(Self.gap(back.leader.right, m[close].leader.right) > 0.3, "his right does not step back")
        #expect(back.follower.weight == .left, "she does not come forward onto her left")
        let his = back.leader.left
        let hold = try #require(m[(close + 1)...].first {
            $0.follower.weight == .left && Self.gap($0.follower.right, his) < 0.18 && Self.gap($0.leader.left, his) < 1e-6
        }, "her right never closes beside his left foot")
        #expect(Self.side(of: hold.follower.left.pos, from: his) * Self.side(of: hold.follower.right.pos, from: his) < 0,
                "her feet are not on both sides of his left foot")
        let over = try #require(m.first { $0.follower.weight == .right && $0.startBeat > hold.startBeat },
                                "she never steps onto her right after the sandwich")
        #expect(Self.gap(over.leader.left, his) < 1e-6, "his foot leaves before she steps over it")
        #expect(Self.side(of: over.follower.right.pos, from: his) * Self.side(of: hold.follower.right.pos, from: his) < 0,
                "her right does not cross over his left foot")
    }

    /// DG-80 ruling (agent-notes/research-argentine.md): no source found puts a chest turn in the sanguchito, and
    /// one says the leader pauses. So on her pasada his chest stays where it was in the sandwich, his cue asks
    /// him to pause and let her step over his foot, and no note tells him to turn his chest.
    @Test func sanguchitoLeaderPausesForThePasada() throws {
        let s = try step("tango.sanguchito")
        let m = s.movements
        let i = try #require(m.firstIndex { $0.cue.follower.lowercased().contains("over his left foot") },
                             "no pasada cue")
        #expect(m[i].leader.torso == m[i - 1].leader.torso, "his chest turns on the pasada")
        #expect(m[i].cue.leader.lowercased().contains("pause and let her step over your foot"), "cue: \(m[i].cue.leader)")
        #expect(!s.teachingNotes.contains { $0.lowercased().contains("turns his chest") }, "a note turns his chest")
    }

    /// The joined hands stay out to the leader's left while she travels round him, as for every figure
    /// in HumanRigTests; this names the figure and beat when it fails.
    @Test(arguments: ["tango.parada", "tango.sacada", "tango.sanguchito"])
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
