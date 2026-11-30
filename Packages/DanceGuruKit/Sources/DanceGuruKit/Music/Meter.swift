/// Where a beat falls in the dancer's counting: count 1 to 8 inside a phrase.
public struct CountPosition: Equatable, Sendable {
    /// 1...countsPerPhrase
    public var count: Int
    /// Progress through the count, 0..<1
    public var fraction: Double
    /// 0-based phrase index
    public var phrase: Int

    public init(count: Int, fraction: Double, phrase: Int) {
        self.count = count
        self.fraction = fraction
        self.phrase = phrase
    }
}

/// Musical time for one style. A "count" is one slow step; a phrase is always 8 counts.
public struct Meter: Equatable, Sendable {
    public let beatsPerBar: Int
    /// Beats in one count (one slow step).
    public let beatsPerCount: Double
    /// 0-based beat indices inside a bar that are strong.
    public let strongBeatsInBar: [Int]
    public let barsPerPhrase: Int
    public let countsPerPhrase: Int

    public init(beatsPerBar: Int, beatsPerCount: Double, strongBeatsInBar: [Int], barsPerPhrase: Int, countsPerPhrase: Int = 8) {
        self.beatsPerBar = beatsPerBar
        self.beatsPerCount = beatsPerCount
        self.strongBeatsInBar = strongBeatsInBar
        self.barsPerPhrase = barsPerPhrase
        self.countsPerPhrase = countsPerPhrase
    }

    public var beatsPerPhrase: Double { Double(beatsPerBar * barsPerPhrase) }

    /// The count position at a beat measured from the start of phrase 0. Negative beats clamp to 0.
    public func position(atBeat beat: Double) -> CountPosition {
        let b = max(0, beat)
        let phrase = Int((b / beatsPerPhrase).rounded(.down))
        let inPhrase = b - Double(phrase) * beatsPerPhrase
        let countsIn = inPhrase / beatsPerCount
        let countIndex = min(countsPerPhrase - 1, Int(countsIn.rounded(.down)))
        return CountPosition(count: countIndex + 1, fraction: countsIn - Double(countIndex), phrase: phrase)
    }

    /// Whether the beat with this index (0-based, from the start of bar 0) is a strong beat.
    public func isStrong(beatIndex: Int) -> Bool {
        let inBar = ((beatIndex % beatsPerBar) + beatsPerBar) % beatsPerBar
        return strongBeatsInBar.contains(inBar)
    }
}
