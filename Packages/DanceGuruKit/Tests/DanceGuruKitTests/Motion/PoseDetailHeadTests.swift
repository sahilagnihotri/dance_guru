import Foundation
import Testing
@testable import DanceGuruKit

/// Head position (DG-108 rank 10), sampled from `PoseDetail.at` on the bundled figures the way the app does.
@Suite("Pose detail: head")
struct PoseDetailHeadTests {
    static func head(_ seq: PracticeSequence, _ beat: Double, _ role: Role) -> Double {
        PoseDetail.at(sequence: seq, atBeat: beat, role: role).headYaw
    }

    /// The follower's chest against the leader's, read straight from the figure file: 0 square, negative
    /// turned to her right.
    static func turnOut(_ couple: CouplePose) -> Double {
        var d = (couple.follower.torso - couple.leader.torso - 180).truncatingRemainder(dividingBy: 360)
        if d >= 180 { d -= 360 } else if d < -180 { d += 360 }
        return d
    }

    /// The promenade figure, beat by beat: closed at the start, in promenade through the middle, closed at
    /// the end. Her head turns right in promenade and back to the left after; his stays left throughout.
    @Test func ballroomPromenadeTurnsHerHeadRightAndBack() throws {
        let step = try PoseDetailFootTests.step("ballroom.tango.promenade")
        let seq = CouplePoseSolverTests.single(step)
        // From the file: movements starting at beats 1, 2 and 4 end in promenade (her chest 50 to 55
        // degrees out), the ones starting at 5 and 6 end closed.
        #expect(Self.turnOut(step.movements[2].end) < -45 && Self.turnOut(step.movements[5].end) == 0)
        for (beat, follower) in [(0.5, 30.0), (2.5, -40), (4.5, -40), (6.9, 30)] {
            #expect(abs(Self.head(seq, beat, .follower) - follower) < 0.5,
                    "follower head at beat \(beat) is \(Self.head(seq, beat, .follower)), wants \(follower)")
            #expect(abs(Self.head(seq, beat, .leader) - 30) < 0.5,
                    "leader head at beat \(beat) is \(Self.head(seq, beat, .leader)), wants 30")
        }
    }

    /// Every bundled ballroom movement, once the snap is over: her head is right exactly when the
    /// movement ends with her chest turned well out to her right, and left otherwise; his is always left.
    @Test func ballroomHeadsFollowTheHold() {
        var promenade = 0, closed = 0
        for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
            let seq = CouplePoseSolverTests.single(step)
            for m in step.movements where m.beats > PoseDetail.headSnapBeats + 0.05 {
                let beat = m.startBeat + PoseDetail.headSnapBeats + 0.02
                let out = Self.turnOut(m.end)
                let wants = out <= -45 ? -40.0 : 30.0
                if out <= -45 { promenade += 1 } else { closed += 1 }
                #expect(abs(out) <= 20 || out <= -45, "\(step.id) beat \(m.startBeat): turn out \(out) is neither")
                let at = "\(step.id) beat \(beat)"
                #expect(abs(Self.head(seq, beat, .follower) - wants) < 0.5,
                        "\(at): follower head \(Self.head(seq, beat, .follower)), wants \(wants)")
                #expect(abs(Self.head(seq, beat, .leader) - 30) < 0.5, "\(at): leader head \(Self.head(seq, beat, .leader))")
            }
        }
        #expect(promenade >= 4 && closed >= 10, "promenade \(promenade), closed \(closed)")
    }

    /// Argentine tango: the head stays with the chest at every beat of every bundled step.
    @Test func argentineHeadStaysWithTheChest() {
        var samples = 0
        for step in CouplePoseSolverTests.library where step.style != .ballroomTango && !step.movements.isEmpty {
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat <= seq.durationBeats {
                for role in [Role.leader, .follower] {
                    #expect(Self.head(seq, beat, role) == 0, "\(step.id) \(role) beat \(beat)")
                    samples += 1
                }
                beat += 0.1
            }
        }
        #expect(samples > 500)
    }

    /// The head snaps, but over a quarter beat, never in one frame: across generated ballroom sequences it
    /// turns at most 5 degrees in 0.01 beat, and it does turn.
    @Test(arguments: [7, 11])
    func headNeverJumps(seed: Int) throws {
        let seq = try SequenceGenerator.generate(SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4,
                                                                 seed: UInt64(seed)),
                                                 library: CouplePoseSolverTests.library)
        var worst = (0.0, 0.0), turns = 0
        var last = Self.head(seq, 0, .follower)
        var beat = 0.01
        while beat <= seq.durationBeats {
            let now = Self.head(seq, beat, .follower)
            if abs(now - last) > worst.0 { worst = (abs(now - last), beat) }
            if (now < 0) != (last < 0) { turns += 1 }
            last = now
            beat += 0.01
        }
        #expect(worst.0 <= 5, "the head jumps \(worst.0) degrees at beat \(worst.1)")
        #expect(turns >= 2, "seed \(seed): the follower's head never turned out and back (\(turns))")
    }

    /// A mirror turns the head the other way, whichever way the feet are named.
    /// The sides the sources give (PoseDetail header, DG-125): in the closed hold both heads to their own
    /// left (Finch, Together Touch), in promenade his head stays left and hers goes right (Finch), by at
    /// most 1/8 of a rotation (West and Caves, from a search snippet, unconfirmed). The angle sizes
    /// themselves are unsourced (DG-120).
    @Test func ballroomHeadsTurnTheWayTheSourcesSay() throws {
        let h = try #require(PoseDetail.Heads.of(.ballroomTango))
        #expect(h.leaderClosed > 0 && h.followerClosed > 0, "closed hold: both heads to their own left")
        #expect(h.leaderPromenade > 0, "promenade: his head stays to his left")
        #expect(h.followerPromenade < 0 && h.followerPromenade >= -45, "promenade: hers right, at most 45 degrees")
    }

    @Test func mirroringTurnsTheHeadTheOtherWay() {
        let d = PoseDetail(leftFootPitch: 10, rightFootPitch: -20, headYaw: -40)
        #expect(d.mirroredAnatomically == PoseDetail(leftFootPitch: -20, rightFootPitch: 10, headYaw: 40))
        #expect(d.mirroredKeepingNames == PoseDetail(leftFootPitch: 10, rightFootPitch: -20, headYaw: 40))
        #expect(d.scaled(0.5).headYaw == -40)
    }
}
