import Testing
import DanceGuruKit
@testable import DanceGuru

struct CountingCursorTests {
    @Test func firstCallStartsAtTheCurrentBeat() {
        var cursor = CountingCursor()
        #expect(cursor.window(to: 2.5) == nil, "nothing is due until the cursor has a starting point")
        #expect(cursor.window(to: 3.1) == 2.5..<3.1)
    }

    @Test func windowsFollowOnWithoutGapsOrOverlap() {
        var cursor = CountingCursor()
        _ = cursor.window(to: 0)
        let a = cursor.window(to: 1.2), b = cursor.window(to: 2.4)
        #expect(a == 0..<1.2 && b == 1.2..<2.4)
    }

    @Test func loopWrapRestartsFromTheLoopStart() {
        // A loop over counts 1 to 2 of tango runs beats 0..<4; the clock jumps from 3.9 back to 0.1.
        var cursor = CountingCursor()
        _ = cursor.window(to: 3.5)
        #expect(cursor.window(to: 3.9) == 3.5..<3.9)
        #expect(cursor.window(to: 0.1, loopStart: 0) == 0..<0.1, "beat 0 is spoken again after the wrap")
    }

    @Test func lookAheadWrapsIntoTheLoop() {
        // Loop beats 2..<6: 0.5 beats ahead of 5.8 is 0.3 into the next pass, beat 2.3.
        #expect(abs(CountingCursor.ahead(of: 5.8, by: 0.5, in: 2..<6) - 2.3) < 1e-9)
        #expect(CountingCursor.ahead(of: 3, by: 0.5, in: 2..<6) == 3.5)
    }

    @Test func lookAheadSaysTheLoopStartOnceAndEarly() {
        // Speech runs 0.5 beats ahead over a tango loop of counts 1 to 2 (beats 0..<4) for three passes.
        var cursor = CountingCursor()
        var spokenAt: [(clock: Double, count: Int)] = []
        var beat = 0.0, played = 0.0
        _ = cursor.window(to: CountingCursor.ahead(of: 0, by: 0.5, in: 0..<4) - 0.01)
        while played < 12 {
            let target = CountingCursor.ahead(of: beat, by: 0.5, in: 0..<4)
            if let w = cursor.window(to: target, loopStart: 0) {
                for e in CountingSchedule.events(meter: Style.tango.meter, fromBeat: w.lowerBound, toBeat: w.upperBound) {
                    if let n = e.spokenCount { spokenAt.append((beat, n)) }
                }
            }
            beat += 0.05; played += 0.05
            if beat >= 4 { beat -= 4 }
        }
        #expect(spokenAt.map(\.count) == [2, 1, 2, 1, 2, 1], "count 1 of each next pass is said once, never doubled")
        // Count 1 of the next pass is said 0.5 beats before the wrap, at clock beat 3.5.
        #expect(spokenAt.filter { $0.count == 1 }.allSatisfy { abs($0.clock - 3.5) < 0.06 })
    }

    @Test func resetForgetsThePlace() {
        var cursor = CountingCursor()
        _ = cursor.window(to: 5)
        cursor.reset()
        #expect(cursor.window(to: 6) == nil, "after a pause the beats skipped over are not replayed")
    }

    @Test func endToEndTangoSaysEachCountOnce() {
        // Drive the cursor at 60 fps over one tango phrase: each count 1 to 8 comes out exactly once.
        var cursor = CountingCursor()
        var spoken: [Int] = []
        var beat = 0.0
        _ = cursor.window(to: -0.01)
        while beat < 16 {
            if let w = cursor.window(to: beat) {
                spoken += CountingSchedule.events(meter: Style.tango.meter, fromBeat: w.lowerBound, toBeat: w.upperBound)
                    .compactMap(\.spokenCount)
            }
            beat += 1.0 / 60
        }
        #expect(spoken == Array(1...8))
    }
}
