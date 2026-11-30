import Testing
@testable import DanceGuruKit

@Suite("Musical time per style")
struct MeterTests {
    @Test func tangoMeterMatchesDesign() {
        let m = Style.tango.meter
        #expect(m.beatsPerBar == 4)
        #expect(m.beatsPerCount == 2)
        #expect(m.strongBeatsInBar == [0, 2])
        #expect(m.barsPerPhrase == 4)
        #expect(m.countsPerPhrase == 8)
        #expect(m.beatsPerPhrase == 16)
    }

    @Test func milongaMeterMatchesDesign() {
        let m = Style.milonga.meter
        #expect(m.beatsPerBar == 2)
        #expect(m.beatsPerCount == 2)
        #expect(m.strongBeatsInBar == [0])
        #expect(m.barsPerPhrase == 8)
        #expect(m.beatsPerPhrase == 16)
    }

    @Test func valsMeterMatchesDesign() {
        let m = Style.vals.meter
        #expect(m.beatsPerBar == 3)
        #expect(m.beatsPerCount == 3)
        #expect(m.strongBeatsInBar == [0])
        #expect(m.barsPerPhrase == 8)
        #expect(m.beatsPerPhrase == 24)
    }

    @Test func countsFillPhraseExactlyInEveryStyle() {
        for style in Style.allCases {
            let m = style.meter
            #expect(m.beatsPerCount * Double(m.countsPerPhrase) == m.beatsPerPhrase, "\(style)")
        }
    }

    @Test func positionLastCountOfMilonga() {
        // Milonga: 2 beats per count, so count 8 starts at beat 14 and beat 9 is in count 5.
        #expect(Style.milonga.meter.position(atBeat: 15) == CountPosition(count: 8, fraction: 0.5, phrase: 0))
        #expect(Style.milonga.meter.position(atBeat: 9) == CountPosition(count: 5, fraction: 0.5, phrase: 0))
    }

    @Test func positionAtStartIsCountOne() {
        #expect(Style.tango.meter.position(atBeat: 0) == CountPosition(count: 1, fraction: 0, phrase: 0))
    }

    @Test func positionWrapsIntoNextPhrase() {
        // Tango: 16 beats per phrase, 2 beats per count. Beat 17 is 1 beat into phrase 1.
        #expect(Style.tango.meter.position(atBeat: 17) == CountPosition(count: 1, fraction: 0.5, phrase: 1))
    }

    @Test func positionLastCountOfVals() {
        // Vals: count 8 starts at beat 21.
        #expect(Style.vals.meter.position(atBeat: 22.5) == CountPosition(count: 8, fraction: 0.5, phrase: 0))
    }

    @Test func strongBeats() {
        let m = Style.tango.meter
        #expect(m.isStrong(beatIndex: 0))
        #expect(!m.isStrong(beatIndex: 1))
        #expect(m.isStrong(beatIndex: 2))
        #expect(!m.isStrong(beatIndex: 3))
        #expect(m.isStrong(beatIndex: 4))
        #expect(Style.vals.meter.isStrong(beatIndex: 3))
        #expect(!Style.vals.meter.isStrong(beatIndex: 4))
    }

    @Test func footOther() {
        #expect(Foot.left.other == .right)
        #expect(Foot.right.other == .left)
    }

    @Test func levelsAreOrdered() {
        #expect(Level.beginner < .intermediate)
        #expect(Level.intermediate < .advanced)
    }
}
