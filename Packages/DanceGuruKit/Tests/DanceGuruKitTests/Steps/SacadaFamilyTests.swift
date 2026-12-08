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

    /// How far a point lies from a foot on the floor plan: from the nearest point of its centreline, heel to toe
    /// (`CouplePoseSolver.footBack`, `footAhead`). DG-187 (main's ruling, round 15): "beside his foot" is measured
    /// from his foot, not his ankle, since her right closes on the far side of his foot nearer its toes, sandwiching
    /// it ("make sure you sandwich his foot too, before going over", tanguito.co.uk/?p=19881).
    static func fromFoot(_ p: SIMD2<Double>, _ f: FootPlacement) -> Double {
        let a = f.angle * .pi / 180, along = SIMD2(-sin(a), cos(a))
        let t = min(max(simd_dot(p - f.pos, along), -CouplePoseSolver.footBack), CouplePoseSolver.footAhead)
        return simd_distance(p, f.pos + along * t)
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
            $0.follower.weight == .left && Self.fromFoot($0.follower.right.pos, his) < 0.18
                && Self.gap($0.leader.left, his) < 1e-6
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

    /// Where the joined hands sit while she travels round him (R9, agent-notes/research-r13.md): at about the
    /// follower's shoulder height (fredosaurus.com/tango/embrace/), in the middle between the two bodies rather
    /// than at a fixed offset (Dance Central, embrace, closed to open), so out on the open side of the couple
    /// and never inside either chest. Until round 13 this asked for 0.06 m beyond his left shoulder, a floor no
    /// source gives; that distance is still printed, as a measurement only. The reading is shared with
    /// `HumanRigTests.joinedHandsMeetPalmToPalm` (main's ruling, 2026-12-07):
    /// - P, the hold, is the middle of the two palm middles (each wrist plus half a palm along its fingers);
    /// - (a) open side: P lies to the leader's left of the flat line from his chest centre to hers;
    /// - (b) never inside a chest: both wrists and both palm middles at least the rig's chest ellipse
    ///   (`HumanRetarget.chestDepth` 1) from both partners' chests;
    /// - (c) height: the palms 0 to 0.22 m above her right shoulder;
    /// - (d) between the bodies: P's place along the flat line from his left shoulder to her right shoulder,
    ///   as a fraction of it, lies in 0 to 1 (the skeleton's shoulders).
    ///
    /// Until round 13 the sanguchito sandwich (his chest 45, hers 220) put his left wrist 0.747 deep in her
    /// chest ellipse at beat 4.97 (DG-178); placed from the skeleton's shoulders (DG-175) the hold clears it,
    /// and `HumanRetarget.joinedHands` now pushes a hold out of either chest and keeps it between the shoulders.
    @Test(arguments: ["tango.parada", "tango.sacada", "tango.sanguchito"])
    func holdSitsBetweenThemOnTheOpenSide(id: String) throws {
        let s = try step(id)
        let seq = CouplePoseSolverTests.single(s)
        var side = (9.0, 0.0), depth = (9.0, 0.0), low = (9.0, 0.0), high = (-9.0, 0.0)
        var along = (low: (9.0, 0.0), high: (-9.0, 0.0)), beyond = (9.0, 0.0)
        for i in 0..<32 {
            let beat = seq.durationBeats * Double(i) / 31
            let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .for(.leader),
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .for(.follower),
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let t = HumanRetarget.embrace(s.embrace, leader: l, follower: f)
            let r = Self.holdReading(t.leaderLeft, t.followerRight, leader: l, follower: f)
            if r.side < side.0 { side = (r.side, beat) }
            if r.height < low.0 { low = (r.height, beat) }
            if r.height > high.0 { high = (r.height, beat) }
            if r.along < along.low.0 { along.low = (r.along, beat) }
            if r.along > along.high.0 { along.high = (r.along, beat) }
            if r.beyond < beyond.0 { beyond = (r.beyond, beat) }
            if r.depth < depth.0 { depth = (r.depth, beat) }
        }
        print("HOLD \(id): open side by at least \(side.0) m (beat \(side.1)), chest depth at least \(depth.0) "
            + "(beat \(depth.1)), \(low.0) to \(high.0) m above her right shoulder, \(along.low.0) to \(along.high.0) "
            + "of the way from his left shoulder to her right; measurement only: at least \(beyond.0) m out beyond "
            + "his left shoulder (beat \(beyond.1))")
        #expect(side.0 > 0, "joined hands on the closed side of the couple in \(id) at beat \(side.1)")
        #expect(depth.0 >= 1, "joined hands \(depth.0) deep in a chest in \(id) at beat \(depth.1)")
        #expect(low.0 > 0 && high.0 < 0.22, "joined hands \(low.0) to \(high.0) m above her shoulder in \(id)")
        #expect(along.low.0 >= 0 && along.high.0 <= 1,
                "joined hands \(along.low.0) to \(along.high.0) of the way between the shoulders in \(id)")
    }

    /// The R9 reading of a joined hold (see `holdSitsBetweenThemOnTheOpenSide`): P's offset to the leader's
    /// left of the line between the chest centres, the least chest depth of either wrist or palm middle in
    /// either chest (9 where none is in a chest's height band), the palms' height above her right shoulder,
    /// P's fraction of the way from his left shoulder to her right, and how far his wrist sits out beyond his
    /// left shoulder (the old measure).
    static func holdReading(_ his: EmbraceTargets.Arm, _ hers: EmbraceTargets.Arm, leader l: BodyPose,
                            follower f: BodyPose)
        -> (side: Double, depth: Double, height: Double, along: Double, beyond: Double) {
        let up = SIMD3<Double>(0, 1, 0)
        func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(v.x, 0, v.z) }
        let palmHis = his.hand + (his.fingers ?? up) * HumanRig.leader.palm / 2
        let palmHers = hers.hand + (hers.fingers ?? up) * HumanRig.follower.palm / 2
        let p = (palmHis + palmHers) / 2
        let cL = (l.leftHip + l.rightHip) / 2 + HumanRetarget.forward(yaw: l.torsoYaw) * HumanRig.leader.chest.forward
        let cF = (f.leftHip + f.rightHip) / 2 + HumanRetarget.forward(yaw: f.torsoYaw) * HumanRig.follower.chest.forward
        let u = simd_normalize(flat(cF - cL))
        let side = simd_dot(flat(p - cL), simd_cross(up, u))
        let depth = [his.hand, hers.hand, palmHis, palmHers].flatMap { w in
            [HumanRetarget.chestDepth(w, of: l, rig: .leader), HumanRetarget.chestDepth(w, of: f, rig: .follower)]
        }.compactMap { $0 }.min() ?? 9
        // The skeleton's shoulders, where the app draws them (DG-173), which `HumanRetarget.shoulders` returns
        // since DG-175.
        let ls = HumanRetarget.skeletonShoulders(l, rig: .leader) ?? HumanRetarget.shoulders(l, rig: .leader)
        let fs = HumanRetarget.skeletonShoulders(f, rig: .follower) ?? HumanRetarget.shoulders(f, rig: .follower)
        let line = flat(fs.right - ls.left)
        let along = simd_dot(flat(p - ls.left), line) / simd_length_squared(line)
        let lRight = simd_cross(HumanRetarget.forward(yaw: l.torsoYaw), up)
        let beyond = simd_dot(his.hand - ls.left, -lRight)
        return (side, depth, (palmHis.y + palmHers.y) / 2 - fs.right.y, along, beyond)
    }
}
