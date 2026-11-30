import Accelerate
import Foundation

public struct BeatEstimate: Equatable, Sendable {
    public var bpm: Double
    public var beatTimes: [Double]
    public var downbeatTimes: [Double]
    /// 0...1. Low when there is no clear pulse (silence, noise, ambiguous tempo).
    public var confidence: Double

    public init(bpm: Double, beatTimes: [Double], downbeatTimes: [Double], confidence: Double) {
        self.bpm = bpm
        self.beatTimes = beatTimes
        self.downbeatTimes = downbeatTimes
        self.confidence = confidence
    }
}

/// Streaming beat tracker: spectral flux onsets, tempo by autocorrelation weighted by the
/// pattern's tempo prior, beat phase by dynamic programming.
public final class BeatTracker {
    public let sampleRate: Double
    public let pattern: RhythmPattern

    /// Seconds between a click and the centre of the flux frame where it peaks (measured on the synth).
    static let onsetDelay = 0.0
    /// Analysis window and re-estimate interval, in seconds.
    static let windowSeconds = 10.0
    static let updateSeconds = 0.5
    static let minSeconds = 3.0
    /// Beats older than this many seconds are final.
    static let freezeAge = 4.0

    private var onset: OnsetStrength
    private var env: [Float] = []
    private var envOffset = 0
    private var sinceUpdate = 0
    private var frozen: [Double] = []
    private var frozenUntil = -Double.infinity
    private var cached: BeatEstimate?

    public var estimate: BeatEstimate? { cached }

    public init(sampleRate: Double, pattern: RhythmPattern) {
        self.sampleRate = sampleRate
        self.pattern = pattern
        self.onset = OnsetStrength(sampleRate: sampleRate)
    }

    public func process(_ samples: [Float]) {
        let new = onset.process(samples)
        guard !new.isEmpty else { return }
        env.append(contentsOf: new)
        sinceUpdate += new.count
        let maxKeep = Int(onset.frameRate * 20)
        if env.count > maxKeep {
            let drop = env.count - maxKeep
            env.removeFirst(drop)
            envOffset += drop
        }
        if Double(sinceUpdate) >= Self.updateSeconds * onset.frameRate {
            sinceUpdate = 0
            reestimate()
        }
    }

    private func frameTime(_ i: Int) -> Double { onset.time(ofFrame: envOffset + i) - Self.onsetDelay }

    private func reestimate() {
        let fps = onset.frameRate
        let n = min(env.count, Int(Self.windowSeconds * fps))
        guard Double(n) >= Self.minSeconds * fps else { return }
        let base = env.count - n
        let x = Array(env[base...])

        var mean: Float = 0, sd: Float = 0
        vDSP_normalize(x, 1, nil, 1, &mean, &sd, vDSP_Length(n))
        guard sd > 1e-6 else { return }
        let o = x.map { $0 / sd }

        guard let period = tempoPeriodFrames(o, fps: fps) else { return }
        let beatFrames = trackBeats(o, period: period)
        guard beatFrames.count >= 2 else { return }
        let fit = fitGrid(beatFrames, period: period)
        let bpm = 60.0 * fps / fit

        let times = beatFrames.map { frameTime(base + $0) }
        let now = frameTime(env.count - 1)
        let cutoff = now - Self.freezeAge
        if cutoff > frozenUntil {
            for t in times where t >= max(frozenUntil, 0) && t < cutoff {
                if let last = frozen.last, t - last < 0.4 * 60 / bpm { continue }
                frozen.append(t)
            }
            frozenUntil = cutoff
        }
        let tentative = times.filter { $0 >= frozenUntil && ($0 - (frozen.last ?? -1)) > 0.4 * 60 / bpm }
        cached = BeatEstimate(bpm: bpm, beatTimes: frozen + tentative, downbeatTimes: [], confidence: 1)
    }

    /// Tempo period in frames, from autocorrelation weighted by the pattern prior.
    private func tempoPeriodFrames(_ o: [Float], fps: Double) -> Double? {
        let n = o.count
        let minLag = Int((60 * fps / 200).rounded(.down))
        let maxLag = Int((60 * fps / 50).rounded(.up))
        let longest = min(2 * maxLag, n - 1)
        guard longest > minLag + 2 else { return nil }
        var ac = [Float](repeating: 0, count: longest + 2)
        o.withUnsafeBufferPointer { p in
            for l in 0...longest {
                var d: Float = 0
                vDSP_dotpr(p.baseAddress!, 1, p.baseAddress! + l, 1, &d, vDSP_Length(n - l))
                ac[l] = d / Float(n - l)
            }
        }
        let prior = pattern.tempoPrior
        func score(_ lag: Int) -> Double {
            let bpm = 60 * fps / Double(lag)
            let oct = log2(bpm / prior.typical)
            let w = exp(-0.5 * (oct / 0.4) * (oct / 0.4))
            var s = Double(ac[lag])
            if 2 * lag <= longest { s += 0.5 * Double(ac[2 * lag]) }
            return s * w
        }
        var best = minLag
        var bestScore = -Double.infinity
        for l in minLag...min(maxLag, longest) {
            let s = score(l)
            if s > bestScore { bestScore = s; best = l }
        }
        guard bestScore > 0 else { return nil }
        // Parabolic interpolation around the best integer lag.
        var lag = Double(best)
        if best > minLag, best < min(maxLag, longest) {
            let a = score(best - 1), b = score(best), c = score(best + 1)
            let den = a - 2 * b + c
            if den < 0 { lag += 0.5 * (a - c) / den }
        }
        return lag
    }

    /// Dynamic-programming beat tracking (log-tempo-deviation penalty). Returns frame indices.
    private func trackBeats(_ o: [Float], period: Double) -> [Int] {
        let n = o.count
        let lo = max(1, Int((period / 2).rounded()))
        let hi = max(lo + 1, Int((period * 2).rounded()))
        let tightness: Float = 100
        var penalty = [Float](repeating: 0, count: hi + 1)
        for tau in lo...hi {
            let r = log(Double(tau) / period)
            penalty[tau] = tightness * Float(r * r)
        }
        var score = o
        var back = [Int](repeating: -1, count: n)
        for t in 0..<n {
            var best: Float = 0
            var arg = -1
            let first = max(0, t - hi), last = t - lo
            if last >= first {
                for p in first...last {
                    let v = score[p] - penalty[t - p]
                    if v > best { best = v; arg = p }
                }
            }
            score[t] = o[t] + best
            back[t] = arg
        }
        let tailStart = max(0, n - Int(period.rounded(.up)) - 1)
        var end = tailStart
        for t in tailStart..<n where score[t] > score[end] { end = t }
        var beats: [Int] = []
        var t = end
        while t >= 0 {
            beats.append(t)
            t = back[t]
        }
        return beats.reversed()
    }

    /// Least-squares beat period (frames) from the tracked beats, assigning each to an integer beat index.
    private func fitGrid(_ beats: [Int], period: Double) -> Double {
        guard beats.count >= 4 else { return period }
        let b0 = Double(beats[0])
        let k = beats.map { ((Double($0) - b0) / period).rounded() }
        let y = beats.map { Double($0) - b0 }
        let kMean = k.reduce(0, +) / Double(k.count)
        let yMean = y.reduce(0, +) / Double(y.count)
        var num = 0.0, den = 0.0
        for i in 0..<k.count {
            num += (k[i] - kMean) * (y[i] - yMean)
            den += (k[i] - kMean) * (k[i] - kMean)
        }
        guard den > 0 else { return period }
        let fitted = num / den
        // Reject a fit that strays far from the autocorrelation tempo.
        return abs(fitted - period) < 0.15 * period ? fitted : period
    }
}
