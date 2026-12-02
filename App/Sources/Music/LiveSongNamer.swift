import AVFoundation
import Foundation
import ShazamKit

/// Names a song WHILE it records, so the title can show before Stop (DG-50). The after-save match in
/// `SongMatcher` stays as the fallback for a recording the live match never named.
///
/// `append` runs on AVAudioEngine's audio thread, once for every buffer the recording tap receives. It
/// must be quick, must not wait on the main actor, and must not be main actor isolated: Swift 6 stops
/// the app when a main actor isolated closure is called from another thread. `MusicCaptureThreadTests`
/// renders a tap that feeds a namer from a background thread to check this.
protocol LiveSongNamer: Sendable {
    /// Starts a fresh match. `onMatch` is called at most once per `begin`, on any thread.
    func begin(onMatch: @escaping @Sendable (SongMatch) -> Void)
    /// One buffer of the recording, on the audio thread. Every buffer after the first must have the
    /// first one's format (ShazamKit: "You must use the audio format of the first call to this method
    /// in the current session in all subsequent calls for the session").
    func append(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime?)
    /// The audio engine was restarted (a route change), so the buffers' times start again and there is a
    /// short silent seam. Starts a fresh stream keeping the same `onMatch`, so a match is still reported
    /// once.
    func restart()
    /// Stops matching.
    func end()
}

/// ShazamKit streaming match: `SHSession.matchStreamingBuffer(_:at:)`, answered through
/// `SHSessionDelegate.session(_:didFind:)`. Only a signature leaves the phone, never the audio.
/// Nothing here is verified on hardware (DG-51): whether the mic's buffers are accepted as they come,
/// and how many seconds of the song it needs.
final class ShazamLiveNamer: NSObject, LiveSongNamer, SHSessionDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var session: SHSession?
    private var onMatch: (@Sendable (SongMatch) -> Void)?

    func begin(onMatch: @escaping @Sendable (SongMatch) -> Void) {
        let s = SHSession()
        s.delegate = self
        lock.withLock {
            session = s
            self.onMatch = onMatch
        }
    }

    func append(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime?) {
        // Take the session out of the lock first: matchStreamingBuffer is Shazam's own call.
        let s = lock.withLock { session }
        s?.matchStreamingBuffer(buffer, at: time)
    }

    func restart() {
        let s = SHSession()
        s.delegate = self
        lock.withLock {
            guard session != nil else { return }
            session?.delegate = nil
            session = s
        }
    }

    func end() {
        lock.withLock {
            session?.delegate = nil
            session = nil
            onMatch = nil
        }
    }

    // SHSessionDelegate: called on a queue ShazamKit owns.
    func session(_ session: SHSession, didFind match: SHMatch) {
        guard let item = match.mediaItems.first else { return }
        let found = SongMatch(item)
        let callback: (@Sendable (SongMatch) -> Void)? = lock.withLock {
            let c = onMatch
            // One answer per begin: stop listening once the song is named.
            onMatch = nil
            self.session = nil
            return c
        }
        callback?(found)
    }

    func session(_ session: SHSession, didNotFindMatchFor signature: SHSignature, error: (any Error)?) {
        // No match yet, or a network error: the streaming session keeps trying with later audio, and the
        // after-save match is the fallback. Nothing to report.
    }
}

/// Fixed answers for tests and UI tests. Counts the buffers it is given and calls `onMatch` after
/// `matchAfterBuffers` of them, on whatever thread `append` runs on (the audio thread in the thread
/// test), or after `matchAfterSeconds` of wall time, which is how the UI test names a synthesised
/// recording that has no real buffers.
final class FakeLiveNamer: LiveSongNamer, @unchecked Sendable {
    private let lock = NSLock()
    private var _buffers = 0
    private var _began = 0
    private var _ended = 0
    private var _restarts = 0
    private var callback: (@Sendable (SongMatch) -> Void)?
    private var generation = 0
    let match: SongMatch
    let matchAfterBuffers: Int?
    let matchAfterSeconds: Double?

    init(match: SongMatch = FakeMatcher.testTango, matchAfterBuffers: Int? = nil, matchAfterSeconds: Double? = nil) {
        self.match = match
        self.matchAfterBuffers = matchAfterBuffers
        self.matchAfterSeconds = matchAfterSeconds
    }

    var buffers: Int { lock.withLock { _buffers } }
    var began: Int { lock.withLock { _began } }
    var ended: Int { lock.withLock { _ended } }
    var restarts: Int { lock.withLock { _restarts } }

    func restart() { lock.withLock { _restarts += 1 } }

    func begin(onMatch: @escaping @Sendable (SongMatch) -> Void) {
        let g: Int = lock.withLock {
            _began += 1
            _buffers = 0
            callback = onMatch
            generation += 1
            return generation
        }
        if let seconds = matchAfterSeconds {
            let m = match
            DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [self] in
                let c: (@Sendable (SongMatch) -> Void)? = lock.withLock {
                    guard generation == g else { return nil }
                    defer { callback = nil }
                    return callback
                }
                c?(m)
            }
        }
    }

    func append(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime?) {
        let c: (@Sendable (SongMatch) -> Void)? = lock.withLock {
            _buffers += 1
            guard let n = matchAfterBuffers, _buffers >= n, let c = callback else { return nil }
            callback = nil
            return c
        }
        c?(match)
    }

    func end() {
        lock.withLock {
            _ended += 1
            callback = nil
            generation += 1
        }
    }
}
