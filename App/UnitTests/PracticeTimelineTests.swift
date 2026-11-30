import Testing
import DanceGuruKit
@testable import DanceGuru

struct PracticeTimelineTests {
    @Test func builtInBeatFollowsThePlayersClock() {
        #expect(PracticeTimeline.builtInBeat(seconds: 0, bpm: 120) == 0)
        #expect(PracticeTimeline.builtInBeat(seconds: 3, bpm: 120) == 6)
        #expect(PracticeTimeline.builtInBeat(seconds: 3, bpm: 160) == 8)
    }

    @Test func sequenceRepeatsAndWaitsBeforeTheStart() {
        #expect(PracticeTimeline.sequenceBeat(musicBeat: nil, duration: 64) == nil, "paused: no beat")
        #expect(PracticeTimeline.sequenceBeat(musicBeat: -1.5, duration: 64) == 0, "waiting for the downbeat")
        #expect(PracticeTimeline.sequenceBeat(musicBeat: 10, duration: 64) == 10)
        #expect(PracticeTimeline.sequenceBeat(musicBeat: 70, duration: 64) == 6, "the sequence starts over")
    }

    @Test func pulseIsBrightOnTheBeatAndDarkBetween() {
        #expect(PracticeTimeline.pulse(atBeat: 4) == 1)
        #expect(PracticeTimeline.pulse(atBeat: 4.25) == 0.5)
        #expect(PracticeTimeline.pulse(atBeat: 4.75) == 0)
    }

    @Test func phaseShowsPausedOnlyForTheMic() {
        #expect(PracticePhase(source: .mic, session: .paused) == .paused)
        #expect(PracticePhase(source: .mic, session: .listening) == .listening)
        #expect(PracticePhase(source: .builtIn, session: .listening) == .builtIn,
                "the built-in rhythm never waits for the tracker")
    }

    @Test func eachStyleUsesItsOwnRhythm() {
        #expect(Style.allCases.map(PracticeTimeline.pattern(for:)) == [.tango, .milonga, .vals])
    }
}
