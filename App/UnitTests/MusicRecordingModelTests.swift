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

    @Test func theFactoryUsesFakesUnderUITests() {
        #expect(MusicFactory.capture(uiTesting: true) is SynthCapture)
        #expect(MusicFactory.matcher(uiTesting: true) is FakeMatcher)
        #expect(MusicFactory.matcher(uiTesting: false) is ShazamMatcher)
        #expect(MusicFactory.files(uiTesting: true).folder.lastPathComponent == "UITestMusic")
        #expect(MusicFactory.files(uiTesting: false).folder.lastPathComponent == "Music")
    }
}
