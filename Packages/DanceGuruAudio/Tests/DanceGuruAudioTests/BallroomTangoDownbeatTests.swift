import Foundation
import Testing
@testable import DanceGuruAudio

/// A ballroom tango arrangement built from published descriptions of the music, not from the
/// tracker's accent template. Nothing here reads `BeatTracker.accentTemplate`, and every layer has
/// equal loudness on every hit it plays: the bar's accent shape comes only from which layers sound on
/// which beat. Sources (see agent-notes/beat-audio.md):
/// - Ballroom tango is written in 2/4 and counted in 4/4, so one danced bar is two written bars
///   (ballroompages.com, Tango music). Quicks 1 and 3 are the written downbeats.
/// - March accompaniment is "oom-pah": bass on the written downbeat, chord on the offbeat
///   (Wikipedia, Oom-pah). Some arrangements play a marcato chord on all four beats (soundbrenner.com).
/// - Jalousie and similar continental tangos carry a habanera ("milonga") bass: onsets at 0, 0.75, 1
///   and 1.5 of each 2/4 bar (Wikipedia, Tango music; soundbrenner.com).
/// - Phrases and harmony changes start on the first of each pair of written bars (hypermeter), so a
///   melody note opens each danced bar.
enum BallroomArrangement {
    enum Bass { case oomPah, habanera }

    struct Fixture {
        var samples: [Float]
        var beatTimes: [Double]
        var downbeatTimes: [Double]
    }

    static func render(bpm: Double, bars: Int, bass: Bass, chordsOnEveryBeat: Bool, sampleRate sr: Double = 44100) -> Fixture {
        let q = 60 / bpm
        let lead = 0.5
        var beats: [Double] = []
        var downs: [Double] = []
        // (time, frequencies, amplitude, decay seconds)
        var notes: [(Double, [Double], Double, Double)] = []
        // Small fixed timing spread, as a band plays, so the grid is not sample exact.
        let jitter = [0.0, 0.006, -0.004, 0.008, -0.007, 0.003, -0.002, 0.005]
        for b in 0..<bars {
            for k in 0..<4 {
                let i = b * 4 + k
                let t = lead + Double(i) * q + jitter[i % jitter.count]
                beats.append(t)
                if k == 0 { downs.append(t) }
                // Staccato chord, A minor triad.
                let chordBeat = chordsOnEveryBeat || k == 1 || k == 3
                if chordBeat { notes.append((t, [220, 261.6, 329.6], 0.35, 0.006)) }
                switch bass {
                case .oomPah:
                    if k == 0 || k == 2 { notes.append((t, [82.4, 164.8], 0.6, 0.04)) }
                case .habanera:
                    if k == 0 || k == 2 {
                        for off in [0.0, 0.75, 1.0, 1.5] {
                            notes.append((t + off * q, [82.4, 164.8], 0.6, 0.04))
                        }
                    }
                }
                // Melody note opening the phrase on the danced downbeat.
                if k == 0 { notes.append((t, [659.3, 880], 0.35, 0.15)) }
            }
        }
        let total = (beats.last ?? 0) + 1
        var out = [Float](repeating: 0, count: Int(total * sr))
        let len = Int(0.4 * sr)
        for (t, freqs, amp, decay) in notes {
            let start = Int((t * sr).rounded())
            for k in 0..<len where start + k < out.count {
                let tt = Double(k) / sr
                let env = exp(-tt / decay) * min(1, tt / 0.002)
                var v = 0.0
                for f in freqs { v += sin(2 * .pi * f * tt) }
                out[start + k] += Float(amp * env * v / Double(freqs.count))
            }
        }
        let noise = TrackerHelpers.noise(count: out.count, seed: 31)
        for i in 0..<out.count { out[i] += 0.01 * noise[i] }
        return Fixture(samples: out, beatTimes: beats, downbeatTimes: downs)
    }

    /// Mean onset strength (peak within 30 ms) at each bar position, normalised to the largest.
    static func measuredAccents(_ f: Fixture, sampleRate sr: Double = 44100) -> [Double] {
        var o = OnsetStrength(sampleRate: sr)
        let env = o.process(f.samples)
        var sum = [Double](repeating: 0, count: 4), n = [Double](repeating: 0, count: 4)
        for (i, b) in f.beatTimes.enumerated() {
            let c = Int(((b - Double(o.frameSize) / 2 / sr) * o.frameRate).rounded())
            guard c - 3 >= 0, c + 3 < env.count else { continue }
            sum[i % 4] += Double(env[(c - 3)...(c + 3)].max()!)
            n[i % 4] += 1
        }
        let m = (0..<4).map { sum[$0] / max(1, n[$0]) }
        let top = m.max() ?? 1
        return m.map { $0 / top }
    }
}

struct BallroomTangoDownbeatTests {
    static let variants: [(BallroomArrangement.Bass, Bool)] = [(.oomPah, false), (.oomPah, true), (.habanera, true)]

    /// The fixture's own accent shape, measured from the audio, is a ballroom bar: beat 1 loudest.
    @Test(arguments: [0, 1, 2])
    func fixtureMeasuresAsABallroomBar(variant: Int) {
        let (bass, every) = Self.variants[variant]
        let f = BallroomArrangement.render(bpm: 128, bars: 16, bass: bass, chordsOnEveryBeat: every)
        let a = BallroomArrangement.measuredAccents(f)
        print("ballroom fixture \(bass) chordsOnEveryBeat=\(every) measured accents:", a.map { (($0 * 100).rounded()) / 100 })
        #expect(a[0] == 1, "beat 1 strongest: \(a)")
    }

    /// DG-92: the tracker finds the danced downbeat on the sourced arrangement at the bottom, middle
    /// and top of the WDSF range, and a copy shifted by one, two or three beats does not pull it onto
    /// the wrong beat of the bar (two beats is the 1 versus 3 confusion).
    @Test(arguments: [
        (0, 128.0, 0), (0, 128, 1), (0, 128, 2), (0, 128, 3), (0, 124, 2), (0, 132, 1),
        (1, 128, 0), (1, 128, 1), (1, 128, 2), (1, 128, 3), (1, 124, 3), (1, 132, 2),
        (2, 128, 0), (2, 128, 1), (2, 128, 2), (2, 128, 3), (2, 124, 1), (2, 132, 2),
    ])
    func findsBallroomDownbeatOnSourcedArrangement(variant: Int, bpm: Double, skip: Int) throws {
        let (bass, every) = Self.variants[variant]
        let sr = 44100.0
        let f = BallroomArrangement.render(bpm: bpm, bars: Int(24 * bpm / 60 / 4) + 2, bass: bass, chordsOnEveryBeat: every)
        let cut = skip == 0 ? 0 : Int((f.beatTimes[skip] - 0.3) * sr)
        let shift = Double(cut) / sr
        let reference = f.downbeatTimes.map { $0 - shift }.filter { $0 > 0 }
        let t = TrackerHelpers.run(Array(f.samples[cut...]), pattern: .ballroomTango)
        let e = try #require(t.estimate)
        #expect(abs(e.bpm - bpm) / bpm < 0.03, "tempo \(e.bpm)")
        let fm = BeatEvaluation.fMeasure(estimated: e.downbeatTimes, reference: reference)
        #expect(fm >= 0.9, "downbeat F \(fm) for \(bass) every=\(every) bpm \(bpm) skip \(skip)")
    }
}
