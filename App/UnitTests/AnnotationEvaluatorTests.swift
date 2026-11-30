import AVFoundation
import Foundation
import Testing
import DanceGuruAudio
@testable import DanceGuru

struct AnnotationEvaluatorTests {
    let folder: URL = {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("eval-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()

    /// Writes the synth rhythm as a stereo file, the shape real music arrives in.
    func writeTango() throws -> RenderedRhythm {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 12)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        let file = try AVAudioFile(forWriting: folder.appendingPathComponent("synth.caf"), settings: format.settings)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(r.samples.count))!
        buf.frameLength = buf.frameCapacity
        for ch in 0..<2 { r.samples.withUnsafeBufferPointer { buf.floatChannelData![ch].update(from: $0.baseAddress!, count: r.samples.count) } }
        try file.write(from: buf)
        return r
    }

    func writeAnnotation(_ a: BeatAnnotation, as name: String) throws {
        try AnnotationFiles.encode(a).write(to: folder.appendingPathComponent(name))
    }

    @Test func aCorrectAnnotationScoresHigh() throws {
        let r = try writeTango()
        try writeAnnotation(BeatAnnotation(recording: "synth.caf", pattern: .tango, beats: r.beatTimes,
                                           downbeats: r.downbeatTimes, phraseStarts: []), as: "synth.beats.json")
        let rows = AnnotationEvaluator.evaluate(folder: folder)
        #expect(rows.count == 1)
        let row = try #require(rows.first)
        #expect(row.error == nil)
        #expect((row.beatF ?? 0) > 0.9, "beat F \(row.beatF ?? -1)")
    }

    @Test func anAnnotationOffByAQuarterBeatScoresLow() throws {
        let r = try writeTango()
        try writeAnnotation(BeatAnnotation(recording: "synth.caf", pattern: .tango, beats: r.beatTimes.map { $0 + 0.125 },
                                           downbeats: [], phraseStarts: []), as: "off.beats.json")
        let row = try #require(AnnotationEvaluator.evaluate(folder: folder).first)
        #expect((row.beatF ?? 1) < 0.3, "beat F \(row.beatF ?? -1)")
    }

    @Test func aMissingRecordingIsReportedAndOtherJSONIsIgnored() throws {
        try writeAnnotation(BeatAnnotation(recording: "gone.m4a", pattern: .milonga, beats: [1], downbeats: [],
                                           phraseStarts: []), as: "gone.beats.json")
        try Data(#"{"something":"else"}"#.utf8).write(to: folder.appendingPathComponent("other.json"))
        let rows = AnnotationEvaluator.evaluate(folder: folder)
        #expect(rows.count == 1)
        #expect(rows.first?.recording == "gone.m4a")
        #expect(rows.first?.error != nil && rows.first?.beatF == nil)
    }
}
