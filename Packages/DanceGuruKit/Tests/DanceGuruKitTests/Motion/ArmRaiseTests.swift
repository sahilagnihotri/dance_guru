import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// In the embrace lessons the arms start at the sides and rise into the hold over the first movement
/// (DG-46). Other steps are in the hold from the first beat.
@Suite("Arms rise into the embrace")
struct ArmRaiseTests {
    let solver = CouplePoseSolver()

    func targets(_ seq: PracticeSequence, _ beat: Double) -> (now: EmbraceTargets, hold: EmbraceTargets) {
        let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .leader,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .follower,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        let kind = seq.embrace(atBeat: beat).current
        return (HumanRetarget.embrace(sequence: seq, atBeat: beat, leader: l, follower: f),
                HumanRetarget.embrace(kind, leader: l, follower: f))
    }

    static func hands(_ t: EmbraceTargets) -> [SIMD3<Double>] {
        [t.leaderLeft.hand, t.leaderRight.hand, t.followerLeft.hand, t.followerRight.hand]
    }

    static let embraceLessons = ["tango.lesson.embrace.close", "tango.lesson.embrace.open", "tango.lesson.embrace.v"]

    @Test(arguments: embraceLessons)
    func handsRiseOverTheFirstMovement(id: String) throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == id })
        let seq = CouplePoseSolverTests.single(step)
        let firstEnd = try #require(step.movements.first).endBeat
        #expect(firstEnd > 0)

        // Beat 0: every hand well away from its hold target, and down by the hips.
        let start = targets(seq, 0)
        for (now, hold) in zip(Self.hands(start.now), Self.hands(start.hold)) {
            #expect(simd_distance(now, hold) > 0.2, "\(id): a hand starts \(simd_distance(now, hold)) m from the hold")
            #expect(now.y < hold.y - 0.2, "\(id): a hand starts only \(hold.y - now.y) m below the hold")
        }
        // Halfway: on the way, neither down nor in the hold.
        let mid = targets(seq, firstEnd / 2)
        for (now, hold) in zip(Self.hands(mid.now), Self.hands(mid.hold)) {
            let d = simd_distance(now, hold)
            #expect(d > 0.02 && d < 0.5, "\(id): a hand \(d) m from the hold halfway through")
        }
        // End of the first movement and after: in the hold.
        for beat in [firstEnd, firstEnd + 0.5, seq.durationBeats] {
            let t = targets(seq, beat)
            for (now, hold) in zip(Self.hands(t.now), Self.hands(t.hold)) {
                #expect(simd_distance(now, hold) < 1e-9, "\(id): a hand off the hold at beat \(beat)")
            }
        }
    }

    /// Not an embrace lesson: the invariant is that only an embrace lesson takes the hold on screen, so a
    /// figure or another lesson is in the hold at beat 0.
    @Test(arguments: ["tango.walk", "tango.ochos.forward", "tango.lesson.walk"])
    func otherStepsStartInTheHold(id: String) throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == id })
        let t = targets(CouplePoseSolverTests.single(step), 0)
        for (now, hold) in zip(Self.hands(t.now), Self.hands(t.hold)) {
            #expect(simd_distance(now, hold) < 1e-9, "\(id): a hand off the hold at beat 0")
        }
    }
}
