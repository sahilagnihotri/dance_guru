import Testing
@testable import DanceGuruKit

@Suite("Practice session: listen, lock, pause")
struct PracticeSessionTests {
    /// Music at `bpm` with beat 0 at time 0 and a downbeat every `perBar` beats, as heard up to `now`.
    static func reading(now: Double, bpm: Double = 120, confidence: Double, perBar: Int = 4) -> TrackerReading {
        let period = 60 / bpm
        let beats = stride(from: 0.0, through: now, by: period).map { $0 }
        let downs = beats.enumerated().filter { $0.offset % perBar == 0 }.map(\.element)
        return TrackerReading(time: now, bpm: bpm, beatTimes: beats, downbeatTimes: downs, confidence: confidence)
    }

    /// Feeds readings every 0.1 s from `from` to `to`.
    static func feed(_ s: inout PracticeSession, from: Double, to: Double, bpm: Double = 120, confidence: Double) {
        var t = from
        while t <= to + 1e-9 {
            s.update(reading(now: t, bpm: bpm, confidence: confidence))
            t += 0.1
        }
    }

    @Test func locksOnlyAfterConfidenceHolds() {
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 1.5, confidence: 0.9)
        #expect(s.state == .listening, "1.5 s of confidence is not yet enough")
        Self.feed(&s, from: 1.6, to: 2.2, confidence: 0.9)
        #expect(s.state == .locked)
    }

    @Test func aDipBeforeLockingRestartsTheHold() {
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 1.5, confidence: 0.9)
        s.update(Self.reading(now: 1.6, confidence: 0.4))
        Self.feed(&s, from: 1.7, to: 3.0, confidence: 0.9)
        #expect(s.state == .listening, "the 2 s hold starts again after the dip")
        Self.feed(&s, from: 3.1, to: 3.8, confidence: 0.9)
        #expect(s.state == .locked)
    }

    @Test func startsOnTheNextDownbeat() throws {
        // 120 BPM in 4/4: downbeats every 2 s. Locked at 2.0 s, so the figures start at the downbeat at 4.0 s.
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 2.0, confidence: 0.9)
        #expect(s.state == .locked)
        let start = try #require(s.startTime)
        #expect(abs(start - 4.0) < 1e-6)
        #expect(try #require(s.beat(at: 4.0)) == 0)
        #expect(abs(try #require(s.beat(at: 5.0)) - 2) < 1e-6, "two beats a second at 120 BPM")
        #expect(try #require(s.beat(at: 3.0)) < 0, "before the start the figures wait")
    }

    @Test func pausesWhenConfidenceDrops() {
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 6, confidence: 0.9)
        #expect(s.state == .locked)
        s.update(Self.reading(now: 6.1, confidence: 0.25))
        #expect(s.state == .paused)
        #expect(s.beat(at: 6.2) == nil, "paused figures do not move")
    }

    @Test func neverPausesOnBeatCountAlone() {
        // DG-6: when the music stops the tracker's beats stop too, but only confidence may pause.
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 6, confidence: 0.9)
        let frozen = Self.reading(now: 6, confidence: 0.9)
        for t in stride(from: 6.1, through: 9, by: 0.1) {
            s.update(TrackerReading(time: t, bpm: 120, beatTimes: frozen.beatTimes,
                                    downbeatTimes: frozen.downbeatTimes, confidence: 0.8))
        }
        #expect(s.state == .locked)
    }

    @Test func resumesOnANewDownbeatAfterAPause() throws {
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 6, confidence: 0.9)
        Self.feed(&s, from: 6.1, to: 8, confidence: 0.1)
        #expect(s.state == .paused)
        Self.feed(&s, from: 8.1, to: 10.2, confidence: 0.9)
        #expect(s.state == .locked)
        let start = try #require(s.startTime)
        #expect(start >= 10.1 && abs(start.truncatingRemainder(dividingBy: 2)) < 1e-6, "restarts on a bar line")
        #expect(try #require(s.beat(at: start)) == 0, "the sequence starts over from its beginning")
    }

    @Test func followsTempoDriftWithoutRenumbering() throws {
        // Locked at 120 BPM, then the music speeds up to 126: beats keep their numbers and land on the music.
        var s = PracticeSession()
        Self.feed(&s, from: 0, to: 4, confidence: 0.9)
        let start = try #require(s.startTime)
        let period = 60.0 / 126
        // Beat grid after 4.0 s at the new tempo, continuing from the beat at 4.0 s.
        let later = (0...20).map { 4.0 + Double($0) * period }
        s.update(TrackerReading(time: later.last!, bpm: 126, beatTimes: later, downbeatTimes: [], confidence: 0.9))
        let beat = try #require(s.beat(at: later.last!))
        #expect(abs(beat - 20) < 1e-6, "beat 20 after the start, at the new tempo")
        #expect(start == 4.0)
    }
}
