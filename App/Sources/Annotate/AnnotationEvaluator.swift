import AVFoundation
import DanceGuruAudio
import Foundation

/// How well the beat tracker agrees with one hand annotation.
struct EvaluationRow: Identifiable, Equatable, Sendable {
    var id: String { annotationFile }
    var annotationFile: String
    var recording: String
    var beatF: Double?
    /// Nil when the annotation has no downbeats.
    var downbeatF: Double?
    var error: String?
}

enum AnnotationEvaluator {
    /// Runs the tracker over every annotated recording in `folder`. Each `*.json` that decodes as a
    /// `BeatAnnotation` is one row; its recording is looked up by name in the same folder.
    static func evaluate(folder: URL) -> [EvaluationRow] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { $0.hasSuffix(".json") }.sorted().compactMap { name in
            guard let data = try? Data(contentsOf: folder.appendingPathComponent(name)),
                  let a = try? AnnotationFiles.decode(data) else { return nil }
            var row = EvaluationRow(annotationFile: name, recording: a.recording)
            do {
                let e = try track(folder.appendingPathComponent(a.recording), pattern: a.pattern)
                row.beatF = BeatEvaluation.fMeasure(estimated: e.beatTimes, reference: a.beats)
                if !a.downbeats.isEmpty {
                    row.downbeatF = BeatEvaluation.fMeasure(estimated: e.downbeatTimes, reference: a.downbeats)
                }
            } catch {
                row.error = error.localizedDescription
            }
            return row
        }
    }

    /// Feeds a whole file, mixed to mono, through a fresh tracker.
    static func track(_ url: URL, pattern: RhythmPattern) throws -> BeatEstimate {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let tracker = BeatTracker(sampleRate: format.sampleRate, pattern: pattern)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 65_536) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let channels = Int(format.channelCount)
        while file.framePosition < file.length {
            try file.read(into: buf)
            let n = Int(buf.frameLength)
            guard n > 0, let data = buf.floatChannelData else { break }
            var mono = [Float](repeating: 0, count: n)
            for ch in 0..<channels {
                let p = data[ch]
                for i in 0..<n { mono[i] += p[i] }
            }
            if channels > 1 { for i in 0..<n { mono[i] /= Float(channels) } }
            tracker.process(mono)
        }
        return tracker.estimate ?? BeatEstimate(bpm: 0, beatTimes: [], downbeatTimes: [], confidence: 0)
    }
}
