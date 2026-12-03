import Testing
@testable import DanceGuruAudio

struct RhythmSynthTests {
    @Test func synthBeatTimesMatchTempo() {
        for pattern in RhythmPattern.allCases {
            let r = RhythmSynth.render(pattern: pattern, bpm: 120, bars: 4, sampleRate: 44100)
            #expect(r.beatTimes.count == 4 * pattern.beatsPerBar)
            for (a, b) in zip(r.beatTimes, r.beatTimes.dropFirst()) {
                #expect(abs((b - a) - 0.5) < 1e-9)
            }
            #expect(r.downbeatTimes.count == 4)
            #expect(r.downbeatTimes == stride(from: 0, to: r.beatTimes.count, by: pattern.beatsPerBar).map { r.beatTimes[$0] })
            #expect(Double(r.samples.count) / 44100 > r.beatTimes.last!)
        }
    }

    private func peak(_ r: RenderedRhythm, at t: Double) -> Float {
        let s = Int(t * 44100)
        return r.samples[s..<(s + 2000)].map { abs($0) }.max() ?? 0
    }

    @Test func tangoAccentsBeatsOneAndThree() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 2)
        let p = r.beatTimes.prefix(4).map { peak(r, at: $0) }
        #expect(p[0] > p[1] * 1.5)
        #expect(p[2] > p[3] * 1.2)
        #expect(p[0] > p[2] * 1.15)
    }

    /// DG-66: ballroom tango is staccato. Every quick sounds, beats 1 and 3 (the bar's two slows) are
    /// marked, and each hit is gone 20 ms after it starts, where the Argentine tango click still rings.
    @Test func ballroomTangoIsStaccatoAndMarksTheSlows() {
        let r = RhythmSynth.render(pattern: .ballroomTango, bpm: 128, bars: 2)
        #expect(r.beatTimes.count == 8 && r.downbeatTimes.count == 2)
        let p = r.beatTimes.prefix(4).map { peak(r, at: $0) }
        #expect(p.allSatisfy { $0 > 0.1 }, "every quick sounds: \(p)")
        #expect(p[0] > p[1] * 1.5)
        #expect(p[2] > p[3] * 1.2)
        func tail(_ r: RenderedRhythm) -> Float {
            let s = Int((r.beatTimes[0] + 0.02) * 44100)
            return r.samples[s..<(s + 441)].map { abs($0) }.max() ?? 0
        }
        let argentine = RhythmSynth.render(pattern: .tango, bpm: 128, bars: 2)
        #expect(tail(r) < 0.05, "ballroom hit still sounding 20 ms on: \(tail(r))")
        #expect(tail(argentine) > 0.2, "the Argentine click rings: \(tail(argentine))")
        #expect(RhythmPattern.ballroomTango.tempoPrior == TempoPrior(range: 124...132, typical: 128))
    }

    @Test func valsAccentsOnlyBeatOne() {
        let r = RhythmSynth.render(pattern: .vals, bpm: 160, bars: 2)
        let p = r.beatTimes.prefix(3).map { peak(r, at: $0) }
        #expect(p[0] > p[1] * 1.5)
        #expect(p[0] > p[2] * 1.5)
    }

    @Test func milongaHasHabaneraOnsetBetweenBeats() {
        let r = RhythmSynth.render(pattern: .milonga, bpm: 100, bars: 2)
        // Sixteenth after the dotted eighth: 0.75 beat after beat 1.
        let t = r.beatTimes[0] + 0.75 * 0.6
        #expect(peak(r, at: t) > 0.1)
        // Between the first click's decay and the 0.75 onset the signal is quiet.
        let quietStart = Int((r.beatTimes[0] + 0.3 * 0.6) * 44100)
        #expect(r.samples[quietStart..<(quietStart + 2000)].allSatisfy { abs($0) < 0.01 })
    }

    @Test func silentBeforeFirstBeat() {
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 1)
        #expect(r.samples[0..<Int(0.4 * 44100)].allSatisfy { $0 == 0 })
    }

    @Test func loopIsExactlyWholeBarsWithBeatZeroAtTheStart() {
        // Tango at 120 BPM, 2 bars: 8 beats of 0.5 s is 4 s, 176400 samples, so repeating it keeps time.
        let r = RhythmSynth.renderLoop(pattern: .tango, bpm: 120, bars: 2)
        #expect(r.samples.count == 176_400)
        #expect(r.beatTimes.first == 0 && r.beatTimes.count == 8)
        #expect(r.downbeatTimes == [0, 2])
        let first = r.samples.prefix(441).map { abs($0) }.max() ?? 0
        #expect(first > 0.1, "the downbeat sounds at once, no lead-in")
    }
}
