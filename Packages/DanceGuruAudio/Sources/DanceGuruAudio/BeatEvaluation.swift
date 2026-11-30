import Foundation

public enum BeatEvaluation {
    /// F-measure with one-to-one greedy matching of sorted times within `tolerance` seconds.
    public static func fMeasure(estimated: [Double], reference: [Double], tolerance: Double = 0.07) -> Double {
        if estimated.isEmpty && reference.isEmpty { return 1 }
        if estimated.isEmpty || reference.isEmpty { return 0 }
        let est = estimated.sorted()
        let ref = reference.sorted()
        var i = 0, j = 0, hits = 0
        while i < est.count && j < ref.count {
            let d = est[i] - ref[j]
            if abs(d) <= tolerance {
                hits += 1; i += 1; j += 1
            } else if d < 0 {
                i += 1
            } else {
                j += 1
            }
        }
        guard hits > 0 else { return 0 }
        let p = Double(hits) / Double(est.count)
        let r = Double(hits) / Double(ref.count)
        return 2 * p * r / (p + r)
    }
}
