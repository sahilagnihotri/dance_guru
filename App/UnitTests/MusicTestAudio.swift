import DanceGuruAudio
import Foundation
@testable import DanceGuru

/// Real audio files with known beats, for the music tests.
enum MusicTestAudio {
    /// A fresh temporary folder for one test.
    static func folder() throws -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("music-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    /// Writes `seconds` of synth rhythm to `url` (.m4a or .wav) and returns what was written.
    @discardableResult
    static func writeSynth(to url: URL, pattern: RhythmPattern = .tango, bpm: Double = 120, seconds: Double = 30,
                           sampleRate: Double = 44_100) throws -> RenderedRhythm {
        let bars = max(1, Int(seconds * bpm / 60) / pattern.beatsPerBar)
        var r = RhythmSynth.render(pattern: pattern, bpm: bpm, bars: bars, sampleRate: sampleRate)
        let n = Int(seconds * sampleRate)
        r.samples = Array(r.samples.prefix(n)) + [Float](repeating: 0, count: max(0, n - r.samples.count))
        try AudioFileWriter.write(r.samples, sampleRate: sampleRate, to: url)
        return r
    }
}
