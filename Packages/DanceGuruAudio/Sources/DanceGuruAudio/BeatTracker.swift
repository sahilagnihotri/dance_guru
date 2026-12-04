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
    private var frozenIdx: [Int] = []
    private var accentSum: [Double]
    private var accentCount: [Double]
    private var lowSum: [Double]
    /// Low band energy per hop (samples hop*j ..< hop*(j+1)), after a one pole low pass, aligned with `env`.
    private var low = LowBand()
    private var lowEnv: [Float] = []
    /// Pitch class profiles, only for patterns with a harmonic weight; `chromaOffset` frames dropped so far.
    private var chroma: Chroma?
    private var chromaFrames: [[Float]] = []
    private var chromaOffset = 0
    private var harmonicSum: [Double]
    private var harmonicCount: [Double]
    private var cached: BeatEstimate?
    /// Set by `correct(withTaps:)`: the user's tempo and one beat time.
    private var hint: (bpm: Double, anchor: Double)?

    public var estimate: BeatEstimate? { cached }

    /// Raw accent weights per bar position used for the downbeat phase. Defaults to the pattern's.
    let rawAccents: [Double]

    public convenience init(sampleRate: Double, pattern: RhythmPattern) {
        self.init(sampleRate: sampleRate, pattern: pattern, accents: Self.rawAccents(pattern))
    }

    /// Weight of the harmonic change vote in the bar phase. Defaults to the pattern's.
    let harmonicWeight: Double

    /// For evaluation: run the tracker with other accent weights (one per beat of the bar) or another
    /// harmonic change weight.
    init(sampleRate: Double, pattern: RhythmPattern, accents: [Double], harmonicWeight: Double? = nil) {
        precondition(accents.count == pattern.beatsPerBar)
        self.sampleRate = sampleRate
        self.pattern = pattern
        self.rawAccents = accents
        self.harmonicWeight = harmonicWeight ?? Self.harmonicWeight(pattern)
        self.onset = OnsetStrength(sampleRate: sampleRate)
        self.accentSum = [Double](repeating: 0, count: pattern.beatsPerBar)
        self.accentCount = [Double](repeating: 0, count: pattern.beatsPerBar)
        self.lowSum = [Double](repeating: 0, count: pattern.beatsPerBar)
        self.harmonicSum = [Double](repeating: 0, count: pattern.beatsPerBar)
        self.harmonicCount = [Double](repeating: 0, count: pattern.beatsPerBar)
        self.low = LowBand(sampleRate: sampleRate, hop: onset.hop)
        if self.harmonicWeight > 0 { self.chroma = Chroma(sampleRate: sampleRate, hop: onset.hop) }
    }

    public func process(_ samples: [Float]) {
        lowEnv.append(contentsOf: low.process(samples))
        if chroma != nil {
            chromaFrames.append(contentsOf: chroma!.process(samples))
            let keep = Int(20 * sampleRate / Double(chroma!.step))
            if chromaFrames.count > keep {
                chromaOffset += chromaFrames.count - keep
                chromaFrames.removeFirst(chromaFrames.count - keep)
            }
        }
        let new = onset.process(samples)
        guard !new.isEmpty else { return }
        env.append(contentsOf: new)
        sinceUpdate += new.count
        let maxKeep = Int(onset.frameRate * 20)
        if env.count > maxKeep {
            let drop = env.count - maxKeep
            env.removeFirst(drop)
            lowEnv.removeFirst(min(drop, lowEnv.count))
            envOffset += drop
        }
        if Double(sinceUpdate) >= Self.updateSeconds * onset.frameRate {
            sinceUpdate = 0
            reestimate()
        }
    }

    /// Tap-to-correct. The tapped tempo replaces the tracker's choice (so a half or double tempo is fixed
    /// by the user) and the tapped phase steers the beat positions. Later audio still refines both within 8 percent.
    /// Tap times are in the same clock as the audio fed to `process`, in seconds.
    public func correct(withTaps taps: [Double]) {
        var tt = TapTempo()
        for t in taps.sorted() { tt.tap(at: t) }
        guard let bpm = tt.bpm, let anchor = tt.taps.last, bpm >= 50, bpm <= 200 else { return }
        hint = (bpm, anchor)
        // Beats from the old tempo after the first tap are no longer trusted.
        if let first = tt.taps.first {
            while let t = frozen.last, t >= first {
                frozen.removeLast()
                frozenIdx.removeLast()
            }
            frozenUntil = min(frozenUntil, first)
        }
        reestimate()
        if cached == nil {
            cached = BeatEstimate(bpm: bpm, beatTimes: tt.taps, downbeatTimes: [], confidence: 0.5)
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
        guard sd > 1e-6 else {
            // Nothing but silence in the whole window.
            cached?.confidence = 0
            return
        }
        var o = x.map { $0 / sd }

        let centred = o.map { $0 - mean / sd }
        guard let tempo = tempoPeriodFrames(centred, fps: fps) else { return }
        let period = tempo.period
        if let h = hint {
            // Lift onsets that sit on the tapped beat grid so the DP follows the user's phase.
            let p = 60 / h.bpm
            for i in 0..<o.count {
                var d = (frameTime(base + i) - h.anchor).truncatingRemainder(dividingBy: p)
                if d < 0 { d += p }
                d = min(d, p - d) / (0.1 * p)
                o[i] *= Float(1 + 3 * exp(-0.5 * d * d))
            }
        }
        let beatFrames = trackBeats(o, period: period)
        guard beatFrames.count >= 2 else { return }
        let fit = fitGrid(beatFrames, period: period)
        let bpm = 60.0 * fps / fit
        let beatLen = 60 / bpm

        let times = beatFrames.map { frameTime(base + $0) }
        let strengths: [Double] = beatFrames.map { f in
            var m: Float = 0
            for i in max(0, f - 3)...min(n - 1, f + 3) { m = max(m, o[i]) }
            return Double(m)
        }
        // Low band level at each beat (root of the mean square over the 0.11 s from just before the onset),
        // relative to the window's mean level.
        var lowRoot = [Double](repeating: 0, count: n)
        var lowMean = 0.0
        for i in 0..<n {
            let j = base + i
            lowRoot[i] = j < lowEnv.count ? Double(lowEnv[j]).squareRoot() : 0
            lowMean += lowRoot[i]
        }
        lowMean = max(lowMean / Double(n), 1e-9)
        let lows: [Double] = beatFrames.map { f in
            let a = max(0, f - 1), b = min(n - 1, f + 9)
            return (a...b).map { lowRoot[$0] }.reduce(0, +) / Double(b - a + 1) / lowMean
        }
        let bar = pattern.beatsPerBar
        let harmonic = harmonicChanges(times, beatLen: beatLen)
        let now = frameTime(env.count - 1)
        let cutoff = now - Self.freezeAge

        func nextIndex(afterTime lt: Double?, index li: Int?, time t: Double) -> Int {
            guard let lt, let li else { return 0 }
            return li + max(1, Int(((t - lt) / beatLen).rounded()))
        }

        if cutoff > frozenUntil {
            for (k, (t, st)) in zip(times, strengths).enumerated() where t >= max(frozenUntil, 0) && t < cutoff {
                if let last = frozen.last, t - last < 0.4 * beatLen { continue }
                let idx = nextIndex(afterTime: frozen.last, index: frozenIdx.last, time: t)
                frozen.append(t)
                frozenIdx.append(idx)
                accentSum[idx % bar] += st
                lowSum[idx % bar] += lows[k]
                accentCount[idx % bar] += 1
                if let h = harmonic[k] {
                    harmonicSum[idx % bar] += h
                    harmonicCount[idx % bar] += 1
                }
            }
            frozenUntil = cutoff
        }
        var tentative: [Double] = []
        var tentativeIdx: [Int] = []
        var tSum = accentSum, tCount = accentCount, tLow = lowSum
        var tHarm = harmonicSum, tHarmCount = harmonicCount
        var lastT = frozen.last, lastI = frozenIdx.last
        for (k, (t, st)) in zip(times, strengths).enumerated() where t >= frozenUntil {
            if let lt = lastT, t - lt < 0.4 * beatLen { continue }
            let idx = nextIndex(afterTime: lastT, index: lastI, time: t)
            tentative.append(t)
            tentativeIdx.append(idx)
            tSum[idx % bar] += st
            tLow[idx % bar] += lows[k]
            tCount[idx % bar] += 1
            if let h = harmonic[k] {
                tHarm[idx % bar] += h
                tHarmCount[idx % bar] += 1
            }
            lastT = t
            lastI = idx
        }

        // Downbeat phase: the bar position whose accents best match the pattern's template.
        let means = (0..<bar).map { tCount[$0] > 0 ? tSum[$0] / tCount[$0] : 0 }
        let lowMeans = (0..<bar).map { tCount[$0] > 0 ? tLow[$0] / tCount[$0] : 0 }
        // Harmonic change only votes once every bar position has a value, so a missing one cannot look quiet.
        // It stays on its own scale (a cosine distance), not divided by its mean: music whose harmony
        // never changes then gets a near flat vote instead of an amplified one.
        let harmonicMeans: [Double] = tHarmCount.allSatisfy({ $0 > 0 })
            ? (0..<bar).map { tHarm[$0] / tHarmCount[$0] }
            : [Double](repeating: 0, count: bar)
        let phase = Self.barPhase(means: Self.unitMean(means), template: Self.centred(rawAccents),
                                  lowMeans: Self.unitMean(lowMeans), lowWeight: Self.lowWeight,
                                  harmonicMeans: harmonicMeans, harmonicWeight: harmonicWeight)
        let allTimes = frozen + tentative
        let allIdx = frozenIdx + tentativeIdx
        let downbeats = zip(allTimes, allIdx).filter { $0.1 % bar == phase }.map(\.0)

        // Confidence: periodicity of the onsets, how recently there was any sound, and tempo plausibility.
        let periodicity = min(1, max(0, (tempo.strength - 0.15) / 0.35))
        let recentFrames = min(env.count, Int(fps))
        let recent = Double(env.suffix(recentFrames).reduce(0, +)) / Double(max(1, recentFrames))
        let reference = Double(mean)
        let ratio = reference > 0 ? recent / reference : 0
        let activity = min(1, max(0, (ratio - 0.1) / 0.4))
        let r = pattern.tempoPrior.range
        let plausible = bpm >= r.lowerBound * 0.9 && bpm <= r.upperBound * 1.1
        let confidence = periodicity * activity * (plausible ? 1 : 0.5)

        cached = BeatEstimate(bpm: bpm, beatTimes: allTimes, downbeatTimes: downbeats, confidence: confidence)
    }

    /// Weight of the low band means against the broadband ones in the phase decision.
    static let lowWeight = 2.0

    /// Beats on each side whose harmony is compared at a beat: one bar of four.
    static let harmonicSpan = 4

    /// Weight of the harmonic change at each bar position in the phase decision. The change is a raw
    /// cosine distance (median about 0.1 on the tango excerpts), so the weight is large; anything from 4 to
    /// 16 scored within 2 excerpts on the even half, and 8 was the best there. Measured on the Ballroom
    /// tango excerpts only (DG-124), so the other patterns keep the accent and bass vote alone.
    static func harmonicWeight(_ pattern: RhythmPattern) -> Double {
        pattern == .ballroomTango ? 8.0 : 0
    }

    /// Mean chroma over each beat (from its time to the next beat), then for every beat with
    /// `harmonicSpan` beats on both sides, how much the harmony after it differs from the harmony before.
    private func harmonicChanges(_ times: [Double], beatLen: Double) -> [Double?] {
        guard let ch = chroma, !times.isEmpty else { return [Double?](repeating: nil, count: times.count) }
        let half = Double(ch.frameSize) / 2, step = Double(ch.step)
        let segments: [[Float]?] = times.indices.map { k in
            let t0 = times[k], t1 = k + 1 < times.count ? times[k + 1] : times[k] + beatLen
            let a = max(chromaOffset, Int(((t0 * sampleRate - half) / step).rounded(.up)))
            let b = min(chromaOffset + chromaFrames.count, Int(((t1 * sampleRate - half) / step).rounded(.up)))
            guard b > a else { return nil }
            var m = [Float](repeating: 0, count: 12)
            for j in a..<b {
                let f = chromaFrames[j - chromaOffset]
                for i in 0..<12 { m[i] += f[i] }
            }
            return m.map { $0 / Float(b - a) }
        }
        let h = Self.harmonicSpan
        return times.indices.map { k in
            guard k >= h, k + h < times.count else { return nil }
            var before = [Float](repeating: 0, count: 12), after = before
            for j in 0..<h {
                guard let p = segments[k - h + j], let q = segments[k + j] else { return nil }
                for i in 0..<12 { before[i] += p[i]; after[i] += q[i] }
            }
            return Chroma.change(before, after)
        }
    }

    static func barPhase(means: [Double], template: [Double], lowMeans: [Double], lowWeight: Double,
                         harmonicMeans: [Double], harmonicWeight: Double) -> Int {
        let bar = template.count
        var phase = 0
        var bestScore = -Double.infinity
        for ph in 0..<bar {
            var sc = harmonicWeight * harmonicMeans[ph]
            for j in 0..<bar { sc += (means[j] + lowWeight * lowMeans[j]) * template[(j - ph + bar) % bar] }
            if sc > bestScore + 1e-9 { bestScore = sc; phase = ph }
        }
        return phase
    }

    static func unitMean(_ a: [Double]) -> [Double] {
        let m = a.reduce(0, +) / Double(max(1, a.count))
        return m > 0 ? a.map { $0 / m } : a
    }

    /// The bar position (index into `means`) that is beat 1: the rotation of the centred template that
    /// best matches the mean accent at each position. Ties go to the lowest position.
    static func barPhase(means: [Double], template: [Double]) -> Int {
        let bar = template.count
        var phase = 0
        var bestScore = -Double.infinity
        for ph in 0..<bar {
            var sc = 0.0
            for j in 0..<bar { sc += means[j] * template[(j - ph + bar) % bar] }
            if sc > bestScore + 1e-9 { bestScore = sc; phase = ph }
        }
        return phase
    }

    /// Relative accent weight of each beat in the bar, centred so a flat pattern scores zero.
    static func accentTemplate(_ pattern: RhythmPattern) -> [Double] { centred(rawAccents(pattern)) }

    static func centred(_ raw: [Double]) -> [Double] {
        let m = raw.reduce(0, +) / Double(raw.count)
        return raw.map { $0 - m }
    }

    static func rawAccents(_ pattern: RhythmPattern) -> [Double] {
        switch pattern {
        case .tango: [1.0, 0.5, 0.75, 0.5]
        case .milonga: [1.0, 0.6]
        case .vals: [1.0, 0.4, 0.4]
        // Ballroom tango is written in 2/4 and counted in 4/4, so quicks 1 and 3 are the written
        // downbeats and the first of each pair opens the phrase. Set from published descriptions, not
        // tuned on recordings (DG-7). Only the order 1 > 3 > 2 = 4 decides the phase on the sourced
        // fixture in BallroomTangoDownbeatTests: a near flat 1, 0.9, 0.95, 0.9 passes it too.
        case .ballroomTango: [1.0, 0.55, 0.8, 0.55]
        }
    }

    /// Tempo period in frames, from autocorrelation weighted by the pattern prior.
    private func tempoPeriodFrames(_ o: [Float], fps: Double) -> (period: Double, strength: Double)? {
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
        var lagLow = minLag, lagHigh = min(maxLag, longest)
        if let h = hint {
            // A tapped tempo replaces the prior: search within 8 percent of it.
            let l = 60 * fps / h.bpm
            lagLow = max(minLag, Int((l * 0.92).rounded(.down)))
            lagHigh = min(lagHigh, Int((l * 1.08).rounded(.up)))
            guard lagHigh > lagLow else { return nil }
        }
        func score(_ lag: Int) -> Double {
            let bpm = 60 * fps / Double(lag)
            let oct = log2(bpm / prior.typical)
            let w = hint != nil ? 1.0 : exp(-0.5 * (oct / 0.4) * (oct / 0.4))
            var s = Double(ac[lag])
            if 2 * lag <= longest { s += 0.5 * Double(ac[2 * lag]) }
            return s * w
        }
        var best = lagLow
        var bestScore = -Double.infinity
        for l in lagLow...lagHigh {
            let s = score(l)
            if s > bestScore { bestScore = s; best = l }
        }
        guard bestScore > 0 else { return nil }
        // Parabolic interpolation around the best integer lag.
        var lag = Double(best)
        if best > lagLow, best < lagHigh {
            let a = score(best - 1), b = score(best), c = score(best + 1)
            let den = a - 2 * b + c
            if den < 0 { lag += 0.5 * (a - c) / den }
        }
        let norm = max(Double(ac[0]), 1e-9)
        return (lag, Double(ac[best]) / norm)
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
