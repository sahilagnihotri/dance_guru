import Foundation
import Testing
@testable import DanceGuruAudio

struct PerformanceTests {
    /// 10 s of audio, fed in 4096-sample chunks like a microphone tap, must process in under 0.5 s.
    /// The time bar only applies to release builds (debug builds are unoptimised).
    @Test func processingIsRealtimeFast() throws {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 6)   // 12 s
        let samples = Array(r.samples[0..<(44100 * 10)])
        let tracker = BeatTracker(sampleRate: 44100, pattern: .tango)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            var i = 0
            while i < samples.count {
                tracker.process(Array(samples[i..<min(samples.count, i + 4096)]))
                i += 4096
            }
        }
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        #expect(tracker.estimate != nil)
        #if !DEBUG
        #expect(seconds < 0.5)
        #endif
    }
}
