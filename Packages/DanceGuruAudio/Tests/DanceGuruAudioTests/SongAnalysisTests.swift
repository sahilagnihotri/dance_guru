import Foundation
import Testing
@testable import DanceGuruAudio

struct SongAnalysisTests {
    /// A whole minute of synth tango: the grid covers the song from its first beat to its last.
    @Test func findsEveryBeatOfAWholeSong() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 30)   // 60 s of beats
        let g = SongAnalysis.beatGrid(samples: r.samples, sampleRate: 44100, pattern: .tango)
        #expect(abs(g.bpm - 120) / 120 < 0.01)
        let f = BeatEvaluation.fMeasure(estimated: g.beatTimes, reference: r.beatTimes)
        #expect(f >= 0.9, "F \(f)")
        #expect(try #require(g.beatTimes.first) < 1, "the grid starts at the song's start, not its last window")
        #expect(try #require(g.beatTimes.last) > 58)
        #expect(g.isUsable, "confidence \(g.confidence)")
        #expect(abs(g.durationSeconds - Double(r.samples.count) / 44100) < 0.001)
        // Bars: the downbeats are the synth's downbeats.
        let df = BeatEvaluation.fMeasure(estimated: g.downbeatTimes, reference: r.downbeatTimes)
        #expect(df >= 0.9, "downbeat F \(df)")
    }

    @Test(arguments: [(RhythmPattern.milonga, 90.0), (.vals, 160)])
    func findsOtherStyles(pattern: RhythmPattern, bpm: Double) throws {
        let bars = Int(40 * bpm / 60) / pattern.beatsPerBar
        let r = RhythmSynth.render(pattern: pattern, bpm: bpm, bars: bars)
        let g = SongAnalysis.beatGrid(samples: r.samples, sampleRate: 44100, pattern: pattern)
        #expect(abs(g.bpm - bpm) / bpm < 0.01, "bpm \(g.bpm)")
        let f = BeatEvaluation.fMeasure(estimated: g.beatTimes, reference: r.beatTimes)
        #expect(f >= 0.9, "F \(f)")
        #expect(g.isUsable)
    }

    /// A recording usually ends with the dancer walking to the phone after the music stopped.
    @Test func trailingSilenceKeepsTheSongUsable() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 10)
        let samples = r.samples + [Float](repeating: 0, count: 44100 * 4)
        let g = SongAnalysis.beatGrid(samples: samples, sampleRate: 44100, pattern: .tango)
        #expect(g.isUsable, "confidence \(g.confidence)")
    }

    @Test func silenceIsNotASong() {
        let g = SongAnalysis.beatGrid(samples: [Float](repeating: 0, count: 44100 * 20), sampleRate: 44100, pattern: .tango)
        #expect(!g.isUsable)
        #expect(g.beatTimes.isEmpty || g.confidence < 0.3)
        #expect(abs(g.durationSeconds - 20) < 0.001)
    }

    @Test func noiseIsNotASong() {
        let n = TrackerHelpers.noise(count: 44100 * 20, seed: 11).map { $0 * 0.3 }
        let g = SongAnalysis.beatGrid(samples: n, sampleRate: 44100, pattern: .tango)
        #expect(!g.isUsable, "confidence \(g.confidence), \(g.beatTimes.count) beats")
    }

    @Test func tooShortGivesAnEmptyGrid() {
        let g = SongAnalysis.beatGrid(samples: [Float](repeating: 0.1, count: 1000), sampleRate: 44100, pattern: .tango)
        #expect(g.beatTimes.isEmpty)
        #expect(!g.isUsable)
    }

    /// Measured, not a pass or fail on debug builds: a four minute song in a release build must take under 10 s.
    @Test func aFourMinuteSongIsQuick() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 120)   // 240 s
        let clock = ContinuousClock()
        var g: BeatGrid?
        let elapsed = clock.measure {
            g = SongAnalysis.beatGrid(samples: r.samples, sampleRate: 44100, pattern: .tango)
        }
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        print("SongAnalysis: 240 s of audio analysed in \(seconds) s")
        #expect(g?.isUsable == true)
        #if !DEBUG
        #expect(seconds < 10)
        #endif
    }
}
