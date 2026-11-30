import Foundation
import Testing
@testable import DanceGuruAudio

struct OnsetStrengthTests {
    private func envelope(_ x: [Float], sr: Double, chunk: Int? = nil) -> (OnsetStrength, [Float]) {
        var o = OnsetStrength(sampleRate: sr)
        guard let chunk else { return (o, o.process(x)) }
        var out: [Float] = []
        var i = 0
        while i < x.count {
            out += o.process(Array(x[i..<min(x.count, i + chunk)]))
            i += chunk
        }
        return (o, out)
    }

    @Test func silenceHasNoOnsetEnergy() {
        let (_, env) = envelope([Float](repeating: 0, count: 44100), sr: 44100)
        #expect(env.max()! < 1e-6)
    }

    @Test func onsetsPeakAtClicks() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 4)
        let (o, env) = envelope(r.samples, sr: 44100)
        #expect(abs(Double(env.count) - Double(r.samples.count - o.frameSize) / Double(o.hop)) < 3)
        // For every beat, the largest onset value within +-40 ms (of frame centre) must be strong.
        let total = env.reduce(0, +)
        var near: Float = 0
        let window = Int(0.04 * o.frameRate)
        var mask = [Bool](repeating: false, count: env.count)
        for b in r.beatTimes {
            let centre = Int((b * o.frameRate).rounded())
            let lo = max(0, centre - window - 3), hi = min(env.count - 1, centre + window)
            var best = lo
            for i in lo...hi where env[i] > env[best] { best = i }
            #expect(env[best] > 0.2 * env.max()!)
            for i in lo...hi { mask[i] = true }
        }
        for (i, v) in env.enumerated() where mask[i] { near += v }
        #expect(near / total > 0.9)
    }

    @Test func chunkedProcessingMatchesWhole() {
        let r = RhythmSynth.render(pattern: .vals, bpm: 160, bars: 3)
        let (_, whole) = envelope(r.samples, sr: 44100)
        let (_, chunked) = envelope(r.samples, sr: 44100, chunk: 1000)
        #expect(whole.count == chunked.count)
        #expect(zip(whole, chunked).allSatisfy { abs($0 - $1) < 1e-4 })
    }

    @Test func offsetsAreNotOnsets() {
        // 0.3 s silence, 0.5 s tone with a 100 ms fade-out, 0.3 s silence. Onset at 0.3 s, fade 0.7 to 0.8 s.
        let sr = 44100.0
        var x = [Float](repeating: 0, count: Int(1.1 * sr))
        for i in Int(0.3 * sr)..<Int(0.8 * sr) { 
            let fade = min(1, Float(Int(0.8 * sr) - i) / Float(0.1 * sr))
            x[i] = 0.5 * fade * Float(sin(2 * Double.pi * 440 * Double(i) / sr))
        }
        let (o, env) = envelope(x, sr: sr)
        let onsetPeak = env[Int(0.25 * o.frameRate)..<Int(0.33 * o.frameRate)].max()!
        let offsetPeak = env[Int(0.65 * o.frameRate)..<Int(0.83 * o.frameRate)].max()!
        #expect(onsetPeak > 1)
        #expect(offsetPeak < 0.02 * onsetPeak)
    }
}
