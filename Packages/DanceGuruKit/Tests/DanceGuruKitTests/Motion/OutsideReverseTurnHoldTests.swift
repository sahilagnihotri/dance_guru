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
}
