import AVFoundation
import Foundation
import ShazamKit

/// What Shazam said a song is.
struct SongMatch: Equatable, Sendable {
    var title: String
    var artist: String
    var artworkURL: URL?
    var appleMusicURL: URL?
    var shazamID: String?

    init(title: String, artist: String, artworkURL: URL? = nil, appleMusicURL: URL? = nil, shazamID: String? = nil) {
        self.title = title
        self.artist = artist
        self.artworkURL = artworkURL
        self.appleMusicURL = appleMusicURL
        self.shazamID = shazamID
    }

    init(_ item: SHMediaItem) {
        self.init(title: item.title ?? "", artist: item.artist ?? "", artworkURL: item.artworkURL,
                  appleMusicURL: item.appleMusicURL, shazamID: item.shazamID)
    }
}

/// Names a recorded song. Real: ShazamKit. Tests: fixed answers.
protocol SongMatcher: Sendable {
    /// Nil means Shazam found nothing.
    func identify(fileAt url: URL) async throws -> SongMatch?
}

/// Asks Shazam about a few short windows of the file. Only the signature leaves the phone, never the
/// audio. Needs the ShazamKit App Service ticked on the App ID; without it every match fails and the
/// song keeps its dated title.
struct ShazamMatcher: SongMatcher {
    /// Seconds of audio per signature. A choice, not a documented limit (deferred D7).
    static let windowSeconds = 12.0

    /// Where the windows start: 20 percent in (past a quiet intro), then the start, then 60 percent.
    /// Each window fits inside the song; a song shorter than a window is tried once, whole.
    static func windowStarts(duration: Double) -> [Double] {
        guard duration > 0 else { return [] }
        let latest = max(0, duration - windowSeconds)
        var out: [Double] = []
        for f in [0.2, 0.0, 0.6] {
            let s = min(latest, duration * f)
            if !out.contains(where: { abs($0 - s) < 1 }) { out.append(s) }
        }
        return out
    }

    func identify(fileAt url: URL) async throws -> SongMatch? {
        let duration = AudioFileReader.duration(of: url)
        guard duration > 0 else { throw AudioFileError.unreadable }
        for start in Self.windowStarts(duration: duration) {
            let audio = try AudioFileReader.read(url, start: start, duration: Self.windowSeconds, sampleRate: 44_100)
            guard let buffer = Self.buffer(audio) else { continue }
            let generator = SHSignatureGenerator()
            try generator.append(buffer, at: nil)
            switch await SHSession().result(from: generator.signature()) {
            case .match(let match):
                if let item = match.mediaItems.first { return SongMatch(item) }
            case .noMatch:
                continue
            case .error(let error, _):
                let e = error as NSError
                if e.domain == SHErrorDomain && e.code == SHError.Code.signatureDurationInvalid.rawValue { continue }
                throw error
            }
        }
        return nil
    }

    private static func buffer(_ audio: AudioFileReader.Audio) -> AVAudioPCMBuffer? {
        guard !audio.samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: audio.sampleRate, channels: 1),
              let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(audio.samples.count))
        else { return nil }
        b.frameLength = AVAudioFrameCount(audio.samples.count)
        audio.samples.withUnsafeBufferPointer { b.floatChannelData?[0].update(from: $0.baseAddress!, count: $0.count) }
        return b
    }
}

/// Fixed answers for tests and UI tests.
final class FakeMatcher: SongMatcher, @unchecked Sendable {
    enum Answer: Sendable { case match(SongMatch), nothing, fail }

    static let testTango = SongMatch(title: "Test Tango", artist: "Test Orchestra",
                                     appleMusicURL: URL(string: "https://music.apple.com/test"), shazamID: "1000")

    private let lock = NSLock()
    private var _answer: Answer
    private var _calls = 0

    init(_ answer: Answer = .match(FakeMatcher.testTango)) { _answer = answer }

    var answer: Answer {
        get { lock.withLock { _answer } }
        set { lock.withLock { _answer = newValue } }
    }
    var calls: Int { lock.withLock { _calls } }

    func identify(fileAt url: URL) async throws -> SongMatch? {
        let a = lock.withLock { _calls += 1; return _answer }
        switch a {
        case .match(let m): return m
        case .nothing: return nil
        case .fail: throw FakeError.offline
        }
    }

    enum FakeError: Error { case offline }
}
