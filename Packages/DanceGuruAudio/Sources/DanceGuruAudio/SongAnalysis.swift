import Foundation

/// Finds the beats of a whole recorded song at once, with the same tracker Practice uses live.
public enum SongAnalysis {
    /// Feeds the samples to a fresh `BeatTracker` in 4096 sample chunks and returns its final estimate as a grid.
    /// The tracker keeps every beat older than a few seconds, so the final estimate covers the whole song.
    /// Confidence is the median of the tracker's confidence over the song, not its last reading: the live
    /// figure looks at the last second, which is the fade out at the end of a recording.
    /// Silence or noise gives an empty or unusable grid, never a made up tempo.
    public static func beatGrid(samples: [Float], sampleRate: Double, pattern: RhythmPattern) -> BeatGrid {
        let duration = sampleRate > 0 ? Double(samples.count) / sampleRate : 0
        guard sampleRate > 0 else { return .empty(durationSeconds: 0) }
        let tracker = BeatTracker(sampleRate: sampleRate, pattern: pattern)
        var confidences: [Double] = []
        var last: BeatEstimate?
        samples.withUnsafeBufferPointer { p in
            var i = 0
            while i < p.count {
                let end = min(p.count, i + 4096)
                tracker.process(Array(p[i..<end]))
                if let e = tracker.estimate, e != last {
                    confidences.append(e.confidence)
                    last = e
                }
                i = end
            }
        }
        guard let e = tracker.estimate, !e.beatTimes.isEmpty else { return .empty(durationSeconds: duration) }
        let sorted = confidences.sorted()
        let median = sorted.isEmpty ? 0 : sorted[sorted.count / 2]
        return BeatGrid(bpm: e.bpm, beatTimes: e.beatTimes, downbeatTimes: e.downbeatTimes,
                        confidence: median, durationSeconds: duration)
    }
}
