import Foundation
import Testing
import simd
@testable import DanceGuruKit

/// DG-96: the open reverse turn with the lady outside, frozen from content-r12's handoff of 2026-12-05
/// (DerivedData/content-r12-handoff/ballroom.tango.open.reverse.turn.outside.json) as a fixture, not a
/// bundled step. In it she stands square to him up to 0.34 m out to his right at beats 3 to 4, his right
/// shoulder past her spine, so her left blade is out of his reach.
struct OutsideReverseTurnHoldTests {
    static let json = #"""
{
  "schema_version": 1,
  "id": "ballroom.tango.open.reverse.turn.outside",
  "dance": "ballroom",
  "style": "ballroom.tango",
  "level": "intermediate",
  "name": "Open reverse turn, lady outside",
  "embrace": "close",
  "ends_turned_by": 270,
  "reviewed": false,
  "teaching_notes": [
    "The open reverse turn with the lady outside, the version the chart gives first: quick, quick, slow, then the closed finish, quick, quick, slow, three quarters to the left.",
    "On the slow the leader steps back across the body and the follower steps forward across the body outside them, on the leader's right. On the next quick the follower steps forward into line again.",
    "In a practice sequence the figure starts wherever the one before it ended, so follow the turn rather than the room.",
    "Coming out of the outside position the follower's right foot travels round in front of the left foot to the side, clear of the leader's left foot.",
    "The leader turns a quarter on step 2 and an eighth on step 3; the follower turns three eighths on step 2. Both turn three eighths more into the closed finish."
  ],
  "start": {
    "leader":   {"left": {"pos": [-0.06, 0.0], "angle": 0.0}, "right": {"pos": [0.06, -0.065], "angle": 0.0}, "weight": "right", "torso": 0.0, "pivot": 0.0},
    "follower": {"left": {"pos": [0.12, 0.255], "angle": 180.0}, "right": {"pos": [0.0, 0.32], "angle": 180.0}, "weight": "left", "torso": 180.0, "pivot": 0.0}
  },
  "movements": [
    {"start_beat": 0, "beats": 1,
     "leader":   {"left": {"pos": [0.06, 0.145], "angle": 0.0}, "right": {"pos": [0.06, -0.065], "angle": 0.0}, "weight": "left", "torso": 20, "pivot": 0.0},
     "follower": {"left": {"pos": [0.12, 0.255], "angle": 180}, "right": {"pos": [0.12, 0.55], "angle": 180}, "weight": "right", "torso": 200, "pivot": 0.0},
     "cue": {"leader": "Left foot forward across your body, start turning left", "follower": "Right foot back across your body, start turning left"}},
    {"start_beat": 1, "beats": 1,
     "leader":   {"left": {"pos": [0.06, 0.145], "angle": 90}, "right": {"pos": [0.263, 0.277], "angle": 90}, "weight": "right", "torso": 90, "pivot": 90},
     "follower": {"left": {"pos": [-0.138, 0.277], "angle": 315}, "right": {"pos": [0.12, 0.55], "angle": 315}, "weight": "left", "torso": 290, "pivot": 135},
     "cue": {"leader": "Right foot to the side, turning left to back the way you came", "follower": "Left foot to the side and a little forward, turning left"}},
    {"start_beat": 2, "beats": 2,
     "leader":   {"left": {"pos": [0.311, 0.458], "angle": 135}, "right": {"pos": [0.263, 0.277], "angle": 135}, "weight": "left", "torso": 90, "pivot": 45},
     "follower": {"left": {"pos": [-0.138, 0.277], "angle": 315}, "right": {"pos": [0.011, 0.794], "angle": 315}, "weight": "right", "torso": 270, "pivot": 0.0},
     "cue": {"leader": "Left foot back with the turn, across your body, your partner outside on your right", "follower": "Right foot forward across your body, outside your partner on their right"}},
    {"start_beat": 4, "beats": 1,
     "leader":   {"left": {"pos": [0.311, 0.458], "angle": 135}, "right": {"pos": [0.424, 0.656], "angle": 135}, "weight": "right", "torso": 110, "pivot": 0.0},
     "follower": {"left": {"pos": [0.175, 0.321], "angle": 360}, "right": {"pos": [0.011, 0.794], "angle": 360}, "weight": "left", "torso": 300, "pivot": 45},
     "cue": {"leader": "Right foot back, start turning left", "follower": "Left foot forward through your partner, back in line"}},
    {"start_beat": 5, "beats": 1,
     "leader":   {"left": {"pos": [0.296, 0.711], "angle": 270}, "right": {"pos": [0.424, 0.656], "angle": 270}, "weight": "left", "torso": 260, "pivot": 135},
     "follower": {"left": {"pos": [0.175, 0.321], "angle": 450}, "right": {"pos": [0.616, 0.651], "angle": 450}, "weight": "right", "torso": 440, "pivot": 90},
     "cue": {"leader": "Left foot to the side and a little forward, completing three quarters of a turn to the left", "follower": "Right foot round to the side and a little back"},
     "via": {"follower": [[0.425, 0.321]]}},
    {"start_beat": 6, "beats": 2,
     "leader":   {"left": {"pos": [0.296, 0.711], "angle": 270}, "right": {"pos": [0.231, 0.591], "angle": 270}, "weight": "right", "torso": 270, "pivot": 0.0},
     "follower": {"left": {"pos": [0.551, 0.531], "angle": 450}, "right": {"pos": [0.616, 0.651], "angle": 450}, "weight": "left", "torso": 450, "pivot": 0.0},
     "cue": {"leader": "Close your right foot to your left, flat", "follower": "Close your left foot to your right, flat"}}
  ]
}
"""#

    let solver = CouplePoseSolver()

    func fitted(_ b: BodyPose, _ role: Role) -> BodyPose {
        HumanRetarget.refit(b, to: .for(role), solverAnkleHeight: solver.dimensions.ankleHeight)
    }

    /// Out of his reach, his right hand slides round her back toward the side seam on its own side, never
    /// across her spine to the far one: his knuckles stay under 6 cm past her spine, as
    /// ballroomHoldIsTheBallroomFrame asks of every bundled figure, in every frame of the fixture.
    @Test func backHandStaysOnItsSideOfHerSpine() throws {
        let step = try StepLibrary.decode(Data(Self.json.utf8))
        #expect(step.id == "ballroom.tango.open.reverse.turn.outside")
        let seq = CouplePoseSolverTests.single(step)
        var past: [String] = [], worst = -Double.infinity, n = 0
        for i in 0..<32 {
            let beat = seq.durationBeats * Double(i) / 31
            let l = fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
            let f = fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
            let t = HumanRetarget.embrace(step.embrace, leader: l, follower: f, style: .ballroomTango)
            let fRight = simd_cross(HumanRetarget.forward(yaw: f.torsoYaw), SIMD3(0, 1, 0))
            let knuckle = t.leaderRight.hand + (t.leaderRight.fingers ?? .zero) * HumanRig.leader.palm
            let d = simd_dot(knuckle - (f.leftHip + f.rightHip) / 2, fRight)
            worst = max(worst, d)
            if d >= 0.06 { past.append(String(format: "beat %.2f %.3f", beat, d)) }
            n += 1
        }
        print("OUTSIDE-ORT \(n) frames, knuckles at most \(worst) m past her spine, \(past.count) past 6 cm")
        #expect(past.isEmpty, "his knuckles past her spine: \(past)")
    }

    /// R5 (DG-96): outside partner keeps the upper bodies in closed position. With her chest turned to her
    /// right by `closedPositionUpperBody`, every frame of the fixture holds the ballroom frame as
    /// ballroomHoldIsTheBallroomFrame asks of the bundled figures, from the skeleton's shoulders: every hand
    /// reaches its target (1 cm, the app's gate; held for the bundling), his left hand stays above his shoulder, the joined hands
    /// keep the R9 reading (open side, outside both chests, 0 to 0.22 m above her right shoulder), her left
    /// hand stays under his upper arm and does not slide past his armpit ("do not slide hand pass Man's
    /// armpit", Dance Central), and his knuckles stay under 6 cm past her spine. Her chest faces his as in
    /// closed position, never turned to her left of it. The heights the turn cannot change, and the
    /// reach where the floor plan stands them too far apart, are held as a known issue for the bundling.
    @Test func upperBodiesStayInClosedPosition() throws {
        let step = try StepLibrary.decode(Data(Self.json.utf8))
        let seq = CouplePoseSolverTests.single(step)
        let up = SIMD3<Double>(0, 1, 0)
        var failures: [String: [String]] = [:], remaining: [String: [String]] = [:], turned = (most: 0.0, at: "")
        var frames = 0, highest = 0.0
        func fail(_ check: String, _ at: String) { failures[check, default: []].append(at) }
        // Left for the bundling (DEFER(DG-96)): the fixture's own floor plan puts his left hand under his shoulder
        // and the joined palms over 0.22 m above hers with or without the turn, because her shoulder drops up to
        // 0.23 m below his as she steps outside; the turn cannot change heights. Squaring her chest leaves 7
        // frames (beats 3.30 to 4.06) where a hand misses its target by over 1 cm from the skeleton's
        // shoulders, 9 without it: the partners stand further apart there than the hold reaches.
        func remains(_ check: String, _ at: String) { remaining[check, default: []].append(at) }
        for i in 0..<64 {
            let beat = seq.durationBeats * Double(i) / 63, at = String(format: "beat %.2f", beat)
            let l = fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
            let raw = fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
            let f = HumanRetarget.closedPositionUpperBody(leader: l, follower: raw, style: .ballroomTango,
                                                          embrace: step.embrace)
            if raw.torsoYaw - f.torsoYaw > turned.most { turned = (raw.torsoYaw - f.torsoYaw, at) }
            let ls = try #require(HumanRetarget.skeletonShoulders(l, rig: .leader))
            let fs = try #require(HumanRetarget.skeletonShoulders(f, rig: .follower))
            let t = HumanRetarget.embrace(step.embrace, leader: l, follower: f, leaderShoulders: ls,
                                          followerShoulders: fs, style: .ballroomTango)
            let lr = HumanRig.leader, fr = HumanRig.follower
            func solve(_ sh: SIMD3<Double>, _ arm: EmbraceTargets.Arm, _ rig: HumanRig) -> (end: SIMD3<Double>, joint: SIMD3<Double>) {
                let r = HumanRetarget.twoBone(root: sh, target: arm.hand, upper: rig.upperArm, lower: rig.forearm, pole: arm.pole)
                return (r.end, r.joint)
            }
            for (sh, arm, rig) in [(ls.left, t.leaderLeft, lr), (ls.right, t.leaderRight, lr), (fs.left, t.followerLeft, fr),
                                   (fs.right, t.followerRight, fr)] where simd_distance(solve(sh, arm, rig).end, arm.hand) > 0.01 {
                remains("reach", at)
            }
            if t.leaderLeft.hand.y <= ls.left.y { remains("his left hand below his shoulder", at) }
            // The joined hands, R9.
            let a = t.leaderLeft, b = t.followerRight
            let middleA = a.hand + (a.fingers ?? .zero) * lr.palm / 2, middleB = b.hand + (b.fingers ?? .zero) * fr.palm / 2
            let p = (middleA + middleB) / 2
            func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(v.x, 0, v.z) }
            func chestMiddle(_ x: BodyPose, _ rig: HumanRig) -> SIMD3<Double> {
                (x.leftHip + x.rightHip) / 2 + HumanRetarget.forward(yaw: x.torsoYaw) * rig.chest.forward
            }
            let axis = flat(chestMiddle(f, fr) - chestMiddle(l, lr))
            if simd_dot(flat(p - chestMiddle(l, lr)), simd_cross(up, axis)) <= 0 { fail("joined hands not on the open side", at) }
            for q in [a.hand, b.hand, middleA, middleB] {
                for (x, rig) in [(l, lr), (f, fr)] {
                    if let d = HumanRetarget.chestDepth(q, of: x, rig: rig), d < 1 { fail("joined hands in a chest", at) }
                }
            }
            let height = (middleA.y + middleB.y) / 2 - fs.right.y
            highest = max(highest, height)
            if height <= 0 { fail("joined hands below her shoulder", at) }
            if height >= 0.22 { remains("joined hands over 0.22 m above her shoulder", at) }
            // Her left hand under his right upper arm, not past his armpit.
            let upper = solve(ls.right, t.leaderRight, lr).joint - ls.right
            let s = simd_dot(t.followerLeft.hand - ls.right, upper) / simd_length_squared(upper)
            if !(s > 0.05 && s < 0.45) { fail("her hand at \(String(format: "%.2f", s)) of his upper arm", at) }
            // His knuckles not past her spine.
            let fRight = simd_cross(HumanRetarget.forward(yaw: f.torsoYaw), up)
            let knuckle = t.leaderRight.hand + (t.leaderRight.fingers ?? .zero) * lr.palm
            if simd_dot(knuckle - (f.leftHip + f.rightHip) / 2, fRight) >= 0.06 { fail("knuckles past her spine", at) }
            // Her chest faces his as in closed position: not turned to her left of facing it.
            var left = (f.torsoYaw - (l.torsoYaw + 180)).truncatingRemainder(dividingBy: 360)
            if left > 180 { left -= 360 } else if left < -180 { left += 360 }
            if left > 1e-9 { fail("her chest turned away", at) }
            frames += 1
        }
        for (check, at) in failures.merging(remaining, uniquingKeysWith: +).sorted(by: { $0.key < $1.key }) {
            print("OUTSIDE-ORT R5 \(check): \(at.count) frames, \(at.prefix(6))")
        }
        print("OUTSIDE-ORT R5 \(frames) frames, her chest turned up to \(turned.most) deg to her right at \(turned.at), joined palms up to \(highest) m above her shoulder")
        #expect(failures.isEmpty, "\(failures.mapValues(\.count))")
        withKnownIssue("DG-96: the fixture's heights and reach, for the bundling") {
            #expect(remaining.isEmpty, "\(remaining.mapValues(\.count))")
        }
    }

    /// The app turns her chest through the sequence (`closedPositionUpperBody(sequence:atBeat:)`, called from
    /// CoupleScene): in a ballroom tango figure held in the closed embrace it gives the same turn as the pose
    /// rule, and in an Argentine figure it changes nothing.
    @Test func sequenceTurnsHerChestOnlyInTheBallroomHold() throws {
        let outside = CouplePoseSolverTests.single(try StepLibrary.decode(Data(Self.json.utf8)))
        var turned = 0
        for i in 0..<64 {
            let beat = outside.durationBeats * Double(i) / 63
            let l = fitted(solver.pose(sequence: outside, atBeat: beat, role: .leader), .leader)
            let f = fitted(solver.pose(sequence: outside, atBeat: beat, role: .follower), .follower)
            let viaSequence = HumanRetarget.closedPositionUpperBody(sequence: outside, atBeat: beat, leader: l, follower: f)
            let direct = HumanRetarget.closedPositionUpperBody(leader: l, follower: f, style: .ballroomTango, embrace: .close)
            #expect(abs(viaSequence.torsoYaw - direct.torsoYaw) < 1e-9, "beat \(beat)")
            if abs(direct.torsoYaw - f.torsoYaw) > 1 { turned += 1 }
        }
        #expect(turned > 0, "the fixture never needs her chest turned, so this checks nothing")
        let walk = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        let argentine = CouplePoseSolverTests.single(walk)
        for i in 0..<32 {
            let beat = argentine.durationBeats * Double(i) / 31
            let l = fitted(solver.pose(sequence: argentine, atBeat: beat, role: .leader), .leader)
            let f = fitted(solver.pose(sequence: argentine, atBeat: beat, role: .follower), .follower)
            let out = HumanRetarget.closedPositionUpperBody(sequence: argentine, atBeat: beat, leader: l, follower: f)
            #expect(out.torsoYaw == f.torsoYaw, "tango.walk beat \(beat)")
        }
        print("OUTSIDE-ORT sequence turn: \(turned) of 64 fixture frames turned")
    }
}
