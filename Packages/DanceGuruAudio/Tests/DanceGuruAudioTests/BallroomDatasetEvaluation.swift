import AVFoundation
import Foundation
import Testing
@testable import DanceGuruAudio

/// DG-92 evaluation on real recordings: the Tango class of the Ballroom dataset (Gouyon et al.,
/// ISMIR 2004 tempo contest) with the beat and bar annotations of Krebs, Boeck and Widmer (ISMIR 2013,
/// github.com/CPJKU/BallroomAnnotations). Neither the audio nor the annotations are in the repo: run
/// scripts/audio/fetch-ballroom-dataset.sh first. Without the dataset every test here is skipped,
/// and the skip shows in the run's counts.
enum BallroomDataset {
    static var root: URL {
        if let p = ProcessInfo.processInfo.environment["DANCEGURU_BALLROOM_DATASET"] {
            return URL(fileURLWithPath: p)
        }
        // Tests/DanceGuruAudioTests/<file> -> repo root is four levels up from the package tests folder.
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("DerivedData/ballroom-dataset")
    }

    static var tangoDir: URL { root.appendingPathComponent("BallroomData/Tango") }
    static var annotationDir: URL { root.appendingPathComponent("BallroomAnnotations-master") }

    static var isPresent: Bool {
        FileManager.default.fileExists(atPath: tangoDir.path) && FileManager.default.fileExists(atPath: annotationDir.path)
    }

    struct Excerpt {
        var name: String
        var samples: [Float]
        var sampleRate: Double
        /// Annotated beat times and their position in the bar (1 is the downbeat).
        var beats: [(time: Double, position: Int)]
        var downbeats: [Double] { beats.filter { $0.position == 1 }.map(\.time) }
        var beatsPerBar: Int { beats.map(\.position).max() ?? 0 }
    }

    /// Every Tango excerpt that has an annotation file, sorted by name.
    static func tangoExcerpts() throws -> [Excerpt] {
        let wavs = try FileManager.default.contentsOfDirectory(at: tangoDir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension.lowercased() == "wav" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        return try wavs.compactMap { url in
            let stem = url.deletingPathExtension().lastPathComponent
            let ann = annotationDir.appendingPathComponent(stem + ".beats")
            guard let text = try? String(contentsOf: ann, encoding: .utf8) else { return nil }
            let beats: [(Double, Int)] = text.split(whereSeparator: \.isNewline).compactMap { line in
                let f = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
                guard f.count >= 2, let t = Double(f[0]), let p = Double(f[1]) else { return nil }
                return (t, Int(p))
            }
            let (samples, sr) = try readMono(url)
            return Excerpt(name: stem, samples: samples, sampleRate: sr, beats: beats.map { (time: $0.0, position: $0.1) })
        }
    }

    static func readMono(_ url: URL) throws -> ([Float], Double) {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buf)
        let n = Int(buf.frameLength), ch = Int(format.channelCount)
        var out = [Float](repeating: 0, count: n)
        for c in 0..<ch {
            let p = buf.floatChannelData![c]
            for i in 0..<n { out[i] += p[i] / Float(ch) }
        }
        return (out, format.sampleRate)
    }

    /// Mean onset strength at each bar position, sampled as the tracker samples its beats (peak of the
    /// onset envelope, divided by its standard deviation, within 3 frames of the annotated beat), then
    /// divided by the mean over the bar so excerpts of any loudness weigh the same.
    static func accentMeans(_ e: Excerpt, bar: Int) -> [Double] {
        var o = OnsetStrength(sampleRate: e.sampleRate)
        let env = o.process(e.samples).map(Double.init)
        let mean = env.reduce(0, +) / Double(max(1, env.count))
        let sd = sqrt(env.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(max(1, env.count)))
        var sum = [Double](repeating: 0, count: bar), n = [Double](repeating: 0, count: bar)
        for b in e.beats where b.position >= 1 && b.position <= bar {
            let c = Int(((b.time * e.sampleRate - Double(o.frameSize) / 2) / Double(o.hop)).rounded())
            guard c - 3 >= 0, c + 3 < env.count else { continue }
            sum[b.position - 1] += env[(c - 3)...(c + 3)].max()! / max(sd, 1e-9)
            n[b.position - 1] += 1
        }
        let m = (0..<bar).map { sum[$0] / max(1, n[$0]) }
        let avg = m.reduce(0, +) / Double(bar)
        return m.map { avg > 0 ? $0 / avg : 0 }
    }

    struct Score {
        var beatF: Double
        var downbeatF: Double
        /// Bar position (0 based) the tracker's downbeats land on most often; nil when none matched a beat.
        var downbeatOffset: Int?
    }

    static func evaluate(_ e: Excerpt, accents: [Double], harmonicWeight: Double? = nil) -> Score {
        let t = BeatTracker(sampleRate: e.sampleRate, pattern: .ballroomTango, accents: accents, harmonicWeight: harmonicWeight)
        var i = 0
        while i < e.samples.count {
            t.process(Array(e.samples[i..<min(e.samples.count, i + 4096)]))
            i += 4096
        }
        guard let est = t.estimate else { return Score(beatF: 0, downbeatF: 0, downbeatOffset: nil) }
        let beatF = BeatEvaluation.fMeasure(estimated: est.beatTimes, reference: e.beats.map(\.time))
        let downF = BeatEvaluation.fMeasure(estimated: est.downbeatTimes, reference: e.downbeats)
        var votes = [Int](repeating: 0, count: max(1, e.beatsPerBar))
        for d in est.downbeatTimes {
            guard let near = e.beats.min(by: { abs($0.time - d) < abs($1.time - d) }), abs(near.time - d) <= 0.07,
                  near.position >= 1, near.position <= votes.count else { continue }
            votes[near.position - 1] += 1
        }
        let best = votes.indices.max { votes[$0] < votes[$1] }!
        return Score(beatF: beatF, downbeatF: downF, downbeatOffset: votes[best] > 0 ? best : nil)
    }
}

final class ScoreBox: @unchecked Sendable {
    private let lock = NSLock()
    private var store: [BallroomDataset.Score]
    init(count: Int) { store = Array(repeating: BallroomDataset.Score(beatF: 0, downbeatF: 0, downbeatOffset: nil), count: count) }
    func set(_ i: Int, _ s: BallroomDataset.Score) { lock.lock(); store[i] = s; lock.unlock() }
    var values: [BallroomDataset.Score] { lock.lock(); defer { lock.unlock() }; return store }
}

@Suite(.enabled(if: BallroomDataset.isPresent, "Ballroom dataset absent: run scripts/audio/fetch-ballroom-dataset.sh"))
struct BallroomDatasetEvaluation {
    static let candidates: [(String, [Double])] = [
        ("shipped 1, 0.55, 0.8, 0.55", BeatTracker.rawAccents(.ballroomTango)),
        ("near flat 1, 0.9, 0.95, 0.9", [1, 0.9, 0.95, 0.9]),
        ("1 equals 3: 1, 0.55, 1, 0.55", [1, 0.55, 1, 0.55]),
        ("3 over 1: 0.8, 0.55, 1, 0.55", [0.8, 0.55, 1, 0.55]),
    ]

    @Test func reportTangoDownbeats() throws {
        let all = try BallroomDataset.tangoExcerpts()
        let bars = Dictionary(grouping: all, by: \.beatsPerBar).mapValues(\.count)
        print("ballroom eval: \(all.count) tango excerpts, beats per bar counts \(bars)")
        #expect(all.count > 50)
        let bar = 4
        let usable = all.filter { $0.beatsPerBar == bar }

        // Accent means per bar position from the annotations, per excerpt.
        let accents = usable.map { BallroomDataset.accentMeans($0, bar: bar) }
        func meanOf(_ idx: [Int]) -> [Double] {
            (0..<bar).map { j in idx.map { accents[$0][j] }.reduce(0, +) / Double(max(1, idx.count)) }
        }
        let even = usable.indices.filter { $0 % 2 == 0 }, odd = usable.indices.filter { $0 % 2 == 1 }
        let fitEven = meanOf(even), fitOdd = meanOf(odd), fitAll = meanOf(Array(usable.indices))
        func fmt(_ a: [Double]) -> String { a.map { String(format: "%.3f", $0) }.joined(separator: ", ") }
        print("ballroom eval: accent means all [\(fmt(fitAll))] even [\(fmt(fitEven))] odd [\(fmt(fitOdd))]")
        for (i, e) in usable.enumerated() { print("ballroom accents \(e.name) [\(fmt(accents[i]))]") }
        // The committed copy of these numbers is BallroomTangoMeasuredAccents.swift, refreshed by
        // scripts/audio/update-ballroom-accents.sh from the file written here.
        var gen = "        // Generated by BallroomDatasetEvaluation.reportTangoDownbeats from the dataset; do not edit.\n"
        for (i, e) in usable.enumerated() { gen += "        (\"\(e.name)\", [\(fmt(accents[i]))]),\n" }
        // A convenience file for the update script: a read only dataset folder must not fail the evaluation.
        try? gen.write(to: BallroomDataset.root.appendingPathComponent("tango-accents.generated.txt"), atomically: true, encoding: .utf8)

        // Score every excerpt once per template (in parallel), then aggregate over the subsets.
        func scores(_ w: [Double], harmonicWeight: Double? = nil) -> [BallroomDataset.Score] {
            let box = ScoreBox(count: usable.count)
            DispatchQueue.concurrentPerform(iterations: usable.count) { i in
                box.set(i, BallroomDataset.evaluate(usable[i], accents: w, harmonicWeight: harmonicWeight))
            }
            return box.values
        }
        @discardableResult
        func row(_ label: String, _ sc: [BallroomDataset.Score], _ idx: [Int]) -> (beatF: Double, downF: Double, phaseCorrect: Int) {
            var offsets = [Int](repeating: 0, count: bar + 1)
            var beatF = 0.0, downF = 0.0, tracked = 0, trackedCorrect = 0
            for i in idx {
                let s = sc[i]
                beatF += s.beatF
                downF += s.downbeatF
                offsets[s.downbeatOffset ?? bar] += 1
                if s.beatF >= 0.8 {
                    tracked += 1
                    if s.downbeatOffset == 0 { trackedCorrect += 1 }
                }
            }
            let n = Double(idx.count)
            print(String(format: "ballroom eval row | %@ | n %d | beat F %.3f | downbeat F %.3f | bar phase correct %d/%d (%.1f%%) | among beat F>=0.8: %d/%d | offsets 0,1,2,3,none %@",
                         label, idx.count, beatF / n, downF / n, offsets[0], idx.count, 100 * Double(offsets[0]) / n,
                         trackedCorrect, tracked, offsets.map(String.init).joined(separator: ",")))
            return (beatF / n, downF / n, offsets[0])
        }
        for (c, w) in Self.candidates {
            let sc = scores(w)
            let all = row(c, sc, Array(usable.indices))
            if c == Self.candidates[0].0 {
                // DG-109 and DG-124: the shipped tracker on 86 real excerpts, with the low band vote and the
                // harmonic change vote. Measured: beat F 0.892, downbeat F 0.756, bar phase 73 of 86 (64 of 86
                // and downbeat F 0.673 without the harmonic vote, 58 of 86 and 0.602 with neither). Without the
                // low band vote but with the harmonic one: 68 of 86, halves 32 and 36.
                // The bars sit a little under the measurement so a revert of either vote fails.
                #expect(all.beatF >= 0.87, "beat F \(all.beatF)")
                #expect(all.downF >= 0.74, "downbeat F \(all.downF)")
                #expect(all.phaseCorrect >= 72, "bar phase correct \(all.phaseCorrect) of \(usable.count)")
                // Both halves, so one half cannot carry the other. The harmonic weight was chosen on the even
                // half (measured 32 of 43, 28 without the vote); the odd half is held out (measured 41 of 43,
                // 36 without it).
                #expect(row("\(c) pin even", sc, even).phaseCorrect >= 31)
                #expect(row("\(c) pin odd", sc, odd).phaseCorrect >= 40)
            }
            row("\(c) on odd", sc, odd)
            row("\(c) on even", sc, even)
        }
        // DG-124: the same tracker without the harmonic change vote, for the before and after figures.
        let noHarmony = scores(Self.candidates[0].1, harmonicWeight: 0)
        // The low band vote on its own, pinned per half: with the harmonic vote on, a revert of the low band
        // vote leaves the even half at 32 of 43, so only this row can show it there. Measured 64 of 86,
        // halves 28 and 36; with the low band vote reverted 58 of 86, halves 26 and 32.
        #expect(row("shipped without harmonic vote", noHarmony, Array(usable.indices)).phaseCorrect >= 62)
        #expect(row("shipped without harmonic vote on even", noHarmony, even).phaseCorrect >= 27)
        #expect(row("shipped without harmonic vote on odd", noHarmony, odd).phaseCorrect >= 34)
        row("fitted on even [\(fmt(fitEven))] tested on odd", scores(fitEven), odd)
        row("fitted on odd [\(fmt(fitOdd))] tested on even", scores(fitOdd), even)
    }
}
