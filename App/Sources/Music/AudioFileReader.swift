import AVFoundation
import Foundation

enum AudioFileError: LocalizedError, Equatable {
    case unreadable
    case noAudio
    case writeFailed(String)
    case tooLong(minutes: Int)

    var errorDescription: String? {
        switch self {
        case .unreadable: "This file cannot be read."
        case .noAudio: "There is no sound in this file."
        case .writeFailed(let why): "The song could not be saved: \(why)"
        case .tooLong(let minutes): "Import a song shorter than \(minutes) minutes."
        }
    }
}

/// Reads any audio file the system can decode into mono Float samples. Everything here is plain
/// nonisolated code: it runs on whatever thread calls it, never on the main actor by default, and
/// the converter's input block is written here so it is never main actor isolated.
enum AudioFileReader {
    struct Audio: Sendable {
        var samples: [Float]
        var sampleRate: Double
        var seconds: Double { sampleRate > 0 ? Double(samples.count) / sampleRate : 0 }
    }

    /// Length of an audio file in seconds, 0 if it cannot be read.
    static func duration(of url: URL) -> Double {
        guard let f = try? AVAudioFile(forReading: url), f.processingFormat.sampleRate > 0 else { return 0 }
        return Double(f.length) / f.processingFormat.sampleRate
    }

    /// Mono samples from `start` seconds for `duration` seconds (to the end when nil), at `sampleRate`
    /// (the file's own rate when nil).
    static func read(_ url: URL, start: Double = 0, duration: Double? = nil, sampleRate: Double? = nil) throws -> Audio {
        let file: AVAudioFile
        do { file = try AVAudioFile(forReading: url) } catch { throw AudioFileError.unreadable }
        let inFormat = file.processingFormat
        guard inFormat.sampleRate > 0, inFormat.channelCount > 0 else { throw AudioFileError.unreadable }
        let rate = sampleRate ?? inFormat.sampleRate
        guard let outFormat = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let converter = AVAudioConverter(from: inFormat, to: outFormat)
        else { throw AudioFileError.unreadable }

        let startFrame = AVAudioFramePosition(max(0, start) * inFormat.sampleRate)
        guard startFrame < file.length else { return Audio(samples: [], sampleRate: rate) }
        file.framePosition = startFrame
        let available = file.length - startFrame
        let wanted = duration.map { min(available, AVAudioFramePosition($0 * inFormat.sampleRate)) } ?? available
        let source = FileSource(file: file, frames: wanted)

        var out: [Float] = []
        out.reserveCapacity(Int(Double(wanted) * rate / inFormat.sampleRate) + 4096)
        let chunk: AVAudioFrameCount = 8192
        guard let buffer = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: chunk) else { throw AudioFileError.unreadable }
        while true {
            var error: NSError?
            let status = converter.convert(to: buffer, error: &error, withInputFrom: Self.inputBlock(source))
            if let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 {
                out.append(contentsOf: UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            }
            if status == .error || error != nil { throw AudioFileError.unreadable }
            if status == .endOfStream || (status == .inputRanDry && source.finished) { break }
        }
        return Audio(samples: out, sampleRate: rate)
    }

    /// The converter pulls input through this block on the calling thread.
    private static func inputBlock(_ source: FileSource) -> AVAudioConverterInputBlock {
        { _, status in
            if let b = source.next() {
                status.pointee = .haveData
                return b
            }
            status.pointee = .endOfStream
            return nil
        }
    }
}

/// Hands the converter the file in chunks. Used on one thread at a time, inside `read`.
private final class FileSource: @unchecked Sendable {
    let file: AVAudioFile
    var remaining: AVAudioFramePosition
    private(set) var finished = false

    init(file: AVAudioFile, frames: AVAudioFramePosition) {
        self.file = file
        remaining = frames
    }

    func next() -> AVAudioPCMBuffer? {
        guard remaining > 0 else { finished = true; return nil }
        let n = AVAudioFrameCount(min(remaining, 8192))
        guard let b = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: n),
              (try? file.read(into: b, frameCount: n)) != nil, b.frameLength > 0
        else { finished = true; return nil }
        remaining -= AVAudioFramePosition(b.frameLength)
        return b
    }
}

/// Writes mono samples to an AAC .m4a (or any type the extension names, such as .wav).
enum AudioFileWriter {
    /// AAC, mono, 44.1 kHz, 96 kbit/s: about 0.7 MB a minute.
    static func aacSettings(sampleRate: Double = 44_100) -> [String: Any] {
        [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: 1,
         AVEncoderBitRateKey: 96_000]
    }

    static func pcmSettings(sampleRate: Double) -> [String: Any] {
        [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: 1,
         AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
    }

    static func write(_ samples: [Float], sampleRate: Double, to url: URL) throws {
        try? FileManager.default.removeItem(at: url)
        let settings = url.pathExtension.lowercased() == "wav" ? pcmSettings(sampleRate: sampleRate)
                                                              : aacSettings(sampleRate: sampleRate)
        do {
            let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
            let chunk = 8192
            var i = 0
            while i < samples.count {
                let n = min(chunk, samples.count - i)
                guard let b = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(n)) else {
                    throw AudioFileError.writeFailed("no buffer")
                }
                b.frameLength = AVAudioFrameCount(n)
                samples.withUnsafeBufferPointer { src in
                    b.floatChannelData?[0].update(from: src.baseAddress! + i, count: n)
                }
                try file.write(from: b)
                i += n
            }
            file.close()
        } catch let e as AudioFileError {
            throw e
        } catch {
            throw AudioFileError.writeFailed(error.localizedDescription)
        }
    }
}
