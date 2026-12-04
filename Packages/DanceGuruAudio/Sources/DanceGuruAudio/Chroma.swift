import Accelerate
import Foundation

/// Streaming pitch class profile (chroma): a long Hann window FFT every `step` hops, log compressed
/// magnitudes from 60 Hz to 2 kHz folded onto the 12 pitch classes. Used to find where the harmony
/// changes: in the Ballroom tango excerpts the chords change at the start of the bar far more often
/// than at its third beat, which a per beat loudness level cannot tell apart.
struct Chroma {
    let sampleRate: Double
    let frameSize: Int
    /// Samples between chroma frames (a whole number of onset hops).
    let step: Int
    private let log2n: vDSP_Length
    private let fft: FFTSetup
    private let window: [Float]
    /// Pitch class of every FFT bin, or -1 outside the band.
    private let pitchClass: [Int]
    private var pending: [Float] = []
    private var real: [Float]
    private var imag: [Float]
    private var windowed: [Float]
    private var mags: [Float]
    private(set) var framesProduced = 0

    init(sampleRate: Double, hop: Int, hopsPerFrame: Int = 2) {
        self.sampleRate = sampleRate
        // About 93 ms, for pitch resolution in the bass.
        var n = 1024
        while Double(n) < sampleRate * 0.0928 { n *= 2 }
        frameSize = n
        step = max(1, hop * hopsPerFrame)
        log2n = vDSP_Length(log2(Double(n)))
        fft = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: n, isHalfWindow: false)
        let half = n / 2
        pitchClass = (0..<half).map { k in
            let f = Double(k) * sampleRate / Double(n)
            guard f > 60, f < 2000 else { return -1 }
            let p = Int((12 * log2(f / 440)).rounded())
            return ((p % 12) + 12) % 12
        }
        real = [Float](repeating: 0, count: half)
        imag = [Float](repeating: 0, count: half)
        windowed = [Float](repeating: 0, count: n)
        mags = [Float](repeating: 0, count: half)
    }

    /// Centre time of chroma frame `n` in seconds.
    func time(ofFrame n: Int) -> Double {
        (Double(n * step) + Double(frameSize) / 2) / sampleRate
    }

    /// Feeds samples and returns a 12 value profile for every frame completed by them.
    mutating func process(_ samples: [Float]) -> [[Float]] {
        pending.append(contentsOf: samples)
        var out: [[Float]] = []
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
            var c = [Float](repeating: 0, count: 12)
            // vDSP's real FFT is scaled by 2 against the textbook transform.
            for k in 1..<half where pitchClass[k] >= 0 {
                c[pitchClass[k]] += log1pf(mags[k] * 5)
            }
            out.append(c)
            framesProduced += 1
            start += step
        }
        pending.removeFirst(start)
        return out
    }

    /// Cosine distance between two profiles after removing each one's mean: 0 for the same chord
    /// colour, up to 2 for opposite ones.
    static func change(_ a: [Float], _ b: [Float]) -> Double {
        let ma = a.reduce(0, +) / 12, mb = b.reduce(0, +) / 12
        var dot = 0.0, na = 0.0, nb = 0.0
        for i in 0..<12 {
            let x = Double(a[i] - ma), y = Double(b[i] - mb)
            dot += x * y
            na += x * x
            nb += y * y
        }
        return 1 - dot / ((na * nb).squareRoot() + 1e-9)
    }
}
