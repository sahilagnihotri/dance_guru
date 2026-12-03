import Foundation

/// Beats per minute range and typical value for a style, in the beat unit the app counts.
public struct TempoPrior: Equatable, Sendable {
    public let range: ClosedRange<Double>
    public let typical: Double

    public init(range: ClosedRange<Double>, typical: Double) {
        self.range = range
        self.typical = typical
    }
}

public enum RhythmPattern: String, Codable, CaseIterable, Sendable {
    case tango, milonga, vals
    /// International ballroom tango: four quicks to a bar, played staccato.
    case ballroomTango

    public var beatsPerBar: Int {
        switch self {
        case .tango, .ballroomTango: 4
        case .milonga: 2
        case .vals: 3
        }
    }

    public var tempoPrior: TempoPrior {
        switch self {
        case .tango: TempoPrior(range: 100...140, typical: 120)
        case .milonga: TempoPrior(range: 80...120, typical: 100)
        case .vals: TempoPrior(range: 140...200, typical: 165)
        // 31 to 33 bars a minute (WDSF, ISTD), four quicks a bar.
        case .ballroomTango: TempoPrior(range: 124...132, typical: 128)
        }
    }
}
