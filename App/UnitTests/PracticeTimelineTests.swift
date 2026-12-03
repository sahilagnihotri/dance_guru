import Testing
import DanceGuruAudio
import DanceGuruKit
import Foundation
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
        #expect(Style.allCases.map(PracticeTimeline.pattern(for:)) == [.tango, .milonga, .vals, .ballroomTango])
    }

    /// A played tango slows into its last bars: the beats are not evenly spaced, so the figures must
    /// follow the grid, not an average tempo.
    private let rubato = BeatGrid(bpm: 110, beatTimes: [1.0, 1.5, 2.0, 2.6, 3.2, 3.8, 4.3, 4.8, 5.3, 5.8],
                                  downbeatTimes: [1.0, 3.2], confidence: 0.8, durationSeconds: 7)

    @Test func aSongFollowsItsOwnBeatsNotAnAverageTempo() throws {
        #expect(PracticeTimeline.songBeat(seconds: 1.0, grid: rubato) == 0, "beat 0 on the first bar line")
        #expect(PracticeTimeline.songBeat(seconds: 2.6, grid: rubato) == 3, "the slower fourth beat lands on time")
        let between = try #require(PracticeTimeline.songBeat(seconds: 2.3, grid: rubato))
        #expect(abs(between - 2.5) < 1e-9, "halfway between two beats: \(between)")
        let early = try #require(PracticeTimeline.songBeat(seconds: 0.5, grid: rubato))
        #expect(abs(early - -0.5 * 110 / 60) < 1e-9, "before the first beat the figures wait")
        #expect(PracticeTimeline.sequenceBeat(musicBeat: early, duration: 64) == 0)
    }

    @Test func aSongWithoutABeatOrPastItsEndGivesNoBeat() {
        #expect(PracticeTimeline.songBeat(seconds: 2, grid: .empty(durationSeconds: 7)) == nil)
        #expect(PracticeTimeline.songBeat(seconds: 7.5, grid: rubato) == nil, "the song has ended")
        #expect(PracticeTimeline.songBeat(seconds: 6.5, grid: rubato) != nil, "the tail after the last beat still counts")
    }

    @Test func aSongShowsItsTitle() {
        let id = UUID()
        let phase = PracticePhase(source: .song(id), session: .listening, songTitle: "Test Tango")
        #expect(phase == .song(title: "Test Tango"), "a song never waits for the tracker")
        #expect(phase.status == "Dancing to Test Tango")
    }

    /// DG-90: a style with a competition range starts inside it; the others keep their typical tempo.
    @Test func builtInTempoStartsInsideTheStylesRange() {
        #expect(PracticeTempo.initial(typical: 120, range: 124...132) == 124)
        #expect(PracticeTempo.initial(typical: 140, range: 124...132) == 132)
        #expect(PracticeTempo.initial(typical: 128, range: 124...132) == 128)
        #expect(PracticeTempo.initial(typical: 100, range: nil) == 100)
        #expect(PracticeTempo.initial(typical: 300, range: nil) == 200, "always inside the stepper's bounds")
        #expect(PracticeTempo.initial(.ballroomTango) == 128)
        for style in Style.allCases {
            let bpm = PracticeTempo.initial(style)
            if let range = style.tempoRangeBPM { #expect(range.contains(bpm), "\(style)") }
            else { #expect(bpm == LearnSession.defaultTempo(style), "\(style)") }
        }
    }

    /// DG-90: the stepper still allows slower practice than the competition range, with a hint saying so.
    @Test func tempoHintNamesTheCompetitionRange() {
        #expect(PracticeTempo.bounds == 60...200)
        #expect(PracticeTempo.clamp(100) == 100, "slower than ballroom's range is allowed")
        #expect(PracticeTempo.clamp(20) == 60 && PracticeTempo.clamp(500) == 200)
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 128) == "Competition tempo, 124 to 132 BPM")
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 100) == "Slower than competition tempo, 124 to 132 BPM")
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 140) == "Faster than competition tempo, 124 to 132 BPM")
        // The range's own ends are competition tempo; one BPM past either end is not.
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 124) == "Competition tempo, 124 to 132 BPM", "lower end")
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 132) == "Competition tempo, 124 to 132 BPM", "upper end")
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 123) == "Slower than competition tempo, 124 to 132 BPM")
        #expect(PracticeTempo.hint(.ballroomTango, bpm: 133) == "Faster than competition tempo, 124 to 132 BPM")
        for style in [Style.tango, .milonga, .vals] { #expect(PracticeTempo.hint(style, bpm: 120) == nil) }
    }
}
