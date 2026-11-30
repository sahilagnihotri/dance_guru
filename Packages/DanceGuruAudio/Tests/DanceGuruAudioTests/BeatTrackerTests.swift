import Foundation
import Testing
@testable import DanceGuruAudio

enum TrackerHelpers {
    static func run(_ samples: [Float], pattern: RhythmPattern, sr: Double = 44100) -> BeatTracker {
        let t = BeatTracker(sampleRate: sr, pattern: pattern)
        var i = 0
        while i < samples.count {
            t.process(Array(samples[i..<min(samples.count, i + 4096)]))
            i += 4096
        }
        return t
    }

    /// Deterministic noise in -1...1.
    static func noise(count: Int, seed: UInt64) -> [Float] {
        var s = seed
        return (0..<count).map { _ in
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float(Int64(bitPattern: s) >> 11) / Float(1 << 52)
        }
    }
}

struct BeatTrackerTests {
    @Test func onsetPeakAlignsWithClickTime() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 8)
        var o = OnsetStrength(sampleRate: 44100)
        let env = o.process(r.samples)
        var offsets: [Double] = []
        for b in r.beatTimes {
            let c = Int((b * o.frameRate).rounded())
            var best = c - 5
            for i in (c - 5)...(c + 5) where env[i] > env[best] { best = i }
            offsets.append(o.time(ofFrame: best) - b)
        }
        // The flux peak sits at the frame centre, so BeatTracker.onsetDelay stays near zero.
        #expect(offsets.allSatisfy { abs($0 - BeatTracker.onsetDelay) < 0.01 })
    }

    @Test func tracksSynthTango() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 16)
        let t = TrackerHelpers.run(r.samples, pattern: .tango)
        let e = try! #require(t.estimate)
        let f = BeatEvaluation.fMeasure(estimated: e.beatTimes, reference: r.beatTimes)
        #expect(f >= 0.9)
        #expect(abs(e.bpm - 120) / 120 < 0.03)
    }

    @Test(arguments: [
        (RhythmPattern.tango, 100.0), (.tango, 140), (.milonga, 80), (.milonga, 120), (.vals, 140), (.vals, 200),
    ])
    func tracksTempoAcrossRange(pattern: RhythmPattern, bpm: Double) throws {
        let bars = Int((20.0 * bpm / 60) / Double(pattern.beatsPerBar)) + 1
        let r = RhythmSynth.render(pattern: pattern, bpm: bpm, bars: bars)
        let t = TrackerHelpers.run(r.samples, pattern: pattern)
        let e = try #require(t.estimate)
        let err = (e.bpm - bpm) / bpm
        let f = BeatEvaluation.fMeasure(estimated: e.beatTimes, reference: r.beatTimes)
        #expect(abs(err) < 0.03)
        #expect(f >= 0.9)
    }

    @Test func tracksNoisyDriftingTango() throws {
        // Tempo drifts 2 percent over 30 s (120 -> 122.4 BPM) with additive noise.
        var beats: [Double] = []
        var tm = RhythmSynth.leadIn
        while tm < 33 {
            beats.append(tm)
            let bpm = 120 * (1 + 0.02 * min(1, tm / 30))
            tm += 60 / bpm
        }
        let n = beats.count - beats.count % 4
        var r = RhythmSynth.render(pattern: .tango, beatTimes: Array(beats[0..<n]), sampleRate: 44100)
        let noise = TrackerHelpers.noise(count: r.samples.count, seed: 7)
        for i in 0..<r.samples.count { r.samples[i] += 0.05 * noise[i] }
        let t = TrackerHelpers.run(r.samples, pattern: .tango)
        let e = try #require(t.estimate)
        let f = BeatEvaluation.fMeasure(estimated: e.beatTimes, reference: r.beatTimes)
        #expect(f >= 0.9)
        #expect(abs(e.bpm - 122.4) / 122.4 < 0.03)
    }
}
