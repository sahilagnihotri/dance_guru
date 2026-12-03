import Foundation

public struct RenderedRhythm: Equatable, Sendable {
    public var samples: [Float]
    /// Times in seconds of every beat (quarter-note pulse the app counts).
    public var beatTimes: [Double]
    public var downbeatTimes: [Double]

    public init(samples: [Float], beatTimes: [Double], downbeatTimes: [Double]) {
        self.samples = samples
        self.beatTimes = beatTimes
        self.downbeatTimes = downbeatTimes
    }
}

public enum RhythmSynth {
    /// Time of the first beat, leaving a short lead-in of silence.
    public static let leadIn = 0.5

    /// Tango: marcato in four, beats 1 and 3 accented (3 slightly less than 1). Milonga: habanera in two.
    /// Vals: accented 1, light 2 and 3.
    public static func render(pattern: RhythmPattern, bpm: Double, bars: Int, sampleRate: Double = 44100) -> RenderedRhythm {
        let beatLen = 60.0 / bpm
        let count = max(0, bars) * pattern.beatsPerBar
        let beats = (0..<count).map { leadIn + Double($0) * beatLen }
        return render(pattern: pattern, beatTimes: beats, sampleRate: sampleRate)
    }

    /// A seamless loop for the built-in rhythm: beat 0 at sample 0, no lead-in, and exactly `bars` bars long,
    /// so the buffer can repeat with every beat in place. Beat times cover one pass.
    public static func renderLoop(pattern: RhythmPattern, bpm: Double, bars: Int, sampleRate: Double = 44100) -> RenderedRhythm {
        let beatLen = 60.0 / bpm
        let count = max(1, bars) * pattern.beatsPerBar
        let beats = (0..<count).map { Double($0) * beatLen }
        var r = render(pattern: pattern, beatTimes: beats, sampleRate: sampleRate)
        let length = Int((Double(count) * beatLen * sampleRate).rounded())
        r.samples = Array(r.samples.prefix(length)) + [Float](repeating: 0, count: max(0, length - r.samples.count))
        return r
    }

    /// Renders the pattern on an arbitrary (possibly drifting) beat grid.
    static func render(pattern: RhythmPattern, beatTimes beats: [Double], sampleRate: Double) -> RenderedRhythm {
        let bar = pattern.beatsPerBar
        var downbeats: [Double] = []
        var hits: [(time: Double, amp: Double, freq: Double, decay: Double)] = []
        let ring = 0.018
        for (i, t) in beats.enumerated() {
            let pos = i % bar
            if pos == 0 { downbeats.append(t) }
            let beatLen = i + 1 < beats.count ? beats[i + 1] - t : (i > 0 ? t - beats[i - 1] : 0.5)
            switch pattern {
            case .tango:
                hits.append((t, [1.0, 0.5, 0.75, 0.5][pos], pos == 0 || pos == 2 ? 180 : 320, ring))
            case .ballroomTango:
                // Staccato: every quick a short, dry hit that dies away in under a third of the usual time,
                // with the bar's two slows (beats 1 and 3) marked, as a ballroom tango band plays them.
                hits.append((t, [1.0, 0.55, 0.8, 0.55][pos], pos == 0 || pos == 2 ? 200 : 400, 0.005))
            case .vals:
                hits.append((t, pos == 0 ? 1.0 : 0.4, pos == 0 ? 180 : 360, ring))
            case .milonga:
                // Habanera: dotted eighth, sixteenth, eighth, eighth. Onsets at 0, 0.75, 1, 1.5 beats.
                if pos == 0 {
                    hits.append((t, 1.0, 180, ring))
                    hits.append((t + 0.75 * beatLen, 0.45, 320, ring))
                } else {
                    hits.append((t, 0.6, 220, ring))
                    hits.append((t + 0.5 * beatLen, 0.5, 320, ring))
                }
            }
        }
        let total = (beats.last ?? 0) + 60.0 / 100.0 + 0.5
        var out = [Float](repeating: 0, count: Int(total * sampleRate))
        let clickLen = Int(0.09 * sampleRate)
        var rng: UInt64 = 0x9E3779B97F4A7C15
        for h in hits {
            let start = Int((h.time * sampleRate).rounded())
            for k in 0..<clickLen where start + k < out.count {
                let tt = Double(k) / sampleRate
                rng = rng &* 6364136223846793005 &+ 1442695040888963407
                let noise = Double(Int64(bitPattern: rng) >> 11) / Double(1 << 52)
                let env = exp(-tt / h.decay) * min(1, tt / 0.001)
                let v = h.amp * env * (0.7 * sin(2 * .pi * h.freq * tt) + 0.3 * noise)
                out[start + k] += Float(v)
            }
        }
        return RenderedRhythm(samples: out, beatTimes: beats, downbeatTimes: downbeats)
    }
}
