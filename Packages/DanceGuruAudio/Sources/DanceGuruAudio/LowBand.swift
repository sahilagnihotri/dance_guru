import Foundation

/// Streaming low band energy: a one pole low pass, then the mean square of every hop of samples.
/// Used to tell the bar's first beat from its third: in the Ballroom tango excerpts the bass and
/// kick land harder on beat 1 than on beat 3 more often than the broadband onset does.
struct LowBand {
    static let cutoffHz = 150.0
    private var alpha: Float = 0
    private var hop = 1
    private var y: Float = 0
    private var acc: Float = 0
    private var n = 0

    init() {}

    init(sampleRate: Double, hop: Int) {
        alpha = Float(1 - exp(-2 * Double.pi * Self.cutoffHz / sampleRate))
        self.hop = max(1, hop)
    }

    /// Returns the mean square of the low passed signal for every hop completed by `samples`.
    mutating func process(_ samples: [Float]) -> [Float] {
        var out: [Float] = []
        for x in samples {
            y += alpha * (x - y)
            acc += y * y
            n += 1
            if n == hop {
                out.append(acc / Float(hop))
                acc = 0
                n = 0
            }
        }
        return out
    }
}
