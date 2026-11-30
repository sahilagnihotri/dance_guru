import Testing
@testable import DanceGuruKit

struct SingleStepSequenceTests {
    @Test func singleStepPlaysOnceFromTheOrigin() throws {
        let basic = try #require(try StepLibrary.loadBundled().first { $0.id == "tango.basic8" })
        let seq = PracticeSequence.single(basic)
        #expect(seq.style == .tango)
        #expect(seq.placed == [PlacedStep(step: basic, startBeat: 0, offset: .zero)])
        #expect(seq.durationBeats == basic.durationBeats && seq.durationBeats > 0)
    }
}
