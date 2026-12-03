import Testing
@testable import DanceGuruAudio

struct BeatEvaluationTests {
    @Test func fMeasurePerfectIsOne() {
        let beats = [0.5, 1.0, 1.5, 2.0]
        #expect(BeatEvaluation.fMeasure(estimated: beats, reference: beats) == 1)
    }

    @Test func fMeasureKnownCase() {
        // reference 4 beats, estimate has 3 hits within 70 ms, one miss (3.5 vs 3.0), one extra (5.0).
        // precision 3/5, recall 3/4, F = 2*0.6*0.75/1.35 = 2/3.
        let ref = [1.0, 2.0, 3.0, 4.0]
        let est = [1.02, 1.98, 3.5, 4.05, 5.0]
        let f = BeatEvaluation.fMeasure(estimated: est, reference: ref)
        #expect(abs(f - 2.0 / 3.0) < 1e-9)
    }

    @Test func fMeasureEmptyAndOutsideTolerance() {
        #expect(BeatEvaluation.fMeasure(estimated: [], reference: [1]) == 0)
        #expect(BeatEvaluation.fMeasure(estimated: [1.1], reference: [1.0]) == 0)
        #expect(BeatEvaluation.fMeasure(estimated: [1.06], reference: [1.0]) == 1)
    }

    @Test func patternMetadata() {
        #expect(RhythmPattern.allCases.map(\.beatsPerBar) == [4, 2, 3, 4])
        #expect(RhythmPattern.ballroomTango.tempoPrior.range == 124...132, "31 to 33 bars a minute, four quicks a bar")
        #expect(RhythmPattern.vals.tempoPrior.range == 140...200)
    }
}
