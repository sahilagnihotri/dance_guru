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

struct DownbeatAndConfidenceTests {
    /// `skip` beats are cut from the start so the stream begins mid-bar.
    @Test(arguments: [
        (RhythmPattern.tango, 120.0, 0), (.tango, 100, 1), (.tango, 120, 2), (.tango, 100, 3),
        (.milonga, 100, 0), (.milonga, 80, 1),
        (.vals, 165, 0), (.vals, 200, 1), (.vals, 165, 2),
    ])
    func findsDownbeatOnSynth(pattern: RhythmPattern, bpm: Double, skip: Int) throws {
        let sr = 44100.0
        let bars = Int((24.0 * bpm / 60) / Double(pattern.beatsPerBar)) + 2
        let r = RhythmSynth.render(pattern: pattern, bpm: bpm, bars: bars)
        let cut = skip == 0 ? 0 : Int((r.beatTimes[skip] - 0.3) * sr)
        let shift = Double(cut) / sr
        let samples = Array(r.samples[cut...])
        let reference = r.downbeatTimes.map { $0 - shift }.filter { $0 > 0 }
        let t = TrackerHelpers.run(samples, pattern: pattern)
        let e = try #require(t.estimate)
        let f = BeatEvaluation.fMeasure(estimated: e.downbeatTimes, reference: reference)
        #expect(f >= 0.9)
    }

    /// Feeds music then silence, returns (seconds of audio fed, confidence) after each chunk.
    private func confidenceTrace(music: [Float], silenceSeconds: Double, pattern: RhythmPattern) -> [(Double, Double)] {
        let sr = 44100.0
        let all = music + [Float](repeating: 0, count: Int(silenceSeconds * sr))
        let t = BeatTracker(sampleRate: sr, pattern: pattern)
        var trace: [(Double, Double)] = []
        var i = 0
        while i < all.count {
            let end = min(all.count, i + 4096)
            t.process(Array(all[i..<end]))
            trace.append((Double(end) / sr, t.estimate?.confidence ?? 0))
            i = end
        }
        return trace
    }

    @Test func reportsLowConfidenceOnSilence() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 8)
        let silenceStart = r.beatTimes.last! + 0.1
        let music = Array(r.samples[0..<Int(silenceStart * 44100)])
        let trace = confidenceTrace(music: music, silenceSeconds: 5, pattern: .tango)
        let before = try #require(trace.last { $0.0 <= silenceStart }).1
        #expect(before > 0.6)
        let firstLow = try #require(trace.first { $0.0 > silenceStart && $0.1 < 0.3 })
        #expect(firstLow.0 - silenceStart <= 2.0)
        // And it stays low while the silence continues.
        #expect(trace.filter { $0.0 > firstLow.0 }.allSatisfy { $0.1 < 0.3 })
    }

    @Test func silenceFromTheStartNeverReportsConfidence() {
        let t = BeatTracker(sampleRate: 44100, pattern: .tango)
        t.process([Float](repeating: 0, count: 44100 * 6))
        #expect((t.estimate?.confidence ?? 0) < 0.3)
    }

    @Test func steadyNoiseHasLowConfidence() {
        let t = BeatTracker(sampleRate: 44100, pattern: .tango)
        t.process(TrackerHelpers.noise(count: 44100 * 10, seed: 11).map { 0.3 * $0 })
        #expect((t.estimate?.confidence ?? 0) < 0.3)
    }

    @Test func confidentOnCleanMusic() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 8)
        let e = try #require(TrackerHelpers.run(r.samples, pattern: .tango).estimate)
        #expect(e.confidence > 0.7)
    }

    @Test(arguments: [160.0, 170, 180])
    func neverSilentlyReportsWrongTempoOutsidePatternRange(bpm: Double) throws {
        // Tango range is 100...140. Above it the tracker may find the true tempo or a half tempo,
        // but a half tempo must come with low confidence ("not sure").
        let r = RhythmSynth.render(pattern: .tango, bpm: bpm, bars: 12)
        let e = try #require(TrackerHelpers.run(r.samples, pattern: .tango).estimate)
        let correct = abs(e.bpm - bpm) / bpm < 0.03
        #expect(correct || e.confidence < 0.3)
        // Out of range tempos are never reported with the confidence of a clean in-range signal.
        #expect(e.confidence <= 0.35)
    }
}
