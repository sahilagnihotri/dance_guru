import AVFoundation
import Foundation
import Testing
import DanceGuruKit
@testable import DanceGuru

/// AVAudioEngine calls the microphone tap on its own thread. Swift 6 stops the app when that tap was
/// written main actor isolated, and the simulator never runs the real mic tap, so this installs the
/// same tap on an offline engine and renders from a background thread, as the audio thread does.
@MainActor
struct AudioThreadTests {
    @Test func theMicTapRunsOnTheAudioThreadAndReportsOnTheMainActor() async throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let engine = AVAudioEngine()
        let silence = makeSilence(format: format)
        engine.attach(silence)
        engine.connect(silence, to: engine.mainMixerNode, format: format)
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)

        let counted = Counter()
        let heard = Signal()
        MicListener.installTap(on: engine.mainMixerNode, format: format, process: { samples in
            counted.add(samples.count)
            return nil
        }) { _, reading in
            MainActor.assertIsolated()
            #expect(reading == nil)
            heard.fire()
        }
        try engine.start()

        let e = engine
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInteractive).async {
                let out = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 4096)!
                for _ in 0..<8 { _ = try? e.renderOffline(4096, to: out) }
                done.resume()
            }
        }
        for _ in 0..<100 where !heard.fired { try await Task.sleep(for: .milliseconds(20)) }
        engine.stop()

        #expect(heard.fired, "the tap's reading reached the main actor")
        #expect(counted.total > 0, "samples reached the tracker")
    }
}

/// Built outside the main actor for the same reason as the mic tap: the render thread calls it.
private nonisolated func makeSilence(format: AVAudioFormat) -> AVAudioSourceNode {
    AVAudioSourceNode(format: format) { _, _, _, list in
        for buffer in UnsafeMutableAudioBufferListPointer(list) {
            memset(buffer.mData, 0, Int(buffer.mDataByteSize))
        }
        return noErr
    }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    func add(_ n: Int) { lock.withLock { value += n } }
    var total: Int { lock.withLock { value } }
}

@MainActor
private final class Signal {
    private(set) var fired = false
    func fire() { fired = true }
}
