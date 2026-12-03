/// The dance family. Only tango ships in release 1; the data model keeps room for others.
public enum Dance: String, Codable, Sendable, CaseIterable {
    case tango

    /// The name shown in pickers.
    public var displayName: String {
        switch self {
        case .tango: "Argentine tango"
        }
    }

    /// The styles of this dance, in picker order.
    public var styles: [Style] { Style.allCases.filter { $0.dance == self } }
}

/// A style inside a dance. Milonga and vals are sub-styles of tango.
public enum Style: String, Codable, Sendable, CaseIterable {
    case tango, milonga, vals

    public var dance: Dance { .tango }

    /// The name shown in pickers.
    public var displayName: String {
        switch self {
        case .tango: "Tango"
        case .milonga: "Milonga"
        case .vals: "Vals"
        }
    }

    /// Musical time for this style, exactly as the design's "Musical time" table.
    public var meter: Meter {
        switch self {
        case .tango:   Meter(beatsPerBar: 4, beatsPerCount: 2, strongBeatsInBar: [0, 2], barsPerPhrase: 4)
        case .milonga: Meter(beatsPerBar: 2, beatsPerCount: 2, strongBeatsInBar: [0], barsPerPhrase: 8)
        case .vals:    Meter(beatsPerBar: 3, beatsPerCount: 3, strongBeatsInBar: [0], barsPerPhrase: 8)
        }
    }
}

public enum Level: String, Codable, Sendable, CaseIterable, Comparable {
    case beginner, intermediate, advanced

    private var rank: Int {
        switch self {
        case .beginner: 0
        case .intermediate: 1
        case .advanced: 2
        }
    }

    /// The name shown in pickers.
    public var displayName: String { rawValue.capitalized }

    public static func < (lhs: Level, rhs: Level) -> Bool { lhs.rank < rhs.rank }
}

public enum Role: String, Codable, Sendable, CaseIterable {
    case leader, follower
}

public enum Foot: String, Codable, Sendable, CaseIterable {
    case left, right

    public var other: Foot { self == .left ? .right : .left }
}
