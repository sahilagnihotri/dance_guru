import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

/// Calls back to the test while Shazam is "being asked", so the test can look at what is saved then.
private final class SpyMatcher: SongMatcher, @unchecked Sendable {
    let onIdentify: @MainActor @Sendable () -> Void
    init(_ onIdentify: @escaping @MainActor @Sendable () -> Void) { self.onIdentify = onIdentify }
    func identify(fileAt url: URL) async throws -> SongMatch? {
        await onIdentify()
        return FakeMatcher.testTango
    }
}

@MainActor
final class SongTestClock {
    var now = Date(timeIntervalSince1970: 1_796_000_000)
}

@MainActor
struct MusicRecordingModelTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    let clock = SongTestClock()
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
    }

    func capture(_ permission: MicListener.Permission = .granted, grants: Bool = true) -> SynthCapture {
        let clock = self.clock
        return SynthCapture(now: { clock.now }, permission: { permission }, request: { grants })
    }

    func songs() throws -> [SavedSong] { try context.fetch(FetchDescriptor<SavedSong>()) }

    @Test func recordingSavesAnalysesAndNamesTheSong() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        #expect(m.state == .recording(since: clock.now))
        let temp = try #require(m.tempURL)
        clock.now += 14
        await m.stop(style: .tango, context: context)
        let s = try #require(try songs().first)
        #expect(m.state == .done(s.id))
        #expect(s.title == "Test Tango" && s.artist == "Test Orchestra" && s.isNamed)
        #expect(abs(s.bpm - 120) < 1.5, "bpm \(s.bpm)")
        #expect(abs(s.durationSeconds - 14) < 0.1)
        #expect(s.origin == .recorded)
        #expect(files.exists(s.audioFileName))
        #expect(files.readGrid(for: s.audioFileName)?.isUsable == true)
        #expect(!FileManager.default.fileExists(atPath: temp.path), "the temporary file was moved in")
    }

    @Test func theSongIsSavedBeforeShazamIsAsked() async throws {
        var seen: (count: Int, state: SongRecordingModel.State?) = (-1, nil)
        var model: SongRecordingModel?
        let context = self.context
        let spy = SpyMatcher {
            if seen.state == nil { seen = ((try? context.fetchCount(FetchDescriptor<SavedSong>())) ?? -1, model?.state) }
        }
        let m = SongRecordingModel(capture: capture(), matcher: spy, files: files, now: { [clock] in clock.now })
        model = m
        await m.start()
        clock.now += 12
        await m.stop(style: .tango, context: context)
        #expect(seen.count == 1, "saved before naming")
        #expect(seen.state == .naming)
        let s = try #require(try songs().first)
        #expect(s.bpm > 0, "analysed before naming")
    }

    @Test func noMatchKeepsTheDatedTitle() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(.nothing), files: files, now: { [clock] in clock.now })
        await m.start()
        clock.now += 12
        await m.stop(style: .tango, context: context)
        let s = try #require(try songs().first)
        #expect(s.title.hasPrefix("Song, ") && !s.isNamed)
        #expect(m.state == .done(s.id))
    }

    @Test func aShazamFailureKeepsTheSongWithoutAnError() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(.fail), files: files, now: { [clock] in clock.now })
        await m.start()
        clock.now += 12
        await m.stop(style: .tango, context: context)
        let s = try #require(try songs().first)
        #expect(m.state == .done(s.id))
        #expect(files.exists(s.audioFileName))
    }

    @Test func aRecordingTooShortSavesNothing() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        let temp = try #require(m.tempURL)
        clock.now += 9
        await m.stop(style: .tango, context: context)
        #expect(try songs().isEmpty)
        #expect(m.state == .failed("Record at least 10 seconds of the song."))
        #expect(!FileManager.default.fileExists(atPath: temp.path), "the short recording is removed")
    }

    @Test func aRefusedMicrophoneStartsNothing() async throws {
        let c = capture(.denied)
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files)
        await m.start()
        #expect(m.state == .micDenied)
        #expect(m.tempURL == nil)
        #expect(c.level == 0, "never started")
    }

    @Test func refusingWhenAskedStartsNothing() async throws {
        let m = SongRecordingModel(capture: capture(.undetermined, grants: false), matcher: FakeMatcher(), files: files)
        await m.start()
        #expect(m.state == .micDenied)
        let ok = SongRecordingModel(capture: capture(.undetermined, grants: true), matcher: FakeMatcher(), files: files)
        await ok.start()
        #expect(ok.isRecording)
    }

    /// A full recording stops and saves itself instead of counting on while nothing is written.
    @Test func aFullRecordingStopsAndSavesItself() async throws {
        let clock = self.clock
        let c = SynthCapture(limit: 12, now: { clock.now }, permission: { .granted }, request: { true })
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { clock.now })
        await m.start()
        clock.now += 11
        await m.stopIfFull(style: .tango, context: context)
        #expect(m.isRecording, "not full yet")
        clock.now += 1
        await m.stopIfFull(style: .tango, context: context)
        let s = try #require(try songs().first)
        #expect(m.state == .done(s.id))
        #expect(abs(s.durationSeconds - 12) < 0.1)
    }

    /// Leaving the app while recording is said on the sheet, and a new recording starts clean.
    @Test func leavingTheAppWarnsOfAGap() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        m.noteLeftApp()
        #expect(!m.leftApp, "nothing is recording")
        await m.start()
        #expect(m.gapWarning == nil)
        m.noteLeftApp()
        #expect(m.gapWarning?.contains("left the screen") == true)
        await m.cancel()
        #expect(m.gapWarning == nil)
        await m.start()
        #expect(m.gapWarning == nil, "a new recording starts without the old warning")
    }

    /// A call or another app taking the microphone is said on the sheet.
    @Test func anInterruptionIsSaid() async throws {
        let c = capture()
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        c.interrupted = true
        #expect(m.gapWarning?.contains("took the microphone") == true)
    }

    /// After a route change the engine restarts and the file has a silent seam: the sheet says so, and the
    /// recording can still be saved.
    @Test func aRestartedEngineIsSaidAsAGap() async throws {
        let c = capture()
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        #expect(m.gapWarning == nil)
        c.restarted = true
        #expect(m.gapWarning?.contains("silent gap") == true)
        #expect(m.isRecording)
    }

    /// The timer shows what was recorded, capped at the limit, not the wall clock.
    @Test func synthSecondsFollowTheRecordingUpToTheLimit() throws {
        let clock = self.clock
        let c = SynthCapture(limit: 12, now: { clock.now }, permission: { .granted }, request: { true })
        #expect(c.seconds == 0)
        try c.start(to: root.appendingPathComponent("t.m4a"))
        clock.now += 5
        #expect(c.seconds == 5)
        clock.now += 30
        #expect(c.seconds == 12)
    }

    @Test func cancelSavesNothing() async throws {
        let m = SongRecordingModel(capture: capture(), matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        let temp = try #require(m.tempURL)
        clock.now += 30
        await m.cancel()
        #expect(m.state == .idle)
        #expect(try songs().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: temp.path))
    }

    /// The recording's audio session comes up off the main thread (the system warns that `setActive` on
    /// the main thread can hang the UI); the state says recording only once the capture really started.
    @Test func recordingSetsUpTheSessionOffTheMainThread() async throws {
        let probe = SessionSetupProbe(hold: true)
        let c = SessionCapture(probe)
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        let start = Task { await m.start() }
        try await probe.waitUntilEntered()
        #expect(m.state == .idle && m.startingURL != nil, "not recording until the capture started")
        probe.release()
        await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(c.syncStarts == 0, "the synchronous starter, which activates on the main thread, is not used")
        #expect(m.state == .recording(since: clock.now) && m.tempURL != nil && m.startingURL == nil)
        #expect(c.engine.tapInstalls == 1)
        await m.cancel()
    }

    /// Cancel while the session comes up: nothing records, no file is left, and a new start works.
    @Test func aCancelWhileTheSessionComesUpRecordsNothing() async throws {
        let probe = SessionSetupProbe(hold: true)
        let c = SessionCapture(probe)
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        let start = Task { await m.start() }
        try await probe.waitUntilEntered()
        let url = try #require(m.startingURL)
        // Not awaited before the release: were it let through, it would wait on the held setup too.
        let second = Task { await m.start() }
        try await Task.sleep(for: .milliseconds(50))
        #expect(m.startingURL == url, "a second start while the first comes up is refused")
        await m.cancel()
        probe.release()
        probe.release()
        await start.value
        await second.value
        #expect(m.state == .idle && m.tempURL == nil && m.startingURL == nil, "the cancel came last")
        #expect(c.engine.tapInstalls == 0, "the capture never started")
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    /// A session that will not come up: the sheet says the microphone could not start, as it did when
    /// the synchronous start threw, and nothing records.
    @Test func aFailedSessionSetupShowsTheMicrophoneFailure() async throws {
        let c = SessionCapture(sessionSetup: { throw SessionSetupFailure() })
        let m = SongRecordingModel(capture: c, matcher: FakeMatcher(), files: files, now: { [clock] in clock.now })
        await m.start()
        #expect(m.state == .failed("The microphone could not start."))
        #expect(m.tempURL == nil && m.startingURL == nil && !m.isRecording)
        #expect(c.engine.tapInstalls == 0, "the capture never started")
    }

    @Test func theFactoryUsesFakesUnderUITests() {
        #expect(MusicFactory.capture(uiTesting: true) is SynthCapture)
        #expect(MusicFactory.matcher(uiTesting: true) is FakeMatcher)
        #expect(MusicFactory.matcher(uiTesting: false) is ShazamMatcher)
        #expect(MusicFactory.files(uiTesting: true).folder.lastPathComponent == "UITestMusic")
        #expect(MusicFactory.files(uiTesting: false).folder.lastPathComponent == "Music")
    }
}

/// A MicCapture on a fake engine (no microphone) with a stand in session setup, granted permission. Its
/// synchronous `start(to:)` only counts: the real one would activate the real audio session.
@MainActor
final class SessionCapture: AudioCapture {
    let engine = FakeCaptureEngine()
    let mic: MicCapture
    private(set) var syncStarts = 0

    convenience init(_ probe: SessionSetupProbe) { self.init(sessionSetup: { probe.run() }) }

    init(sessionSetup: @escaping @Sendable () throws -> Void) {
        mic = MicCapture(engine: engine, center: NotificationCenter(), sessionSetup: sessionSetup)
    }

    var permission: MicListener.Permission { .granted }
    func requestPermission() async -> Bool { true }
    func start(to url: URL) throws { syncStarts += 1 }
    func startActivatingSession(to url: URL) async throws { try await mic.startActivatingSession(to: url) }
    func stop() async throws -> Double { try await mic.stop() }
    var level: Float { mic.level }
    var reachedLimit: Bool { mic.reachedLimit }
    var seconds: Double { mic.seconds }
    var interrupted: Bool { mic.interrupted }
    var restarted: Bool { mic.restarted }
    var liveNamer: LiveSongNamer? {
        get { mic.liveNamer }
        set { mic.liveNamer = newValue }
    }
}
