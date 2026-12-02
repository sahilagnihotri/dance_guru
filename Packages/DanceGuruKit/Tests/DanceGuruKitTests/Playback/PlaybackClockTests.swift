import Testing
@testable import DanceGuruKit

@Suite("Playback clock")
struct PlaybackClockTests {
    @Test func advancesAtTempoTimesSpeed() {
        var clock = PlaybackClock(tempoBPM: 120)
        clock.advance(seconds: 1.5, meter: Style.tango.meter)
        #expect(abs(clock.beat - 3) < 1e-9)
        clock.speed = 0.5
        clock.advance(seconds: 2, meter: Style.tango.meter)
        #expect(abs(clock.beat - 5) < 1e-9)
    }

    @Test func loopsBackToLoopStart() {
        // Tango counts are two beats, so counts 3...5 cover beats 4 to 10 of the phrase.
        var clock = PlaybackClock(tempoBPM: 60)
        clock.loop = 3...5
        clock.sync(toBeat: 9.5)
        clock.advance(seconds: 0.5, meter: Style.tango.meter)
        #expect(abs(clock.beat - 4) < 1e-9)
        clock.sync(toBeat: 9.5)
        clock.advance(seconds: 0.75, meter: Style.tango.meter)
        #expect(abs(clock.beat - 4.25) < 1e-9)
    }

    @Test func loopStaysInsideTheCurrentPhrase() {
        // The second tango phrase starts at beat 16, so its counts 3...5 are beats 20 to 26.
        var clock = PlaybackClock(tempoBPM: 60)
        clock.loop = 3...5
        clock.sync(toBeat: 25.5)
        clock.advance(seconds: 1, meter: Style.tango.meter)
        #expect(abs(clock.beat - 20.5) < 1e-9)
    }

    @Test func loopUsesTheMeterCountLength() {
        // Vals counts are three beats, so counts 1...2 cover beats 0 to 6.
        var clock = PlaybackClock(tempoBPM: 60)
        clock.loop = 1...2
        clock.sync(toBeat: 5.5)
        clock.advance(seconds: 1, meter: Style.vals.meter)
        #expect(abs(clock.beat - 0.5) < 1e-9)
    }

    @Test func beatBeforeLoopPlaysIntoIt() {
        var clock = PlaybackClock(tempoBPM: 60)
        clock.loop = 3...5
        clock.advance(seconds: 1, meter: Style.tango.meter)
        #expect(abs(clock.beat - 1) < 1e-9)
    }

    @Test func pastLoopPlaysOnToNextPhrase() {
        // A sync can land after the loop's end; the clock plays on and loops again in the next phrase.
        var clock = PlaybackClock(tempoBPM: 60)
        clock.loop = 3...5
        clock.sync(toBeat: 12)
        clock.advance(seconds: 6, meter: Style.tango.meter)
        #expect(abs(clock.beat - 18) < 1e-9)
    }

    @Test func speedIsClamped() {
        var clock = PlaybackClock(tempoBPM: 120)
        clock.speed = 3
        #expect(clock.speed == 1.25)
        clock.speed = 0.2
        #expect(clock.speed == 0.2)
        clock.speed = 0.01
        #expect(clock.speed == 0.1)
        clock.speed = 2
        #expect(clock.speed == 1.25)
        #expect(PlaybackClock(tempoBPM: 120, speed: 0).speed == 0.1)
    }

    @Test func speedStepsWalkTheLadderAndStopAtTheEnds() {
        var speed = 0.5
        speed = PlaybackClock.slower(than: speed)
        #expect(speed == 0.25)
        speed = PlaybackClock.slower(than: speed)
        #expect(speed == 0.1)
        #expect(PlaybackClock.slower(than: 0.1) == 0.1)
        #expect(PlaybackClock.faster(than: 0.1) == 0.25)
        #expect(PlaybackClock.faster(than: 1.0) == 1.25)
        #expect(PlaybackClock.faster(than: 1.25) == 1.25)
        // Off-ladder speeds snap to the neighbouring step.
        #expect(PlaybackClock.slower(than: 0.6) == 0.5)
        #expect(PlaybackClock.faster(than: 0.6) == 0.75)
        var clock = PlaybackClock(tempoBPM: 120, speed: 1.25)
        clock.advance(seconds: 1, meter: Style.tango.meter)
        #expect(abs(clock.beat - 2.5) < 1e-9)
    }

    @Test func syncJumpsToTrackerBeat() {
        var clock = PlaybackClock(tempoBPM: 120)
        clock.advance(seconds: 1, meter: Style.tango.meter)
        clock.sync(toBeat: 17.25)
        #expect(clock.beat == 17.25)
        clock.advance(seconds: 0.5, meter: Style.tango.meter)
        #expect(abs(clock.beat - 18.25) < 1e-9)
        clock.sync(toBeat: -2)
        #expect(clock.beat == 0)
    }

    @Test func neverRunsBackward() {
        var clock = PlaybackClock(tempoBPM: 120)
        clock.advance(seconds: -1, meter: Style.tango.meter)
        #expect(clock.beat == 0)
    }
}
