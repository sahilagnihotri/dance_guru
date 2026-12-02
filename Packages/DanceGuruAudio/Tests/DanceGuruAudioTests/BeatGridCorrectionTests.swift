import Foundation
import Testing
@testable import DanceGuruAudio

struct BeatGridCorrectionTests {
    /// One minute of synth tango at 120 BPM, analysed by the real tracker: the grid to be corrected.
    /// `truth` is what the synth actually placed, so the tests compare against the music, not the tracker.
    static let truth: RenderedRhythm = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 30)
    static let grid: BeatGrid = SongAnalysis.beatGrid(samples: truth.samples, sampleRate: 44100, pattern: .tango)

    /// Distance from `t` to the nearest time in a sorted list.
    static func miss(_ t: Double, _ times: [Double]) -> Double { times.map { abs($0 - t) }.min() ?? .infinity }

    /// Eight taps on the real beats, starting at the beat nearest 20 s, `offset` seconds late.
    static func taps(offset: Double, every step: Int = 1) -> [Double] {
        let i = truth.beatTimes.firstIndex { $0 >= 20 }!
        return (0..<8).map { truth.beatTimes[i + $0 * step] + offset + [0.01, -0.012, 0.008, -0.01, 0.012, -0.006, 0.009, -0.011][$0] }
    }

    @Test func theFixtureGridIsRightBeforeCorrecting() {
        // The tracker finds this synth well (SongAnalysisTests); the correction tests build on that.
        #expect(Self.grid.isUsable)
        #expect(Self.miss(20.0, Self.grid.beatTimes) < 0.03)
    }

    /// The dancer taps 0.2 s after every real beat (a lag, or the grid is off): the grid moves 0.2 s.
    @Test func tappingLateShiftsTheWholeGrid() throws {
        let fixed = try BeatGridCorrection.corrected(Self.grid, taps: Self.taps(offset: 0.2), beatsPerBar: 4)
        #expect(abs(fixed.bpm - 120) < 1.5, "tempo kept, \(fixed.bpm)")
        let wanted = Self.truth.beatTimes.map { $0 + 0.2 }
        for b in fixed.beatTimes where b > 2 && b < 56 {
            #expect(Self.miss(b, wanted) < 0.04, "beat at \(b) is \(Self.miss(b, wanted)) from the tapped line")
        }
        #expect(fixed.beatTimes.count >= Self.grid.beatTimes.count - 3, "no beats lost")
        // Bar lines keep their place in the beats: still every fourth beat.
        #expect(Self.miss(Self.truth.downbeatTimes[5] + 0.2, fixed.downbeatTimes) < 0.04)
        #expect(fixed.downbeatTimes.count >= Self.grid.downbeatTimes.count - 1)
        #expect(fixed.durationSeconds == Self.grid.durationSeconds)
        #expect(fixed.isUsable)
    }

    /// Taps a little faster than the tracker's tempo rescale the grid; one point of the grid stays put.
    @Test func tappingFasterRescalesTheGrid() throws {
        let period = 60.0 / 126
        let taps = (0..<10).map { 20 + Double($0) * period + [0.01, -0.01, 0.005, -0.008, 0.01, 0.0, -0.01, 0.006, -0.005, 0.01][$0] }
        let fixed = try BeatGridCorrection.corrected(Self.grid, taps: taps, beatsPerBar: 4)
        #expect(abs(fixed.bpm - 126) < 1.0, "tempo from the taps, \(fixed.bpm)")
        let line = (0..<400).map { 20 + Double($0 - 100) * period }
        for b in fixed.beatTimes {
            #expect(Self.miss(b, line) < 0.04, "beat at \(b) is off the 126 BPM line by \(Self.miss(b, line))")
        }
        let gaps = zip(fixed.beatTimes.dropFirst(), fixed.beatTimes).map { $0 - $1 }
        #expect(gaps.allSatisfy { abs($0 - period) < 0.01 }, "beats now \(period) s apart, not the tracker's 0.5 s")
        // The grid is shorter than the song now; past its last beat the count carries on at the new tempo.
        let last = try #require(fixed.beatTimes.last)
        let ahead = try #require(fixed.beat(atSeconds: last + 10 * period)) - (try #require(fixed.beat(atSeconds: last)))
        #expect(abs(ahead - 10) < 0.01)
    }

    /// The tracker chose double time (beats every 0.25 s) but the dancer taps the real beat, 0.5 s: laid again.
    @Test func tappingAtHalfTheTrackersTempoLaysANewGrid() throws {
        var doubled = Self.grid
        doubled.bpm = 240
        doubled.beatTimes = Self.grid.beatTimes.flatMap { [$0 - 0.25, $0] }.filter { $0 >= 0 }
        doubled.downbeatTimes = stride(from: 0.0, to: 60, by: 1.0).map { $0 }
        let fixed = try BeatGridCorrection.corrected(doubled, taps: Self.taps(offset: 0), beatsPerBar: 4)
        #expect(abs(fixed.bpm - 120) < 1.5)
        let gaps = zip(fixed.beatTimes.dropFirst(), fixed.beatTimes).map { $0 - $1 }
        #expect(gaps.allSatisfy { abs($0 - 0.5) < 0.01 }, "regular 0.5 s beats")
        // The tracker's half-second beats were measured over the whole song, so they stay close to the music
        // all along; a line from eight taps alone would drift by 0.05 s or more by the end.
        for b in fixed.beatTimes where b < 59 { #expect(Self.miss(b, Self.truth.beatTimes) < 0.03, "beat \(b)") }
        // Bar lines every fourth beat, on the old first bar line's phase (0 s, which is a beat of the line).
        let bars = zip(fixed.downbeatTimes.dropFirst(), fixed.downbeatTimes).map { $0 - $1 }
        #expect(bars.allSatisfy { abs($0 - 2.0) < 0.01 }, "bar every 2 s")
    }

    /// 80 BPM against a tracker's 120 is no simple multiple: the taps alone define the grid.
    @Test func aTempoUnrelatedToTheTrackersIsLaidFromTheTaps() throws {
        let taps = (0..<8).map { 20 + Double($0) * 0.75 }
        let fixed = try BeatGridCorrection.corrected(Self.grid, taps: taps, beatsPerBar: 4)
        #expect(abs(fixed.bpm - 80) < 0.001)
        for b in fixed.beatTimes { #expect(abs((b - 20) / 0.75 - ((b - 20) / 0.75).rounded()) < 1e-6, "beat \(b)") }
        #expect(fixed.beatTimes.first! < 0.75 && fixed.beatTimes.last! > 59 - 0.75, "covers the song")
        #expect(fixed.downbeatTimes.count * 4 >= fixed.beatTimes.count - 4 && fixed.downbeatTimes.count * 4 <= fixed.beatTimes.count + 4)
    }

    @Test func aMilongaBarIsTwoBeats() throws {
        var doubled = Self.grid
        doubled.bpm = 240
        doubled.beatTimes = stride(from: 0.0, to: 60, by: 0.25).map { $0 }
        let fixed = try BeatGridCorrection.corrected(doubled, taps: Self.taps(offset: 0), beatsPerBar: 2)
        let bars = zip(fixed.downbeatTimes.dropFirst(), fixed.downbeatTimes).map { $0 - $1 }
        #expect(bars.allSatisfy { abs($0 - 1.0) < 0.01 })
    }

    @Test func aSongWithNoBeatFoundGetsOneFromTheTaps() throws {
        let fixed = try BeatGridCorrection.corrected(.empty(durationSeconds: 60), taps: Self.taps(offset: 0), beatsPerBar: 4)
        #expect(fixed.isUsable, "\(fixed.beatTimes.count) beats, confidence \(fixed.confidence)")
        #expect(abs(fixed.bpm - 120) < 1.5)
        #expect(fixed.durationSeconds == 60)
        #expect(!fixed.downbeatTimes.isEmpty)
    }

    @Test func refusesWhatIsNotABeat() {
        let t = Self.taps(offset: 0)
        #expect(throws: BeatGridCorrection.Problem.tooFewTaps) {
            try BeatGridCorrection.corrected(Self.grid, taps: Array(t.prefix(3)), beatsPerBar: 4)
        }
        // Gaps of 0.45, 0.75, 0.25, 0.85, 0.05 s are not one steady beat.
        let wild = [20.0, 20.45, 21.2, 21.45, 22.3, 22.35]
        #expect(throws: BeatGridCorrection.Problem.uneven) {
            try BeatGridCorrection.corrected(Self.grid, taps: wild, beatsPerBar: 4)
        }
        // 3 s between taps is slower than 30 BPM; 0.1 s is faster than 300.
        #expect(throws: BeatGridCorrection.Problem.impossibleTempo) {
            try BeatGridCorrection.corrected(Self.grid, taps: [0, 3, 6, 9, 12], beatsPerBar: 4)
        }
        #expect(throws: BeatGridCorrection.Problem.impossibleTempo) {
            try BeatGridCorrection.corrected(Self.grid, taps: [1, 1.1, 1.2, 1.3, 1.4], beatsPerBar: 4)
        }
    }

    @Test func aMissedTapDoesNotShiftTheBeatNumbers() throws {
        var t = Self.taps(offset: 0.2)
        t.remove(at: 3)   // the dancer skipped one beat: one gap is twice as long
        let fixed = try BeatGridCorrection.corrected(Self.grid, taps: t, beatsPerBar: 4)
        #expect(abs(fixed.bpm - 120) < 1.5, "tempo \(fixed.bpm)")
        #expect(Self.miss(21.0 + 0.2, fixed.beatTimes) < 0.04)
    }
}
