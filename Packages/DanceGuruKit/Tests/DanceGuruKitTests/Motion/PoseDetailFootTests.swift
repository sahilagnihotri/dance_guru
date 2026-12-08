import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Heel and toe leads and releases (DG-108 rank 5): measured by sampling `PoseDetail.at` the way the app
/// does, on the bundled figures.
@Suite("Pose detail: feet")
struct PoseDetailFootTests {
    let solver = CouplePoseSolver()

    static func step(_ id: String) throws -> Step {
        try #require(CouplePoseSolverTests.library.first { $0.id == id }, "\(id) not bundled")
    }

    /// A movement's moving foot, how far it travels along the way it points when it lands and across that,
    /// and whether the weight goes onto it, read straight from the floor plan.
    struct Travel {
        var foot: Foot
        var along: Double
        var across: Double
        var takesWeight: Bool
        var startBeat: Double
        var endBeat: Double
    }

    static func travels(_ step: Step, role: Role) -> [Travel] {
        var from = step.start.pose(for: role)
        var out: [Travel] = []
        for m in step.movements {
            let to = m.end.pose(for: role)
            let foot = from.weight.other
            let d = to.placement(foot).pos - from.placement(foot).pos
            let a = to.placement(foot).angle * .pi / 180
            out.append(Travel(foot: foot, along: d.x * -sin(a) + d.y * cos(a), across: d.x * cos(a) + d.y * sin(a),
                              takesWeight: to.weight == foot, startBeat: m.startBeat, endBeat: m.endBeat))
            from = to
        }
        return out
    }

    func pitch(_ seq: PracticeSequence, _ beat: Double, _ role: Role, _ foot: Foot) -> Double {
        PoseDetail.at(sequence: seq, atBeat: beat, role: role).pitch(foot)
    }

    /// Ballroom tango forward walks land heel first and then go flat, while the back foot releases its heel;
    /// back walks land toe first and the front foot's toe releases (ballroomdancers.com, Tango overview).
    @Test func ballroomWalksLeadWithTheHeelForwardAndTheToeBack() throws {
        let step = try Self.step("ballroom.tango.walks")
        let seq = CouplePoseSolverTests.single(step)
        var forward = 0, back = 0
        for role in [Role.leader, .follower] {
            for m in Self.travels(step, role: role) where m.takesWeight && abs(m.along) >= 0.15 && abs(m.along) > abs(m.across) {
                let landing = m.endBeat - 0.02
                let lead = pitch(seq, landing, role, m.foot), release = pitch(seq, landing, role, m.foot.other)
                let at = "\(role) \(m.foot) step at beat \(m.startBeat)"
                if m.along > 0 {
                    forward += 1
                    #expect(lead >= 10, "\(at): forward step lands at pitch \(lead), wants a heel lead")
                    #expect(release <= -15, "\(at): back foot pitch \(release), wants its heel released")
                } else {
                    back += 1
                    #expect(lead <= -10, "\(at): back step lands at pitch \(lead), wants a toe lead")
                    #expect(release >= 10, "\(at): front foot pitch \(release), wants its toe released")
                }
                // Flat once the weight is on it, if the figure is still going.
                if m.endBeat + 0.5 < step.durationBeats {
                    let settled = pitch(seq, m.endBeat + 0.5, role, m.foot)
                    #expect(abs(settled) < 1, "\(at): still pitched \(settled) half a beat after landing")
                }
            }
        }
        #expect(forward >= 2 && back >= 2, "walks should have forward and back steps: \(forward) \(back)")
    }

    /// Argentine tango: forward steps land flat (schools differ, so no lead is drawn), back steps reach with
    /// the ball of the foot, and the back foot releases its heel as the body moves on.
    @Test func argentineWalkLandsFlatForwardAndOnTheToeBack() throws {
        let step = try Self.step("tango.walk")
        let seq = CouplePoseSolverTests.single(step)
        var checked = 0
        for role in [Role.leader, .follower] {
            for m in Self.travels(step, role: role) where m.takesWeight && abs(m.along) >= 0.15 {
                let landing = m.endBeat - 0.02
                let lead = pitch(seq, landing, role, m.foot), release = pitch(seq, landing, role, m.foot.other)
                if m.along > 0 {
                    #expect(abs(lead) < 1, "\(role) forward step at \(m.startBeat) pitched \(lead)")
                    #expect(release <= -15, "\(role) back foot at \(m.startBeat) pitched \(release)")
                } else {
                    #expect(lead <= -10, "\(role) back step at \(m.startBeat) pitched \(lead)")
                }
                checked += 1
            }
        }
        #expect(checked >= 4)
    }

    /// DG-170: a backward step lands on the ball of the foot and then lowers the heel, "phalanges-metatarsal-
    /// plantar-heel" (Laguna 2020, "Biomechanical analysis and metric interpretation of 'walking' in tango
    /// dance", European Review of Artistic Studies 11(4), p. 9, https://doi.org/10.37334/eras.v11i4.249: the
    /// dancers found that in the backward step "foot supports are reversed"). Checked on the figure as drawn
    /// (grounded with the partner, the human rigs), for every bundled back step in every style that travels at
    /// least 0.15 m and takes the weight: just before it lands the foot is heel up by at least `ballFirst`, and
    /// within the half beat after landing, before any next step, its heel comes down: to within 1 degree of flat
    /// as the step asks (`PoseDetail.at`), and as drawn at least two thirds of the way from its landing pitch.
    /// Drawn, ballroom tango's heel room (DG-117) may keep a standing heel a little up where the leg falls short
    /// of the level: measured 2026-12-05, four ballroom back steps keep 1.3 to 4.6 degrees, and with the heel
    /// room off every one comes flat.
    static let ballFirst = 5.0

    @Test func backStepsLandOnTheBallThenLowerTheHeel() throws {
        var checked = 0, styles = Set<Style>(), failures: [String] = []
        var shallowest = (pitch: -Double.infinity, at: "")
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            for role in Role.allCases {
                let moves = Self.travels(step, role: role)
                for (i, m) in moves.enumerated() where m.takesWeight && m.along <= -0.15 && abs(m.along) > abs(m.across) {
                    let landing = drawnPitch(seq, m.endBeat - 0.02, role, m.foot)
                    let at = "\(step.id) \(role) \(m.foot) back step at beat \(m.startBeat)"
                    if landing > shallowest.pitch { shallowest = (landing, at) }
                    if landing > -Self.ballFirst { failures.append("\(at) lands at \(landing)") }
                    // Down to flat within half a beat, or before the next movement sets this foot off again.
                    let until = min(m.endBeat + 0.5, i + 1 < moves.count && moves[i + 1].foot == m.foot
                                    ? moves[i + 1].startBeat : m.endBeat + 0.5, step.durationBeats)
                    var flattest = Double.infinity, asked = Double.infinity, beat = m.endBeat
                    while beat <= until + 1e-9 {
                        flattest = min(flattest, abs(drawnPitch(seq, beat, role, m.foot)))
                        asked = min(asked, abs(pitch(seq, beat, role, m.foot)))
                        beat += 0.02
                    }
                    if until > m.endBeat + 0.2, asked > 1 { failures.append("\(at) is asked to stay \(asked) off flat") }
                    if until > m.endBeat + 0.2, flattest > abs(landing) / 3 {
                        failures.append("\(at) lands at \(landing) and is drawn \(flattest) off flat")
                    }
                    checked += 1
                    styles.insert(step.style)
                }
            }
        }
        print("BACK-STEPS \(checked) checked in \(styles.count) styles, shallowest landing \(shallowest)")
        #expect(checked > 50 && styles.count == Style.allCases.count)
        #expect(failures.isEmpty, "\(failures.prefix(10))")
    }

    /// The moving foot's pitch as the app draws it: refitted to the human rigs and grounded with the partner.
    func drawnPitch(_ seq: PracticeSequence, _ beat: Double, _ role: Role, _ foot: Foot) -> Double {
        let d = solver.dimensions
        var pose: [Role: BodyPose] = [:]
        for r in Role.allCases {
            pose[r] = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: r), to: HumanRig.for(r),
                                          solverAnkleHeight: d.ankleHeight)
        }
        func legs(_ r: Role) -> PoseDetail.Legs {
            let rig = HumanRig.for(r)
            return rig.legs
        }
        let g = PoseDetail.grounded(leader: pose[.leader]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                                    legs: legs(.leader), follower: pose[.follower]!,
                                    PoseDetail.at(sequence: seq, atBeat: beat, role: .follower), legs: legs(.follower),
                                    style: seq.style)
        return (role == .leader ? g.leader.detail : g.follower.detail).pitch(foot)
    }

    /// Side steps use the whole foot: every bundled movement that travels mostly sideways lands flat.
    @Test func sideStepsLandFlat() {
        var checked = 0
        for step in CouplePoseSolverTests.library where !step.movements.isEmpty {
            let seq = CouplePoseSolverTests.single(step)
            for role in [Role.leader, .follower] {
                for m in Self.travels(step, role: role) where abs(m.across) > 0.1 && abs(m.across) > 2 * abs(m.along) {
                    let p = pitch(seq, m.endBeat - 0.02, role, m.foot)
                    #expect(abs(p) < 1, "\(step.id) \(role) side step at \(m.startBeat) pitched \(p)")
                    checked += 1
                }
            }
        }
        #expect(checked >= 10)
    }

    /// No foot snaps from one pitch to another: across generated sequences of every style, step boundaries
    /// included, the pitch changes by at most 3 degrees in 0.01 beat.
    @Test(arguments: Style.allCases)
    func pitchNeverJumps(style: Style) throws {
        let seq = try SequenceGenerator.generate(SequenceRequest(style: style, level: .advanced, phrases: 4, seed: 7),
                                                 library: CouplePoseSolverTests.library)
        var worst = (0.0, 0.0, "")
        for role in [Role.leader, .follower] {
            var last = PoseDetail.at(sequence: seq, atBeat: 0, role: role)
            var beat = 0.01
            while beat <= seq.durationBeats {
                let now = PoseDetail.at(sequence: seq, atBeat: beat, role: role)
                for foot in Foot.allCases {
                    let jump = abs(now.pitch(foot) - last.pitch(foot))
                    if jump > worst.0 { worst = (jump, beat, "\(role) \(foot)") }
                }
                last = now
                beat += 0.01
            }
        }
        #expect(worst.0 <= 3, "\(style): pitch jumps \(worst.0) degrees at beat \(worst.1), \(worst.2)")
    }

    /// A standing foot asked to release its toes loses its heel room over `roomFadeBeats` (0.5 beat), and
    /// toe room comes and goes over the same, so the grounded pitch has time to follow (DG-140, DG-117).
    /// Across generated ballroom sequences on seven seeds, step boundaries included, no foot's heel room
    /// rises toward 0 by more than 2 degrees in 0.01 beat and no toe room changes by more than 2. A
    /// smoothstep over 0.5 beat moves 25 degrees at most 0.75 degrees per 0.01 beat; a fade made instant
    /// moves the whole 25 at once. Heel room may fall back to -25 at once, when the foot becomes the moving
    /// foot, which asks no heel room of it: `grounded` gives a foot asked 5 degrees or more toes up none.
    @Test func roomFadesOverHalfABeat() throws {
        var heel = (0.0, 0.0, ""), toe = (0.0, 0.0, ""), heelFading = 0, toeFading = 0
        for seed in 1...7 {
            let seq = try SequenceGenerator.generate(
                SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4, seed: UInt64(seed)),
                library: CouplePoseSolverTests.library)
            for role in [Role.leader, .follower] {
                var last = PoseDetail.at(sequence: seq, atBeat: 0, role: role)
                var beat = 0.01
                while beat <= seq.durationBeats {
                    let now = PoseDetail.at(sequence: seq, atBeat: beat, role: role)
                    for foot in Foot.allCases {
                        let rise = now.heelRoom(foot) - last.heelRoom(foot)
                        let change = abs(now.toeRoom(foot) - last.toeRoom(foot))
                        if rise > 0.01 { heelFading += 1 }
                        if change > 0.01 { toeFading += 1 }
                        if rise > heel.0 { heel = (rise, beat, "seed \(seed) \(role) \(foot)") }
                        if change > toe.0 { toe = (change, beat, "seed \(seed) \(role) \(foot)") }
                    }
                    last = now
                    beat += 0.01
                }
            }
        }
        print("ROOM-FADE heel rises \(heel.0) deg at beat \(heel.1) \(heel.2), \(heelFading) frames fading; "
              + "toe changes \(toe.0) deg at beat \(toe.1) \(toe.2), \(toeFading) frames fading")
        #expect(heelFading > 100, "no heel room fade measured")
        #expect(toeFading > 100, "no toe room fade measured")
        #expect(heel.0 <= 2, "heel room rises \(heel.0) degrees in 0.01 beat at beat \(heel.1), \(heel.2)")
        #expect(toe.0 <= 2, "toe room changes \(toe.0) degrees in 0.01 beat at beat \(toe.1), \(toe.2)")
    }

    // MARK: Grounding

    struct Contact {
        var heel: SIMD3<Double>
        var ball: SIMD3<Double>
    }

    /// Where the heel and the ball stand with the foot pitched by `pitch` degrees past its shoe's rest: the
    /// shoe's own contact points (`FootShape.contacts`: heel tip and sole under the ball, at `restPitch`)
    /// turned about the ankle. Barefoot these are the bare heel and ball, `ankleHeight` below the ankle.
    static func contact(ankle: SIMD3<Double>, yaw: Double, pitch: Double, foot: FootShape) -> Contact {
        let f = PoseDetail.toes(yaw), r = pitch * .pi / 180, c = foot.contacts
        func at(_ p: (along: Double, up: Double)) -> SIMD3<Double> {
            ankle + f * (p.along * cos(r) - p.up * sin(r)) + SIMD3(0, p.along * sin(r) + p.up * cos(r), 0)
        }
        return Contact(heel: at(c.heel), ball: at(c.ball))
    }

    /// The app rolls each pitched foot about its heel or ball: nothing goes through the floor, a foot
    /// standing with its heel released keeps its ball where the flat foot had it, and pitching the feet never
    /// brings the partners' legs closer than 0.06 m, or closer than the flat legs already were where the
    /// solver has them nearer than that. How close the flat legs come is the solver's business and
    /// LegClearanceTests' to check, so a solver change that narrows the legs does not fail this test
    /// (DG-122). Every bundled step, both roles, after refit.
    @Test func groundedFeetStayOnTheFloorAndClearThePartner() {
        var worstFloor = (Double.infinity, ""), worstSlide = (0.0, ""), worstClear = (Double.infinity, "")
        var worstLoss = (Double.infinity, "")
        var released = 0, pitched = 0, wanted = 0.0, shown = 0.0
        for step in CouplePoseSolverTests.library where !step.movements.isEmpty {
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                var flat: [Role: BodyPose] = [:], detail: [Role: PoseDetail] = [:], legs: [Role: PoseDetail.Legs] = [:]
                for role in [Role.leader, .follower] {
                    let rig = HumanRig.for(role)
                    flat[role] = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: role), to: rig,
                                                     solverAnkleHeight: solver.dimensions.ankleHeight)
                    detail[role] = PoseDetail.at(sequence: seq, atBeat: beat, role: role)
                    legs[role] = rig.legs
                }
                let couple = PoseDetail.grounded(leader: flat[.leader]!, detail[.leader]!, legs: legs[.leader]!,
                                                 follower: flat[.follower]!, detail[.follower]!, legs: legs[.follower]!,
                                                 style: seq.style)
                let grounded: [Role: BodyPose] = [.leader: couple.leader.pose, .follower: couple.follower.pose]
                for role in [Role.leader, .follower] {
                    let pose = flat[role]!, shape = legs[role]!.foot
                    let g = role == .leader ? couple.leader : couple.follower
                    let at = "\(step.id) \(role) beat \(beat)"
                    if g.detail.pitch(.left) != 0 || g.detail.pitch(.right) != 0 { pitched += 1 }
                    for side in Foot.allCases {
                        wanted += abs(detail[role]!.pitch(side))
                        shown += abs(g.detail.pitch(side))
                    }
                    for side in Foot.allCases {
                        let before = side == .left ? pose.leftFoot : pose.rightFoot
                        let after = side == .left ? g.pose.leftFoot : g.pose.rightFoot
                        let yaw = side == .left ? pose.leftFootYaw : pose.rightFootYaw
                        let c = Self.contact(ankle: after, yaw: yaw, pitch: g.detail.pitch(side), foot: shape)
                        let low = min(c.heel.y, c.ball.y)
                        if low < worstFloor.0 { worstFloor = (low, "\(at) \(side)") }
                        if before.y < shape.standHeight + 1e-6 && g.detail.pitch(side) < -5 {
                            released += 1
                            let flatBall = Self.contact(ankle: before, yaw: yaw, pitch: 0, foot: shape).ball
                            let slide = simd_distance(flatBall, c.ball)
                            if slide > worstSlide.0 { worstSlide = (slide, "\(at) \(side)") }
                        }
                    }
                }
                let clear = LegClearanceTests.closest(grounded[.leader]!, grounded[.follower]!)
                if clear.distance < worstClear.0 { worstClear = (clear.distance, "\(step.id) beat \(beat) \(clear.pair)") }
                // How far the pitched legs stay above what grounding promises: each pair its floor
                // (`PoseDetail.clearanceFloor`, the right thighs closer in ballroom tango, DG-117), or the flat
                // margin where that is already lower.
                let flatClear = PoseDetail.legMargin(flat[.leader]!, flat[.follower]!, style: seq.style)
                let loss = PoseDetail.legMargin(grounded[.leader]!, grounded[.follower]!, style: seq.style)
                    - min(0, flatClear)
                if loss < worstLoss.0 { worstLoss = (loss, "\(step.id) beat \(beat) \(clear.pair) flat \(flatClear)") }
                beat += 0.05
            }
        }
        #expect(worstFloor.0 >= -0.002, "a heel or ball sinks to \(worstFloor.0) m at \(worstFloor.1)")
        #expect(worstSlide.0 <= 0.002, "a released foot's ball slides \(worstSlide.0) m at \(worstSlide.1)")
        #expect(released > 50, "too few released feet seen: \(released)")
        #expect(pitched > 500, "too few pitched frames survive the clearance check: \(pitched)")
        // A dancer sees the leads and releases only if grounding keeps most of them.
        #expect(shown >= 0.9 * wanted, "grounding keeps only \(shown / wanted) of the wanted pitch")
        #expect(worstLoss.0 >= -1e-4,
                "pitching the feet brings the legs \(-worstLoss.0) m inside what grounding promises at \(worstLoss.1)")
        print("PoseDetail grounding: lowest contact \(worstFloor), ball slide \(worstSlide), clearance \(worstClear), margin over the promise \(worstLoss), released \(released), pitched \(pitched), kept \(shown / wanted)")
    }
}
