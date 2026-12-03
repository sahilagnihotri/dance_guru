/// The dance family, in picker order: Argentine tango first, then ballroom (International) tango.
public enum Dance: String, Codable, Sendable, CaseIterable {
    case tango
    case ballroom

    /// The name shown in pickers.
    public var displayName: String {
        switch self {
        case .tango: "Argentine tango"
        case .ballroom: "Ballroom"
        }
    }

    /// The styles of this dance, in picker order.
    public var styles: [Style] { Style.allCases.filter { $0.dance == self } }
}

/// A style inside a dance. Milonga and vals are sub-styles of Argentine tango. Ballroom tango is the
/// International (ISTD and WDSF) standard dance; its raw value names its dance, so its step ids and steps
/// folder start with "ballroom".
public enum Style: String, Codable, Sendable, CaseIterable {
    case tango, milonga, vals
    case ballroomTango = "ballroom.tango"

    public var dance: Dance {
        switch self {
        case .tango, .milonga, .vals: .tango
        case .ballroomTango: .ballroom
        }
    }

    /// The name shown in pickers. Unique within the style's dance only: both dances have a "Tango".
    public var displayName: String {
        switch self {
        case .tango: "Tango"
        case .milonga: "Milonga"
        case .vals: "Vals"
        case .ballroomTango: "Tango"
        }
    }

    /// The folder under Resources/steps that holds this style's step files: the raw value up to its first
    /// dot, so "ballroom.tango" lives in steps/ballroom.
    public var stepsFolder: String { String(rawValue.prefix { $0 != "." }) }

    /// Musical time for this style, exactly as the design's "Musical time" table.
    public var meter: Meter {
        switch self {
        case .tango:   Meter(beatsPerBar: 4, beatsPerCount: 2, strongBeatsInBar: [0, 2], barsPerPhrase: 4)
        case .milonga: Meter(beatsPerBar: 2, beatsPerCount: 2, strongBeatsInBar: [0], barsPerPhrase: 8)
        case .vals:    Meter(beatsPerBar: 3, beatsPerCount: 3, strongBeatsInBar: [0], barsPerPhrase: 8)
        // ISTD writes ballroom tango in 2/4 with slow = 1 beat; US sources count 4/4 with slow = 2 beats.
        // It is the same music: two slows to a bar. One app beat is one quick, so a slow is one count of 2
        // beats, as in Argentine tango (agent-notes/ballroom-research.md).
        case .ballroomTango: Meter(beatsPerBar: 4, beatsPerCount: 2, strongBeatsInBar: [0, 2], barsPerPhrase: 4)
        }
    }

    /// The competition tempo range in app beats (quicks) a minute. Ballroom tango is danced at 31 to 33
    /// bars a minute (WDSF, ISTD), 124 to 132 quicks. Nil where the app has no sourced range.
    public var tempoRangeBPM: ClosedRange<Double>? {
        switch self {
        case .ballroomTango: 124...132
        case .tango, .milonga, .vals: nil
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
