import Foundation

/// Beats of one recorded song, found once over the whole recording. Times are seconds from the file's start.
/// Saved beside the song as `<audio file>.beats.json`; it is derived data, so a missing, unreadable or newer
/// file means the audio is analysed again.
public struct BeatGrid: Codable, Equatable, Sendable {
    public static let formatVersion = 1
    /// `formatVersion` when written. A grid from a newer app is analysed again, never misread.
    public var version: Int
    public var bpm: Double
    /// Sorted.
    public var beatTimes: [Double]
    /// The beats that start a bar, a subset of `beatTimes`.
    public var downbeatTimes: [Double]
    /// How sure the tracker was over the song, 0...1.
    public var confidence: Double
    public var durationSeconds: Double

    public init(bpm: Double, beatTimes: [Double], downbeatTimes: [Double], confidence: Double,
                durationSeconds: Double, version: Int = BeatGrid.formatVersion) {
        self.version = version
        self.bpm = bpm
        self.beatTimes = beatTimes.sorted()
        self.downbeatTimes = downbeatTimes.sorted()
        self.confidence = confidence
        self.durationSeconds = durationSeconds
    }

    /// No beat found: silence, noise, or audio too short.
    public static func empty(durationSeconds: Double) -> BeatGrid {
        BeatGrid(bpm: 0, beatTimes: [], downbeatTimes: [], confidence: 0, durationSeconds: durationSeconds)
    }

    /// Enough beats, held with enough confidence, to dance to.
    public var isUsable: Bool { beatTimes.count >= 8 && confidence >= 0.3 && bpm > 0 }

    /// The first bar line, or the first beat when no bar was found. Nil for an empty grid.
    public var firstDownbeat: Double? { downbeatTimes.first ?? beatTimes.first }

    /// Beat number at a time in the song, 0 at the first downbeat so the figures start on a bar line.
    /// Linear between tracked beats; before the first beat and after the last it extends at `bpm`.
    /// Negative before the first downbeat. Nil for an empty grid.
    public func beat(atSeconds t: Double) -> Double? {
        guard let first = beatTimes.first, let last = beatTimes.last else { return nil }
        let numbers = beatNumbers
        let origin = firstDownbeat.flatMap { d in beatTimes.firstIndex(of: d) }.map { numbers[$0] } ?? 0
        let perSecond = bpm > 0 ? bpm / 60 : 0
        if t <= first { return numbers[0] - origin + (t - first) * perSecond }
        if t >= last { return numbers[numbers.count - 1] - origin + (t - last) * perSecond }
        // Binary search for the beat at or before t.
        var lo = 0, hi = beatTimes.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if beatTimes[mid] <= t { lo = mid } else { hi = mid }
        }
        let span = beatTimes[hi] - beatTimes[lo]
        let f = span > 0 ? (t - beatTimes[lo]) / span : 0
        return numbers[lo] + f * (numbers[hi] - numbers[lo]) - origin
    }

    /// Each beat's number, counting a gap of about two beat lengths as two beats, so a beat the
    /// tracker missed does not shift the count after it.
    private var beatNumbers: [Double] {
        guard !beatTimes.isEmpty else { return [] }
        let len = bpm > 0 ? 60 / bpm : 0
        var out = [0.0]
        for i in 1..<beatTimes.count {
            let gap = beatTimes[i] - beatTimes[i - 1]
            let steps = len > 0 ? max(1, (gap / len).rounded()) : 1
            out.append(out[i - 1] + steps)
        }
        return out
    }

    public func encoded() throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return try e.encode(self)
    }

    /// The grid in `data`, or nil when it cannot be read or was written by a newer format.
    public static func decode(_ data: Data) -> BeatGrid? {
        guard let g = try? JSONDecoder().decode(BeatGrid.self, from: data), g.version == formatVersion else { return nil }
        return g
    }
}
