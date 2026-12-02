import Foundation

/// Fixes a saved song's beat grid from a dancer tapping the beat while the song plays (DG-50).
/// Taps are times in seconds from the start of the song, as `TapTempo` collects them.
///
/// Three cases, told apart by the tapped tempo against the grid's own:
/// - Within 15 percent of the grid's tempo: the grid is shifted and rescaled as a whole, so the tracker's
///   own beats are kept (including a tempo that drifts), and only the phase and speed change.
/// - About half or double the grid's tempo (the tracker chose the wrong beat level): every second beat is
///   dropped, or one is added between each pair, then the grid is shifted and rescaled as above. The
///   tracker's measurements over the whole song are kept, which a few taps could not match.
/// - Anything else: the dancer's taps define the beat, and a regular grid is laid over the whole song.
public enum BeatGridCorrection {
    public enum Problem: Error, Equatable, Sendable {
        /// Fewer than `minimumTaps` taps.
        case tooFewTaps
        /// The taps are too irregular to be one steady beat.
        case uneven
        /// The tapped tempo is outside 30 to 300 beats a minute.
        case impossibleTempo
    }

    public static let minimumTaps = 4

    /// How far the taps may stray from their straight line, as a fraction of the beat, before they are
    /// called uneven: the rms of the misses, and the single worst miss.
    static let allowedRMS = 0.2
    static let allowedWorst = 0.35
    /// The tapped tempo counts as "the same beat" as the grid's within this fraction.
    static let sameBeatTolerance = 0.15

    /// The grid corrected by the taps. `beatsPerBar` is the style's bar length, used only when the grid has
    /// to be laid again from the taps.
    public static func corrected(_ grid: BeatGrid, taps: [Double], beatsPerBar: Int) throws -> BeatGrid {
        let t = taps.sorted()
        guard t.count >= minimumTaps else { throw Problem.tooFewTaps }
        let gaps = zip(t.dropFirst(), t).map { $0 - $1 }
        let p0 = gaps.sorted()[gaps.count / 2]
        guard p0 >= 0.2, p0 <= 2.0 else { throw Problem.impossibleTempo }

        // Beat number of each tap, then the straight line tap = start + period * number.
        let ks = t.map { (($0 - t[0]) / p0).rounded() }
        guard zip(ks.dropFirst(), ks).allSatisfy({ $0 > $1 }) else { throw Problem.uneven }
        let n = Double(t.count)
        let meanK = ks.reduce(0, +) / n
        let meanT = t.reduce(0, +) / n
        let sxx = ks.reduce(0) { $0 + ($1 - meanK) * ($1 - meanK) }
        let sxy = zip(ks, t).reduce(0) { $0 + ($1.0 - meanK) * ($1.1 - meanT) }
        guard sxx > 0 else { throw Problem.uneven }
        let period = sxy / sxx
        guard period >= 0.2, period <= 2.0 else { throw Problem.impossibleTempo }
        let start = meanT - period * meanK
        let misses = zip(ks, t).map { abs($1 - (start + period * $0)) / period }
        let rms = (misses.reduce(0) { $0 + $1 * $1 } / n).squareRoot()
        guard rms <= allowedRMS, (misses.max() ?? 0) <= allowedWorst else { throw Problem.uneven }
        // How far the tapped period could be off by chance: a handful of taps over a few seconds fix the
        // tempo only to a fraction of a percent, and a song is a minute or more.
        let slopeError = (rms * period * (n / (n - 2)).squareRoot()) / sxx.squareRoot()

        let duration = grid.durationSeconds > 0 ? grid.durationSeconds : t[t.count - 1] + period
        let confidence = max(grid.confidence, 0.6)
        let bpm = 60 / period

        if grid.bpm > 0, !grid.beatTimes.isEmpty {
            let ratio = period / (60 / grid.bpm)
            let per = max(1, beatsPerBar)
            if abs(ratio - 1) <= sameBeatTolerance {
                return shifted(grid, start: start, period: period, around: meanT, slopeError: slopeError,
                               duration: duration, confidence: confidence)
            }
            if abs(ratio - 2) <= 0.3 {
                let kept = halved(grid, start: start, period: period, beatsPerBar: per)
                return shifted(kept, start: start, period: period, around: meanT, slopeError: slopeError,
                               duration: duration, confidence: confidence)
            }
            if abs(ratio - 0.5) <= 0.08 {
                let more = doubled(grid, beatsPerBar: per)
                return shifted(more, start: start, period: period, around: meanT, slopeError: slopeError,
                               duration: duration, confidence: confidence)
            }
        }
        return laid(from: grid, start: start, period: period, bpm: bpm, beatsPerBar: max(1, beatsPerBar),
                    duration: duration, confidence: confidence)
    }

    /// Maps every beat and bar line through one straight line: the beat nearest the middle of the taps
    /// lands on the tapped beat nearest to it. Times away from it are scaled by the tempo ratio only when
    /// the tapped tempo differs from the grid's by more than `slopeError` allows for (2.5 times it);
    /// otherwise the tracker's tempo, measured over the whole song, is kept and only the phase moves.
    private static func shifted(_ grid: BeatGrid, start: Double, period: Double, around center: Double,
                                slopeError: Double, duration: Double, confidence: Double) -> BeatGrid {
        let gridPeriod = 60 / grid.bpm
        let rescale = abs(period - gridPeriod) > 2.5 * slopeError
        let rate = rescale ? period / gridPeriod : 1
        let anchor = grid.beatTimes.min { abs($0 - center) < abs($1 - center) } ?? center
        let tapped = start + period * ((anchor - start) / period).rounded()
        func map(_ x: Double) -> Double { tapped + rate * (x - anchor) }
        func inside(_ x: Double) -> Bool { x >= 0 && x <= duration }
        return BeatGrid(bpm: rescale ? 60 / period : grid.bpm, beatTimes: grid.beatTimes.map(map).filter(inside),
                        downbeatTimes: grid.downbeatTimes.map(map).filter(inside),
                        confidence: confidence, durationSeconds: duration)
    }

    /// The grid's beats with every second one dropped, the half that sits nearer the taps. Bar lines are
    /// laid again at `beatsPerBar` beats, from the beat nearest the old first bar line.
    private static func halved(_ grid: BeatGrid, start: Double, period: Double, beatsPerBar: Int) -> BeatGrid {
        func cost(_ offset: Int) -> Double {
            let kept = grid.beatTimes.enumerated().filter { $0.offset % 2 == offset }.map(\.element)
            guard !kept.isEmpty else { return .infinity }
            return kept.reduce(0) { sum, b in
                let r = (b - start) / period
                return sum + abs(r - r.rounded())
            } / Double(kept.count)
        }
        let offset = cost(0) <= cost(1) ? 0 : 1
        let beats = grid.beatTimes.enumerated().filter { $0.offset % 2 == offset }.map(\.element)
        return rebuilt(grid, beats: beats, bpm: grid.bpm / 2, beatsPerBar: beatsPerBar)
    }

    /// The grid's beats with one added half way between each pair.
    private static func doubled(_ grid: BeatGrid, beatsPerBar: Int) -> BeatGrid {
        var beats: [Double] = []
        for (i, b) in grid.beatTimes.enumerated() {
            beats.append(b)
            if i + 1 < grid.beatTimes.count { beats.append((b + grid.beatTimes[i + 1]) / 2) }
        }
        return rebuilt(grid, beats: beats, bpm: grid.bpm * 2, beatsPerBar: beatsPerBar)
    }

    private static func rebuilt(_ grid: BeatGrid, beats: [Double], bpm: Double, beatsPerBar: Int) -> BeatGrid {
        BeatGrid(bpm: bpm, beatTimes: beats, downbeatTimes: barLines(in: beats, near: grid.downbeatTimes.first,
                                                                      beatsPerBar: beatsPerBar),
                 confidence: grid.confidence, durationSeconds: grid.durationSeconds)
    }

    /// Every `beatsPerBar`th beat, counted from the beat nearest `reference` (the first beat when nil).
    private static func barLines(in beats: [Double], near reference: Double?, beatsPerBar: Int) -> [Double] {
        guard !beats.isEmpty else { return [] }
        var origin = 0
        if let reference { origin = beats.indices.min { abs(beats[$0] - reference) < abs(beats[$1] - reference) } ?? 0 }
        return beats.indices.filter { (($0 - origin) % beatsPerBar + beatsPerBar) % beatsPerBar == 0 }.map { beats[$0] }
    }

    /// A regular grid from the tapped line over the whole song. Bar lines keep the old grid's phase when
    /// it had one (the beat nearest its first bar line starts a bar), else the first beat starts a bar.
    private static func laid(from grid: BeatGrid, start: Double, period: Double, bpm: Double, beatsPerBar: Int,
                             duration: Double, confidence: Double) -> BeatGrid {
        let first = Int(((0 - start) / period).rounded(.up))
        let last = Int(((duration - start) / period).rounded(.down))
        guard last >= first else { return .empty(durationSeconds: duration) }
        let numbers = Array(first...last)
        let beats = numbers.map { start + period * Double($0) }
        let downbeats = barLines(in: beats, near: grid.downbeatTimes.first, beatsPerBar: beatsPerBar)
        return BeatGrid(bpm: bpm, beatTimes: beats, downbeatTimes: downbeats,
                        confidence: confidence, durationSeconds: duration)
    }
}
