import Foundation
import Testing
@testable import DanceGuruAudio

struct TapTempoTests {
    @Test func tapTempoFromFourTaps() throws {
        var t = TapTempo()
        for time in [0.1, 0.6, 1.1, 1.6] { t.tap(at: time) }
        #expect(abs(try #require(t.bpm) - 120) < 0.01)
        #expect(abs(try #require(t.phase) - 0.1) < 1e-9)
    }

    @Test func needsThreeTaps() {
        var t = TapTempo()
        #expect(t.bpm == nil && t.phase == nil)
        t.tap(at: 0)
        t.tap(at: 0.5)
        #expect(t.bpm == nil)
        t.tap(at: 1.0)
        #expect(t.bpm != nil)
    }

    @Test func jitteredTapsStayWithinThreePercent() throws {
        var t = TapTempo()
        let jitter = [0.012, -0.015, 0.01, -0.008, 0.014, -0.011, 0.009, -0.013]
        for (i, j) in jitter.enumerated() { t.tap(at: 0.4 + Double(i) * 0.6 + j) }
        let bpm = try #require(t.bpm)
        #expect(abs(bpm - 100) / 100 < 0.03)
    }

    @Test func longGapStartsOver() {
        var t = TapTempo()
        for time in [0.0, 0.5, 1.0, 1.5] { t.tap(at: time) }
        t.tap(at: 10.0)
        #expect(t.bpm == nil)
        t.tap(at: 10.4)
        t.tap(at: 10.8)
        #expect(abs(t.bpm! - 150) < 0.01)
    }

    @Test func ignoresNonIncreasingTaps() {
        var t = TapTempo()
        for time in [0.0, 0.5, 0.5, 0.3, 1.0] { t.tap(at: time) }
        #expect(t.taps == [0.0, 0.5, 1.0])
    }
}

struct TapCorrectionTests {
    /// Tango clicks at 120 BPM; the tracker locks to 120. The user then taps at 60 BPM ("count in half time").
    @Test func correctWithTapsOverridesTempo() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 16)   // 32 s
        let sr = 44100.0
        func fed(until seconds: Double, tracker: BeatTracker, from: inout Int) {
            let end = min(r.samples.count, Int(seconds * sr))
            var i = from
            while i < end {
                let e = min(end, i + 4096)
                tracker.process(Array(r.samples[i..<e]))
                i = e
            }
            from = end
        }
        // Control without taps stays at 120.
        let control = BeatTracker(sampleRate: sr, pattern: .tango)
        var cpos = 0
        fed(until: 20, tracker: control, from: &cpos)
        fed(until: 30, tracker: control, from: &cpos)
        #expect(abs(try #require(control.estimate).bpm - 120) / 120 < 0.03)

        let t = BeatTracker(sampleRate: sr, pattern: .tango)
        var pos = 0
        fed(until: 20, tracker: t, from: &pos)
        #expect(abs(try #require(t.estimate).bpm - 120) / 120 < 0.03)
        // Taps on the soft beats 2 and 4 (t = 1.0, 2.0, ...), 60 BPM.
        t.correct(withTaps: [17.0, 18.0, 19.0, 20.0])
        fed(until: 30, tracker: t, from: &pos)
        let e = try #require(t.estimate)
        #expect(abs(e.bpm - 60) / 60 < 0.03)
        // The tracker follows the tapped phase: recent beats sit on whole seconds, not on half seconds.
        let recent = e.beatTimes.filter { $0 > 22 }
        #expect(recent.count >= 5)
        #expect(recent.allSatisfy { abs($0 - $0.rounded()) < 0.07 })
    }

    @Test func tooFewTapsLeaveEstimateUnchanged() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 8)
        let t = TrackerHelpers.run(r.samples, pattern: .tango)
        let before = try #require(t.estimate)
        t.correct(withTaps: [1.0, 1.5])
        #expect(t.estimate == before)
        t.correct(withTaps: [1.0, 1.5, 9.0, 9.2])   // a long gap leaves only two usable taps
        #expect(t.estimate == before)
    }

    @Test func tapsBeforeAnyAudioStillGiveAnEstimate() throws {
        let t = BeatTracker(sampleRate: 44100, pattern: .tango)
        t.correct(withTaps: [0.5, 1.0, 1.5, 2.0])
        let e = try #require(t.estimate)
        #expect(abs(e.bpm - 120) < 0.5)
    }
}
