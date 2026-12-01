import AVFoundation
import CoreMedia
import Foundation
#if os(iOS)
import ReplayKit
#endif

enum RecorderError: LocalizedError {
    case unavailable
    case notRecording
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable: "Screen recording is not available on this device."
        case .notRecording: "Nothing is being recorded."
        case .writeFailed(let why): "The video could not be written: \(why)"
        }
    }
}

/// Records the practice screen to a movie file.
@MainActor
protocol PracticeRecorder: AnyObject {
    func start(to url: URL) async throws
    /// Ends the recording and returns the finished file.
    func stop() async throws -> URL
}

enum Recorders {
    /// ReplayKit on a device. UI tests cannot answer ReplayKit's consent sheet, so they get a
    /// synthetic recorder that writes a real, playable movie instead.
    @MainActor
    static func make(uiTesting: Bool) -> PracticeRecorder {
        #if os(iOS)
        if !uiTesting { return ReplayKitRecorder() }
        #endif
        return SyntheticRecorder()
    }

    /// Length of a movie file in seconds, 0 if it cannot be read.
    static func duration(of url: URL) async -> Double {
        guard let d = try? await AVURLAsset(url: url).load(.duration), d.isNumeric else { return 0 }
        return d.seconds
    }
}

/// Writes a plain movie as long as the recording lasted. Used by UI tests and on the Mac test host.
@MainActor
final class SyntheticRecorder: PracticeRecorder {
    private var url: URL?
    private var startedAt: Date?

    func start(to url: URL) async throws {
        self.url = url
        startedAt = .now
    }

    func stop() async throws -> URL {
        guard let url, let startedAt else { throw RecorderError.notRecording }
        self.url = nil
        self.startedAt = nil
        try await Self.writeVideo(to: url, seconds: max(0.5, Date.now.timeIntervalSince(startedAt)))
        return url
    }

    /// A small grey movie at 15 frames a second.
    nonisolated static func writeVideo(to url: URL, seconds: Double, fps: Int32 = 15) async throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 160, AVVideoHeightKey: 96,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 160, kCVPixelBufferHeightKey as String: 96,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw RecorderError.writeFailed(writer.error?.localizedDescription ?? "start") }
        writer.startSession(atSourceTime: .zero)
        let frames = max(1, Int((seconds * Double(fps)).rounded()))
        for i in 0..<frames {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
            guard let pool = adaptor.pixelBufferPool else { throw RecorderError.writeFailed("no pixel buffers") }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { throw RecorderError.writeFailed("no pixel buffer") }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                memset(base, 0x80, CVPixelBufferGetDataSize(buffer))
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: fps)) else {
                throw RecorderError.writeFailed(writer.error?.localizedDescription ?? "append")
            }
        }
        input.markAsFinished()
        // End on the last frame's end, so the movie lasts exactly frames / fps.
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(frames), timescale: fps))
        await writer.finishWriting()
        guard writer.status == .completed else {
            throw RecorderError.writeFailed(writer.error?.localizedDescription ?? "finish")
        }
    }
}

#if os(iOS)
/// Feeds ReplayKit's sample buffers into an AVAssetWriter. ReplayKit calls from its own queue, so
/// everything here is behind a lock.
private final class CaptureWriter: @unchecked Sendable {
    private let lock = NSLock()
    private let url: URL
    private var writer: AVAssetWriter?
    private var video: AVAssetWriterInput?
    private var appAudio: AVAssetWriterInput?
    private var micAudio: AVAssetWriterInput?
    private var failure: Error?

    init(url: URL) { self.url = url }

    func append(_ buffer: CMSampleBuffer, type: RPSampleBufferType) {
        lock.lock()
        defer { lock.unlock() }
        guard failure == nil, CMSampleBufferDataIsReady(buffer) else { return }
        if writer == nil {
            // Start the file on the first video frame so it never opens on a black gap.
            guard type == .video, let format = CMSampleBufferGetFormatDescription(buffer) else { return }
            begin(dimensions: CMVideoFormatDescriptionGetDimensions(format),
                  at: CMSampleBufferGetPresentationTimeStamp(buffer))
        }
        let input: AVAssetWriterInput? = switch type {
        case .video: video
        case .audioApp: appAudio
        case .audioMic: micAudio
        @unknown default: nil
        }
        if let input, input.isReadyForMoreMediaData { input.append(buffer) }
    }

    private func begin(dimensions: CMVideoDimensions, at time: CMTime) {
        do {
            let w = try AVAssetWriter(outputURL: url, fileType: .mov)
            let v = AVAssetWriterInput(mediaType: .video, outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: dimensions.width, AVVideoHeightKey: dimensions.height,
            ])
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVNumberOfChannelsKey: 1,
                AVSampleRateKey: 44_100, AVEncoderBitRateKey: 96_000,
            ]
            let app = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            let mic = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            for input in [v, app, mic] {
                input.expectsMediaDataInRealTime = true
                w.add(input)
            }
            guard w.startWriting() else {
                failure = w.error ?? RecorderError.writeFailed("start")
                return
            }
            w.startSession(atSourceTime: time)
            writer = w
            video = v
            appAudio = app
            micAudio = mic
        } catch {
            failure = error
        }
    }

    func finish() async throws -> URL {
        let (w, inputs, failed) = lock.withLock {
            defer { writer = nil }
            return (writer, [video, appAudio, micAudio].compactMap { $0 }, failure)
        }
        if let failed { throw failed }
        guard let w else { throw RecorderError.writeFailed("no video frames arrived") }
        inputs.forEach { $0.markAsFinished() }
        await w.finishWriting()
        guard w.status == .completed else { throw RecorderError.writeFailed(w.error?.localizedDescription ?? "finish") }
        return url
    }
}

/// In-app screen recording with the microphone, written straight to a movie file.
@MainActor
final class ReplayKitRecorder: PracticeRecorder {
    private var writer: CaptureWriter?

    func start(to url: URL) async throws {
        let recorder = RPScreenRecorder.shared()
        guard recorder.isAvailable else { throw RecorderError.unavailable }
        recorder.isMicrophoneEnabled = true
        let w = CaptureWriter(url: url)
        writer = w
        let handler = Self.handler(for: w)
        // The async forms take no completion closure. A closure written here would be main actor
        // isolated, and Swift 6 stops the app if ReplayKit calls it from its own queue.
        try await recorder.startCapture(handler: handler)
    }

    func stop() async throws -> URL {
        guard let w = writer else { throw RecorderError.notRecording }
        writer = nil
        try await Self.stopCapture()
        return try await w.finish()
    }

    /// Waits for ReplayKit to stop. The plain `stopCapture()` resolves to the overload with a nil
    /// completion, which does not wait, so the completion is written here, outside the main actor,
    /// because ReplayKit may call it from its own queue.
    nonisolated private static func stopCapture() async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            RPScreenRecorder.shared().stopCapture { error in
                if let error { done.resume(throwing: error) } else { done.resume() }
            }
        }
    }

    /// Built outside the main actor: ReplayKit calls it on a background queue.
    nonisolated private static func handler(for w: CaptureWriter)
        -> @Sendable (CMSampleBuffer, RPSampleBufferType, Error?) -> Void {
        { buffer, type, error in
            if error == nil { w.append(buffer, type: type) }
        }
    }
}
#endif
