import Foundation
import Testing
import DanceGuruKit
@testable import DanceGuru

struct LearnSessionTests {
    /// Basic 8: tango, 8 movements of 2 beats, a count is 2 beats. At 120 BPM and half speed one
    /// second of playback is one beat.
    static func basic8() throws -> Step {
        try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
    }

    @Test func playsAtHalfSpeedByDefault() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        session.advance(seconds: 1)
        #expect(abs(session.beat - 1) < 1e-9)
    }

    @Test func switchingRoleKeepsPlaybackTime() throws {
        let step = try Self.basic8()
        var session = LearnSession(step: step, role: .leader)
        session.advance(seconds: 3.3)
        let before = session.beat
        #expect(session.cue == step.movements[1].cue.leader)
        session.role = .follower
        #expect(session.beat == before)
        #expect(session.playing)
        #expect(session.cue == step.movements[1].cue.follower)
    }

    @Test func wholeStepLoopsBackToTheStart() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        session.advance(seconds: 17)
        #expect(abs(session.beat - 1) < 1e-9)
        #expect(session.position.count == 1)
    }

    @Test func loopRangeRepeatsOnlyThoseCounts() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        session.setLoop(3...4)
        #expect(session.beat == 4, "a beat outside the new loop jumps to its start")
        session.advance(seconds: 4.5)
        #expect(abs(session.beat - 4.5) < 1e-9)
        #expect(session.position.count == 3)
    }

    @Test func loopOutsideTheStepIsClamped() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        session.setLoop(0...20)
        #expect(session.loopCounts == 1...8)
        session.setLoop(9...12)
        #expect(session.loopCounts == 8...8)
    }

    @Test func pausedSessionStaysPut() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        session.advance(seconds: 2)
        session.playing = false
        session.advance(seconds: 5)
        #expect(abs(session.beat - 2) < 1e-9)
    }

    /// The frame clock advances once per frame: a frame delivered twice, or a stale one, adds no time.
    /// This is what keeps a repeated update in one frame from running the Learn clock twice.
    @Test func frameStepAdvancesOncePerFrame() {
        let t0 = Date(timeIntervalSinceReferenceDate: 1000)
        var step = FrameStep()
        #expect(step.elapsed(at: t0) == nil)
        #expect(step.elapsed(at: t0.addingTimeInterval(1.0 / 60)).map { abs($0 - 1.0 / 60) < 1e-9 } == true)
        #expect(step.elapsed(at: t0.addingTimeInterval(1.0 / 60)) == nil)
        #expect(step.elapsed(at: t0) == nil)
        #expect(step.elapsed(at: t0.addingTimeInterval(2.0 / 60)).map { abs($0 - 1.0 / 60) < 1e-9 } == true)
        // After a pause the paused time is not counted: the first frame only sets the mark.
        step.reset()
        #expect(step.elapsed(at: t0.addingTimeInterval(30)) == nil)
        #expect(step.elapsed(at: t0.addingTimeInterval(30.5)).map { abs($0 - 0.5) < 1e-9 } == true)
    }

    @Test func cueFollowsTheMovement() throws {
        let step = try Self.basic8()
        var session = LearnSession(step: step, role: .follower)
        #expect(session.cue == step.movements[0].cue.follower)
        session.advance(seconds: 6.5)
        #expect(session.movementIndex == 3)
        #expect(session.cue == step.movements[3].cue.follower)
    }

    /// DG-101: the open reverse turn ends turned 270, so the repeat after a wrap must start where the
    /// last one ended, not snap back by the turn.
    @Test(arguments: ["ballroom.tango.open.reverse.turn", "ballroom.tango.back.corte"])
    func wrappedRepeatStartsWhereThePreviousEnded(id: String) throws {
        let step = try #require(StepCatalog.library.first { $0.id == id })
        var session = LearnSession(step: step, role: .leader)
        let solver = CouplePoseSolver()
        for _ in 0..<5 {
            let ending = session.sequence
            let endPose = solver.pose(sequence: ending, atBeat: step.durationBeats, role: .leader)
            // Play to just past the end so the clock wraps.
            session.advance(seconds: (step.durationBeats - session.beat) + 0.001)
            let startPose = solver.pose(sequence: session.sequence, atBeat: 0, role: .leader)
            let gap = (endPose.pelvis - startPose.pelvis)
            #expect((gap * gap).sum().squareRoot() < 0.01)
            var yaw = (endPose.torsoYaw - startPose.torsoYaw).truncatingRemainder(dividingBy: 360)
            if yaw > 180 { yaw -= 360 }
            if yaw < -180 { yaw += 360 }
            #expect(abs(yaw) < 1)
        }
        #expect(session.repeats == 5)
    }

    @Test func partialLoopDoesNotCarry() throws {
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.open.reverse.turn" })
        var session = LearnSession(step: step, role: .leader)
        session.setLoop(1...2)
        session.advance(seconds: 30)
        #expect(session.repeats == 0)
    }

    /// DG-113: setting the whole step again mid session must not snap the couple back to the figure frame.
    @Test func resettingTheFullLoopKeepsTheCarry() throws {
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.open.reverse.turn" })
        var session = LearnSession(step: step, role: .leader)
        session.advance(seconds: 30)
        let before = session.repeats
        #expect(before > 0)
        session.setLoop(1...session.stepCounts)
        #expect(session.repeats == before)
    }

    /// DG-113: a long frame that spans several loops counts every wrap.
    @Test func oneAdvanceSpanningSeveralLoopsCountsEveryWrap() throws {
        var session = LearnSession(step: try Self.basic8(), role: .leader)
        // One whole step loop is 16 s of wall time here (17 s lands on beat 1), so 56 s is 3.5 loops.
        session.advance(seconds: 56)
        #expect(session.repeats == 3)
    }
}
