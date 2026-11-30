import Accelerate
import Foundation

/// Streaming onset strength by log-compressed spectral flux (vDSP FFT).
/// One value is produced per hop, at `frameRate` frames per second.
public struct OnsetStrength {
    public let sampleRate: Double
    public let frameSize: Int
    public let hop: Int
    public var frameRate: Double { sampleRate / Double(hop) }
    /// Number of frames produced so far.
    public private(set) var framesProduced = 0

    private let log2n: vDSP_Length
    private let fft: FFTSetup
    private let window: [Float]
    private var pending: [Float] = []
    private var previous: [Float]
    private var real: [Float]
    private var imag: [Float]
    private var windowed: [Float]
    private var mags: [Float]
    private var hasPrevious = false

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        // About 23 ms analysis window and 10 ms hop at any sample rate.
        var n = 256
        while Double(n) < sampleRate * 0.0232 { n *= 2 }
        frameSize = n
        hop = max(1, Int((sampleRate * 0.01).rounded()))
        log2n = vDSP_Length(log2(Double(n)))
        fft = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: n, isHalfWindow: false)
        previous = [Float](repeating: 0, count: n / 2)
        real = [Float](repeating: 0, count: n / 2)
        imag = [Float](repeating: 0, count: n / 2)
        windowed = [Float](repeating: 0, count: n)
        mags = [Float](repeating: 0, count: n / 2)
    }

    /// Centre time of frame `n` in seconds.
    public func time(ofFrame n: Int) -> Double {
        (Double(n * hop) + Double(frameSize) / 2) / sampleRate
    }

    /// Feeds samples and returns the onset strength of every frame completed by them.
    public mutating func process(_ samples: [Float]) -> [Float] {
        pending.append(contentsOf: samples)
        var out: [Float] = []
        var start = 0
        let half = frameSize / 2
        while start + frameSize <= pending.count {
            pending.withUnsafeBufferPointer { p in
                vDSP.multiply(UnsafeBufferPointer(rebasing: p[start..<(start + frameSize)]), window, result: &windowed)
            }
            real.withUnsafeMutableBufferPointer { rp in
                imag.withUnsafeMutableBufferPointer { ip in
                    var split = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
                    windowed.withUnsafeBufferPointer { w in
                        w.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) {
                            vDSP_ctoz($0, 2, &split, 1, vDSP_Length(half))
                        }
                    }
                    vDSP_fft_zrip(fft, &split, 1, log2n, FFTDirection(kFFTDirection_Forward))
                    vDSP_zvabs(&split, 1, &mags, 1, vDSP_Length(half))
                }
            }
            // Log compression, then positive spectral difference summed over bins.
            var flux: Float = 0
            for k in 1..<half {
                let m = log1pf(mags[k] * 0.05)
                if hasPrevious {
                    let d = m - previous[k]
                    if d > 0 { flux += d }
                }
                previous[k] = m
            }
            hasPrevious = true
            out.append(flux)
            framesProduced += 1
            start += hop
        }
        pending.removeFirst(start)
        return out
    }
}
