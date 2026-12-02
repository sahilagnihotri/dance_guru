import Foundation
import Testing
@testable import DanceGuruAudio

struct BeatGridTests {
    /// 120 BPM, beats every 0.5 s from 0.5 s, the first downbeat on the third beat (1.5 s).
    static let grid = BeatGrid(bpm: 120, beatTimes: [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0],
                               downbeatTimes: [1.5, 3.5], confidence: 0.8, durationSeconds: 6)

    @Test func beatIsZeroAtTheFirstDownbeat() throws {
        let g = Self.grid
        #expect(try #require(g.beat(atSeconds: 1.5)) == 0)
        #expect(try #require(g.beat(atSeconds: 2.0)) == 1)
        #expect(abs(try #require(g.beat(atSeconds: 2.25)) - 1.5) < 1e-9)
        #expect(try #require(g.beat(atSeconds: 3.5)) == 4)
        #expect(g.firstDownbeat == 1.5)
    }

    @Test func beatIsNegativeBeforeTheFirstDownbeatAndExtendsAtTheTempo() throws {
        let g = Self.grid
        #expect(try #require(g.beat(atSeconds: 0.5)) == -2)
        // Before the first beat: 0.5 s earlier at 120 BPM is one more beat back.
        #expect(abs(try #require(g.beat(atSeconds: 0)) - -3) < 1e-9)
        // After the last beat (5.0 s, beat 7): one second later is two beats on.
        #expect(abs(try #require(g.beat(atSeconds: 6)) - 9) < 1e-9)
    }

    @Test func aMissedBeatKeepsTheCount() throws {
        // The tracker skipped the beat at 2.0 s; the count after it must not slip by one.
        let g = BeatGrid(bpm: 120, beatTimes: [1.0, 1.5, 2.5, 3.0], downbeatTimes: [1.0],
                         confidence: 0.8, durationSeconds: 4)
        #expect(abs(try #require(g.beat(atSeconds: 2.5)) - 3) < 1e-9)
        #expect(abs(try #require(g.beat(atSeconds: 2.0)) - 2) < 1e-9)
    }

    @Test func noDownbeatCountsFromTheFirstBeat() throws {
        let g = BeatGrid(bpm: 120, beatTimes: [1.0, 1.5, 2.0], downbeatTimes: [], confidence: 0.8, durationSeconds: 3)
        #expect(try #require(g.beat(atSeconds: 1.0)) == 0)
        #expect(g.firstDownbeat == 1.0)
    }

    @Test func anEmptyGridHasNoBeat() {
        let g = BeatGrid.empty(durationSeconds: 20)
        #expect(g.beat(atSeconds: 3) == nil)
        #expect(g.firstDownbeat == nil)
        #expect(!g.isUsable)
    }

    @Test func usableNeedsEightBeatsAndConfidence() {
        #expect(Self.grid.isUsable)
        var low = Self.grid
        low.confidence = 0.29
        #expect(!low.isUsable)
        let few = BeatGrid(bpm: 120, beatTimes: [0.5, 1, 1.5, 2, 2.5, 3, 3.5], downbeatTimes: [0.5],
                           confidence: 0.9, durationSeconds: 4)
        #expect(!few.isUsable)
    }

    @Test func jsonRoundTrips() throws {
        let data = try Self.grid.encoded()
        let back = try #require(BeatGrid.decode(data))
        #expect(back == Self.grid)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("\"version\":1"))
        #expect(json.contains("\"beatTimes\""))
    }

    @Test func aNewerFormatIsNotMisread() throws {
        var newer = Self.grid
        newer.version = BeatGrid.formatVersion + 1
        let data = try JSONEncoder().encode(newer)
        #expect(BeatGrid.decode(data) == nil, "a grid from a newer app is analysed again, not misread")
        #expect(BeatGrid.decode(Data("not json".utf8)) == nil)
    }
}
