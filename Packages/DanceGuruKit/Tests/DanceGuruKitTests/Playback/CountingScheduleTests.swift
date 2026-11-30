import Testing
@testable import DanceGuruKit

@Suite("Spoken counts and haptic taps")
struct CountingScheduleTests {
    @Test func hapticsOnlyOnStrongBeats() {
        // Tango 4/4 is strong on beats 1 and 3 of the bar; vals 3/4 only on beat 1.
        let tango = CountingSchedule.events(meter: Style.tango.meter, fromBeat: 0, toBeat: 8)
        #expect(tango.filter(\.haptic).map(\.beat) == [0, 2, 4, 6])
        let vals = CountingSchedule.events(meter: Style.vals.meter, fromBeat: 0, toBeat: 9)
        #expect(vals.filter(\.haptic).map(\.beat) == [0, 3, 6])
        #expect(vals.count == 9, "every beat gets an event, tapped or not")
    }

    @Test func countsAreSpokenOnceEachOnTheCountStart() {
        // Tango: a count is 2 beats, so 1 to 8 over a 16 beat phrase, then 1 again.
        let tango = CountingSchedule.events(meter: Style.tango.meter, fromBeat: 0, toBeat: 18)
        #expect(tango.compactMap(\.spokenCount) == [1, 2, 3, 4, 5, 6, 7, 8, 1])
        #expect(tango.filter { $0.spokenCount != nil }.map(\.beat) == [0, 2, 4, 6, 8, 10, 12, 14, 16])
        // Vals: a count is a 3 beat bar.
        let vals = CountingSchedule.events(meter: Style.vals.meter, fromBeat: 0, toBeat: 9)
        #expect(vals.filter { $0.spokenCount != nil }.map(\.beat) == [0, 3, 6])
    }

    @Test func windowIsHalfOpenSoTicksNeverRepeatABeat() {
        // Consecutive ticks pass [a, b) then [b, c): beat 4 must come exactly once.
        let m = Style.tango.meter
        let joined = CountingSchedule.events(meter: m, fromBeat: 1.5, toBeat: 4)
            + CountingSchedule.events(meter: m, fromBeat: 4, toBeat: 6.2)
        #expect(joined.map(\.beat) == [2, 3, 4, 5, 6])
        #expect(CountingSchedule.events(meter: m, fromBeat: 3, toBeat: 3).isEmpty)
        #expect(CountingSchedule.events(meter: m, fromBeat: 5, toBeat: 3).isEmpty)
    }
}
