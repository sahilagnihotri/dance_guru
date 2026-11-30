import Foundation

/// Tempo and phase from a user tapping along. Needs three taps; a gap of more than two seconds starts over.
public struct TapTempo: Equatable, Sendable {
    public static let maxGap = 2.0
    public static let maxTaps = 8

    public private(set) var taps: [Double] = []

    public init() {}

    public mutating func tap(at time: Double) {
        if let last = taps.last {
            if time <= last { return }
            if time - last > Self.maxGap { taps.removeAll() }
        }
        taps.append(time)
        if taps.count > Self.maxTaps { taps.removeFirst(taps.count - Self.maxTaps) }
    }

    /// Mean beat period in seconds over the kept taps.
    var period: Double? {
        guard taps.count >= 3 else { return nil }
        return (taps[taps.count - 1] - taps[0]) / Double(taps.count - 1)
    }

    public var bpm: Double? { period.map { 60 / $0 } }

    /// Offset in seconds, within one beat period, of the beat grid the taps imply
    /// (the last tap time modulo the period).
    public var phase: Double? {
        guard let p = period, let last = taps.last else { return nil }
        return last.truncatingRemainder(dividingBy: p)
    }
}
