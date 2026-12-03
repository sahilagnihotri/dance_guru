import AVFoundation
import DanceGuruAudio
import Foundation

/// Records the room into an audio file. Real: the microphone. Tests: a synthesised rhythm.
@MainActor
protocol AudioCapture: AnyObject {
    var permission: MicListener.Permission { get }
    func requestPermission() async -> Bool
    /// Starts writing to `url`, an AAC .m4a.
    func start(to url: URL) throws
    /// Starts as `start(to:)` does, with any audio session activation run off the main thread.
    func startActivatingSession(to url: URL) async throws
    /// Stops, closes the file and returns the seconds written.
    func stop() async throws -> Double
    /// Loudness of the latest audio, 0...1, for the meter.
    var level: Float { get }
    /// True once the recording reached its length limit and stopped growing.
    var reachedLimit: Bool { get }
    /// Seconds actually recorded so far, for the timer: a stalled recording stops the clock too.
    var seconds: Double { get }
    /// True when a call, Siri or another app interrupted the recording, or the audio route changed
    /// under it, so the recording has stopped growing.
    var interrupted: Bool { get }
    /// True when the engine was started again after a change of audio route (headphones, Bluetooth). The
    /// recording carries on into the same file, but the restart leaves a short silent seam in it.
    var restarted: Bool { get }
    /// Gets every buffer of the recording as it arrives, to name the song before Stop. Set before `start`.
    var liveNamer: LiveSongNamer? { get set }
}

extension AudioCapture {
    /// A capture with no audio session to activate starts straight away.
    func startActivatingSession(to url: URL) async throws { try start(to: url) }
}

/// The open file behind a lock. The audio thread writes buffers into it; the main actor opens and
/// closes it and reads the level.
final class RecordingBox: @unchecked Sendable {
    private let lock = NSLock()
    private var file: AVAudioFile?
    private var framesWritten: AVAudioFramePosition = 0
    private var maxFrames: AVAudioFramePosition = 0
    private var sampleRate = 44_100.0
    private var latestLevel: Float = 0
    private var failure: Error?

    private var url: URL?
    private var maxSeconds = 0.0
    private var tee: LiveSongNamer?

    /// Where each buffer is also sent, for live naming. Nil to stop.
    func setTee(_ namer: LiveSongNamer?) { lock.withLock { tee = namer } }

    /// Prepares to record into `url`, capped at `maxSeconds`. The file itself is opened on the first
    /// buffer, in that buffer's own format: the tap's buffers do not always arrive in the format asked
    /// for, and AVAudioFile refuses a buffer whose format differs from the file's.
    func open(_ url: URL, format: AVAudioFormat, maxSeconds: Double) throws {
        try? FileManager.default.removeItem(at: url)
        guard FileManager.default.createFile(atPath: url.path, contents: nil) else {
            throw AudioFileError.writeFailed("cannot create \(url.lastPathComponent)")
        }
        try? FileManager.default.removeItem(at: url)
        lock.withLock {
            self.url = url
            self.maxSeconds = maxSeconds
            file = nil
            framesWritten = 0
            sampleRate = format.sampleRate
            maxFrames = AVAudioFramePosition(maxSeconds * format.sampleRate)
            latestLevel = 0
            failure = nil
        }
    }

    /// Called on the audio thread for each buffer. Writes up to the cap and keeps the level, then hands
    /// the same buffer to the live namer outside the lock.
    func write(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime? = nil) {
        store(buffer)
        let namer = lock.withLock { tee }
        namer?.append(buffer, at: time)
    }

    private func store(_ buffer: AVAudioPCMBuffer) {
        lock.withLock {
            guard let url, failure == nil, buffer.frameLength > 0 else { return }
            if file == nil {
                let format = buffer.format
                var settings = AudioFileWriter.aacSettings(sampleRate: format.sampleRate)
                settings[AVNumberOfChannelsKey] = format.channelCount
                do {
                    file = try AVAudioFile(forWriting: url, settings: settings,
                                           commonFormat: format.commonFormat, interleaved: format.isInterleaved)
                    sampleRate = format.sampleRate
                    maxFrames = AVAudioFramePosition(maxSeconds * format.sampleRate)
                } catch {
                    failure = error
                    return
                }
            }
            guard let file else { return }
            let room = maxFrames - framesWritten
            guard room > 0 else { return }
            if let ch = buffer.floatChannelData?[0] {
                var sum: Float = 0
                for i in 0..<Int(buffer.frameLength) { sum += ch[i] * ch[i] }
                latestLevel = min(1, (sum / Float(buffer.frameLength)).squareRoot() * 4)
            }
            let toWrite: AVAudioPCMBuffer
            if AVAudioFramePosition(buffer.frameLength) <= room {
                toWrite = buffer
            } else {
                guard let part = Self.prefix(of: buffer, frames: AVAudioFrameCount(room)) else { return }
                toWrite = part
            }
            do {
                try file.write(from: toWrite)
                framesWritten += AVAudioFramePosition(toWrite.frameLength)
            } catch {
                failure = error
            }
        }
    }

    /// Whether buffers in `format` can still go into the open file. The file is opened in the format of
    /// the first buffer and AVAudioFile refuses a different sample rate or channel count, so after a
    /// route change the recording can carry on only when the input kept both. True before any buffer.
    func accepts(_ format: AVAudioFormat) -> Bool {
        lock.withLock {
            guard let file else { return true }
            return file.processingFormat.sampleRate == format.sampleRate
                && file.processingFormat.channelCount == format.channelCount
        }
    }

    var level: Float { lock.withLock { latestLevel } }
    var reachedLimit: Bool { lock.withLock { file != nil && framesWritten >= maxFrames } }
    /// Frames written so far, for the timer.
    var seconds: Double { lock.withLock { sampleRate > 0 ? Double(framesWritten) / sampleRate : 0 } }

    /// Closes the file and returns the seconds written.
    @discardableResult
    func close() throws -> Double {
        try lock.withLock {
            let seconds = sampleRate > 0 ? Double(framesWritten) / sampleRate : 0
            file?.close()
            file = nil
            url = nil
            latestLevel = 0
            if let failure { throw AudioFileError.writeFailed(failure.localizedDescription) }
            return seconds
        }
    }

    private static func prefix(of buffer: AVAudioPCMBuffer, frames: AVAudioFrameCount) -> AVAudioPCMBuffer? {
        guard let out = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: frames),
              let src = buffer.floatChannelData, let dst = out.floatChannelData else { return nil }
        out.frameLength = frames
        for c in 0..<Int(buffer.format.channelCount) { dst[c].update(from: src[c], count: Int(frames)) }
        return out
    }
}

/// The engine under `MicCapture`, so a configuration change can be tested without a microphone.
@MainActor
protocol CaptureEngine: AnyObject {
    /// The object that posts `AVAudioEngineConfigurationChange`.
    var notificationSource: AnyObject { get }
    /// Format of the input as it is now; sample rate 0 when there is no input.
    func inputFormat() -> AVAudioFormat
    func installTap(box: RecordingBox, format: AVAudioFormat?)
    func removeTap()
    func start() throws
    func stop()
}

@MainActor
final class MicEngine: CaptureEngine {
    private let engine = AVAudioEngine()
    var notificationSource: AnyObject { engine }
    func inputFormat() -> AVAudioFormat { engine.inputNode.outputFormat(forBus: 0) }
    func installTap(box: RecordingBox, format: AVAudioFormat?) {
        MicCapture.installTap(on: engine.inputNode, format: format, box: box)
    }
    func removeTap() { engine.inputNode.removeTap(onBus: 0) }
    func start() throws {
        engine.prepare()
        try engine.start()
    }
    func stop() { engine.stop() }
}

/// Records the microphone. Same audio session as `MicListener`: measurement mode, mixing with other
/// apps, so Spotify or any other player on the same phone keeps playing through the speaker.
@MainActor
final class MicCapture: AudioCapture {
    /// A recording stops growing at 8 minutes, longer than any tango.
    static let maximumSeconds = 480.0

    private let engine: CaptureEngine
    let box = RecordingBox()
    private var running = false
    private let center: NotificationCenter
    private var observers: [NSObjectProtocol] = []
    private(set) var interrupted = false
    var liveNamer: LiveSongNamer?
    /// How many times the engine was restarted after a change of audio route, for the record and tests.
    private(set) var restarts = 0
    var restarted: Bool { restarts > 0 }

    /// Sets up the audio session for `startActivatingSession`, run off the main thread. Tests swap it.
    private let sessionSetup: @Sendable () throws -> Void
    /// Bumped by every start and stop, so a stop while the session is still coming up cancels that start.
    private var ticket = 0

    init(engine: CaptureEngine = MicEngine(), center: NotificationCenter = .default,
         sessionSetup: @escaping @Sendable () throws -> Void = { try AudioSessionActivation.configure(.measurement) }) {
        self.engine = engine
        self.center = center
        self.sessionSetup = sessionSetup
    }

    var permission: MicListener.Permission { MicListener.permission }
    func requestPermission() async -> Bool { await MicListener.requestPermission() }
    var level: Float { box.level }
    var reachedLimit: Bool { box.reachedLimit }
    var seconds: Double { box.seconds }

    func start(to url: URL) throws { try start(to: url, activateSession: true) }

    /// Activates the audio session off the main thread, then starts as `start(to:)` does. A stop or
    /// another start while the session comes up wins: this start then does nothing. A recording already
    /// running is stopped first, as `start(to:)` does, so it does not go on while the session comes up.
    func startActivatingSession(to url: URL) async throws {
        if running { _ = try? stopEngine() }
        ticket += 1
        let mine = ticket
        try await AudioSessionActivation.offMain(sessionSetup)
        guard mine == ticket else { return }
        try start(to: url, activateSession: false)
    }

    private func start(to url: URL, activateSession: Bool) throws {
        ticket += 1
        if running { _ = try? stopEngine() }
        interrupted = false
        if activateSession { try AudioSessionActivation.configure(.measurement) }
        let format = engine.inputFormat()
        guard format.sampleRate > 0, format.channelCount > 0 else { throw MicListener.ListenError.noInput }
        try box.open(url, format: format, maxSeconds: Self.maximumSeconds)
        box.setTee(liveNamer)
        // A start that throws (another app or a call holding the microphone) takes the tap off again and
        // closes the box, so the next try can install its own: AVAudioEngine stops the app when a bus
        // gets a second tap. A tap left by an earlier run is taken off first for the same reason.
        engine.removeTap()
        engine.installTap(box: box, format: format)
        do {
            try engine.start()
        } catch {
            engine.removeTap()
            box.setTee(nil)
            _ = try? box.close()
            try? FileManager.default.removeItem(at: url)
            throw error
        }
        restarts = 0
        running = true
        watchForInterruptions()
    }

    /// An interruption (a call, Siri, another app taking the microphone) stops the recording: it keeps
    /// what it has and the sheet says it stopped. A change of audio route (headphones plugged in, a
    /// Bluetooth device connecting) stops the engine too, and is handled by `restartAfterConfigurationChange`.
    func watchForInterruptions() {
        stopWatching()
        #if os(iOS)
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                            queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard raw == AVAudioSession.InterruptionType.began.rawValue else { return }
            MainActor.assumeIsolated { self?.interrupted = true }
        })
        #endif
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange,
                                            object: engine.notificationSource, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartAfterConfigurationChange() }
        })
    }

    /// The engine has stopped itself because the input hardware changed (AVFoundation: "the audio engine
    /// stops, uninitializes itself, and issues this notification"). Puts the tap back on the new input
    /// format and starts the engine again, into the same file. When the input's sample rate or channel
    /// count differs from the file's, or the engine will not start, the recording stops growing and the
    /// sheet says so, so the dancer saves what was recorded.
    func restartAfterConfigurationChange() {
        guard running, !interrupted else { return }
        engine.removeTap()
        let format = engine.inputFormat()
        guard format.sampleRate > 0, format.channelCount > 0, box.accepts(format) else {
            engine.stop()
            interrupted = true
            return
        }
        engine.installTap(box: box, format: format)
        do {
            try engine.start()
            restarts += 1
            // The stream's clock restarted with the engine: begin a fresh live match rather than feed it
            // buffers whose times jump back.
            liveNamer?.restart()
        } catch {
            engine.removeTap()
            engine.stop()
            interrupted = true
        }
    }

    private func stopWatching() {
        observers.forEach(center.removeObserver)
        observers = []
    }

    func stop() async throws -> Double { try stopEngine() }

    private func stopEngine() throws -> Double {
        ticket += 1
        stopWatching()
        box.setTee(nil)
        if running {
            engine.removeTap()
            engine.stop()
            running = false
        }
        return try box.close()
    }

    /// Installs the recording tap. AVAudioEngine calls it on its own audio thread, so it is written
    /// outside the main actor (see `MicListener.installTap`): it only writes into the locked box.
    nonisolated static func installTap(on node: AVAudioNode, format: AVAudioFormat?, box: RecordingBox) {
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, time in
            box.write(buffer, at: time)
        }
    }
}

/// UI tests and the Mac: "records" a 120 BPM tango rhythm for as long as the recording ran, so analysis,
/// the library and practice all run on real audio with known beats. Permission still comes from the
/// real microphone, so a UI test can refuse it.
@MainActor
final class SynthCapture: AudioCapture {
    private let now: () -> Date
    private let permissionSource: () -> MicListener.Permission
    private let requester: () async -> Bool
    private var url: URL?
    private var started: Date?
    let bpm: Double
    let limit: Double

    init(bpm: Double = 120, limit: Double = MicCapture.maximumSeconds, now: @escaping () -> Date = Date.init,
         permission: @escaping () -> MicListener.Permission = { MicListener.permission },
         request: @escaping () async -> Bool = { await MicListener.requestPermission() }) {
        self.bpm = bpm
        self.limit = limit
        self.now = now
        permissionSource = permission
        requester = request
    }

    var permission: MicListener.Permission { permissionSource() }
    func requestPermission() async -> Bool { await requester() }
    var level: Float { started == nil ? 0 : 0.5 }
    var reachedLimit: Bool { started.map { now().timeIntervalSince($0) >= limit } ?? false }
    var seconds: Double { started.map { min(limit, max(0, now().timeIntervalSince($0))) } ?? 0 }
    /// Set by tests to stand for a call or another app taking the microphone.
    var interrupted = false
    /// Set by tests to stand for the engine restarting after a route change.
    var restarted = false
    /// Kept only to satisfy the protocol: a synthesised recording has no live buffers, so the UI test's
    /// fake namer names it by the clock instead.
    var liveNamer: LiveSongNamer?

    func start(to url: URL) throws {
        self.url = url
        started = now()
    }

    func stop() async throws -> Double {
        guard let url, let started else { return 0 }
        self.url = nil
        self.started = nil
        let seconds = min(limit, max(0, now().timeIntervalSince(started)))
        let bpm = self.bpm
        try await Task.detached {
            let rate = 44_100.0
            let bars = Int(seconds * bpm / 60) / 4 + 1
            let r = RhythmSynth.render(pattern: .tango, bpm: bpm, bars: bars, sampleRate: rate)
            let n = Int(seconds * rate)
            let samples = Array(r.samples.prefix(n)) + [Float](repeating: 0, count: max(0, n - r.samples.count))
            try AudioFileWriter.write(samples, sampleRate: rate, to: url)
        }.value
        return seconds
    }
}
