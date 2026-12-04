import Foundation
import Testing
@testable import DanceGuruAudio

/// DG-124: the harmonic change vote in the ballroom tango bar phase. The synth below makes the
/// accent and bass vote point at the wrong beat on purpose (beat 3 is the loudest), and only the
/// chords say where the bar starts (they change on beat 1), so the test shows the harmonic vote
/// deciding, not merely agreeing.
struct HarmonicDownbeatTests {
    /// A chord pulse on every beat; the chord changes at each bar start. Loudness per beat of the bar is
    /// `levels`. The audio opens on beat 3 of a bar so the first tracked beat is not a downbeat.
    static func render(bpm: Double = 120, bars: Int = 16, levels: [Double] = [0.8, 0.6, 1.0, 0.6],
                       sampleRate sr: Double = 44100) -> (samples: [Float], downbeats: [Double], thirds: [Double]) {
        let q = 60 / bpm
        let chords: [[Double]] = [
            [220, 261.6, 329.6],   // A minor
            [293.7, 349.2, 440],   // D minor
            [329.6, 415.3, 493.9], // E major
            [349.2, 440, 523.3],   // F major
        ]
        var notes: [(t: Double, f: [Double], a: Double)] = []
        var downs: [Double] = [], thirds: [Double] = []
        let lead = 0.3
        for i in 2..<(bars * 4) {
            let k = i % 4, bar = i / 4
            let t = lead + Double(i - 2) * q
            if k == 0 { downs.append(t) }
            if k == 2 { thirds.append(t) }
            notes.append((t, chords[bar % chords.count], levels[k]))
        }
        let total = (notes.last?.t ?? 0) + 1
        var out = [Float](repeating: 0, count: Int(total * sr))
        let len = Int(0.45 * sr)
        for n in notes {
            let s0 = Int(n.t * sr)
            for j in 0..<len where s0 + j < out.count {
                let tt = Double(j) / sr
                var v = 0.0
                for f in n.f { v += sin(2 * .pi * f * tt) }
                out[s0 + j] += Float(n.a * 0.2 * v * exp(-tt / 0.12))
            }
        }
        return (out, downs, thirds)
    }

    /// Counts of the tracker's downbeats from 12 s on that sit within 70 ms of a true bar start and of a beat 3.
    static func hits(harmonicWeight: Double?) -> (onOne: Int, onThree: Int) {
        let (x, downs, thirds) = render()
        let t = BeatTracker(sampleRate: 44100, pattern: .ballroomTango,
                            accents: BeatTracker.rawAccents(.ballroomTango), harmonicWeight: harmonicWeight)
        var i = 0
        while i < x.count {
            t.process(Array(x[i..<min(x.count, i + 4096)]))
            i += 4096
        }
        let est = t.estimate?.downbeatTimes.filter { $0 >= 12 } ?? []
        func near(_ ref: [Double]) -> Int { est.filter { d in ref.contains { abs($0 - d) <= 0.07 } }.count }
        return (near(downs), near(thirds))
    }

    @Test func chordChangesOverruleALouderBeatThree() {
        let h = Self.hits(harmonicWeight: nil)
        #expect(h.onOne >= 4, "downbeats on beat 1: \(h.onOne)")
        #expect(h.onThree == 0, "downbeats on beat 3: \(h.onThree)")
    }

    /// Control: without the harmonic vote the louder beat 3 wins, so the test above is not passing on
    /// the accent and bass vote.
    @Test func withoutHarmonicVoteTheLouderBeatThreeWins() {
        let h = Self.hits(harmonicWeight: 0)
        #expect(h.onThree >= 4, "downbeats on beat 3: \(h.onThree)")
        #expect(h.onOne == 0, "downbeats on beat 1: \(h.onOne)")
    }

    @Test func chromaChangeIsZeroForTheSameProfileAndLargeForAnother() {
        let a: [Float] = [3, 0, 0, 0, 2, 0, 0, 2.5, 0, 0, 0, 0]
        #expect(Chroma.change(a, a) < 1e-6)
        #expect(Chroma.change(a, a.map { $0 * 2 }) < 1e-6)
        let b: [Float] = [0, 0, 2, 0, 0, 3, 0, 0, 0, 2.5, 0, 0]
        #expect(Chroma.change(a, b) > 1)
    }

    /// The chroma of a pure A (440 Hz) lands on pitch class 0 (A, counted from 440 Hz).
    @Test func chromaOfAnAPeaksOnItsPitchClass() {
        let sr = 44100.0
        var c = Chroma(sampleRate: sr, hop: 441)
        let x = (0..<Int(sr)).map { Float(sin(2 * .pi * 440 * Double($0) / sr)) }
        let frames = c.process(x)
        #expect(!frames.isEmpty)
        let mean = (0..<12).map { i in frames.map { $0[i] }.reduce(0, +) / Float(frames.count) }
        #expect(mean.indices.max { mean[$0] < mean[$1] } == 0)
    }
}
