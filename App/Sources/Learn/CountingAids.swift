import AVFoundation
import CoreHaptics
import DanceGuruKit

/// Hands out each stretch of beats once: every call returns the beats reached since the last call.
struct CountingCursor: Equatable {
    private var last: Double?

    /// The window from the previous beat to `beat`. When the clock jumps back (a loop wraps), the
    /// window restarts at `loopStart` so the loop's first beat is counted again. Nil on the first call.
    mutating func window(to beat: Double, loopStart: Double = 0) -> Range<Double>? {
        defer { last = beat }
        guard let last else { return nil }
        if beat < last { return min(loopStart, beat)..<beat }
        return last..<beat
    }

    /// The beat `beats` ahead at this pace, wrapped back into the loop the way playback wraps.
    static func ahead(of beat: Double, by beats: Double, in loop: Range<Double>) -> Double {
        let length = loop.upperBound - loop.lowerBound
        let target = beat + beats
        guard length > 0, target >= loop.upperBound else { return target }
        return loop.lowerBound + (target - loop.upperBound).truncatingRemainder(dividingBy: length)
    }

    /// Forget the place, after a pause or a seek, so skipped beats are not replayed.
    mutating func reset() { last = nil }
}

/// Spoken counts and haptic taps on the beat. The voice is triggered ahead of the beat by its measured
/// start latency; taps fire on the beat.
@MainActor
final class CountingAids: NSObject, AVSpeechSynthesizerDelegate {
    var speakCounts = true
    var hapticTaps = true

    private let voice = AVSpeechSynthesizer()
    private var engine: CHHapticEngine?
    private var speechCursor = CountingCursor()
    private var tapCursor = CountingCursor()
    /// Seconds from asking to speak until speech starts, smoothed. Starts at a typical value.
    private(set) var speechLatency: Double = 0.15
    private var askedAt: Date?

    override init() {
        super.init()
        voice.delegate = self
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            engine = try? CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
        }
    }

    /// Call every frame while playing. `beatsPerSecond` is the clock's tempo times its speed.
    func tick(beat: Double, beatsPerSecond: Double, meter: Meter, loop: Range<Double>) {
        let spokenTarget = CountingCursor.ahead(of: beat, by: speechLatency * beatsPerSecond, in: loop)
        if speakCounts, let w = speechCursor.window(to: spokenTarget, loopStart: loop.lowerBound) {
            for e in CountingSchedule.events(meter: meter, fromBeat: w.lowerBound, toBeat: w.upperBound) {
                if let n = e.spokenCount { say(n) }
            }
        }
        if hapticTaps, let w = tapCursor.window(to: beat, loopStart: loop.lowerBound),
           CountingSchedule.events(meter: meter, fromBeat: w.lowerBound, toBeat: w.upperBound).contains(where: \.haptic) {
            tap()
        }
    }

    /// Call on pause, seek or role change of the loop, so nothing that was skipped fires late.
    func reset() {
        speechCursor.reset()
        tapCursor.reset()
        voice.stopSpeaking(at: .immediate)
    }

    private func say(_ count: Int) {
        voice.stopSpeaking(at: .immediate)
        let u = Self.utterance(count)
        askedAt = Date()
        voice.speak(u)
    }

    /// The spoken count, silent in test runs (it still plays, so its timing is still measured).
    static func utterance(_ count: Int, muted: Bool = TestAudio.muted) -> AVSpeechUtterance {
        let u = AVSpeechUtterance(string: "\(count)")
        u.rate = AVSpeechUtteranceMaximumSpeechRate * 0.6
        if muted { u.volume = 0 }
        return u
    }

    private func tap() {
        guard let engine else { return }
        let event = CHHapticEvent(eventType: .hapticTransient, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6),
        ], relativeTime: 0)
        do {
            try engine.start()
            try engine.makePlayer(with: CHHapticPattern(events: [event], parameters: [])).start(atTime: 0)
        } catch {
            self.engine = nil
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let started = Date()
        Task { @MainActor in self.recordStart(at: started) }
    }

    private func recordStart(at started: Date) {
        guard let askedAt else { return }
        self.askedAt = nil
        let measured = started.timeIntervalSince(askedAt)
        guard measured > 0, measured < 1 else { return }
        speechLatency = speechLatency * 0.7 + measured * 0.3
    }
}
