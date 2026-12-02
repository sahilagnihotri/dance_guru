import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

/// Naming a song while it records (DG-50). The after-save match stays as the fallback.
@MainActor
struct MusicLiveNamingTests {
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

    func model(matcher: FakeMatcher, namer: FakeLiveNamer?) -> SongRecordingModel {
        let clock = self.clock
        let capture = SynthCapture(now: { clock.now }, permission: { .granted }, request: { true })
        return SongRecordingModel(capture: capture, matcher: matcher, files: files, liveNamer: namer, now: { clock.now })
    }

    func waitForLiveMatch(_ m: SongRecordingModel) async throws {
        for _ in 0..<100 where m.liveMatch == nil { try await Task.sleep(for: .milliseconds(20)) }
    }

    static let other = SongMatch(title: "Live Tango", artist: "Live Orchestra", shazamID: "2000")

    @Test func aLiveMatchNamesTheSongAndSkipsTheAfterSaveQuestion() async throws {
        let matcher = FakeMatcher(.match(FakeMatcher.testTango))
        let m = model(matcher: matcher, namer: FakeLiveNamer(match: Self.other, matchAfterSeconds: 0.05))
        await m.start()
        try await waitForLiveMatch(m)
        #expect(m.liveMatch == Self.other, "the title shows before Stop")
        clock.now += 14
        await m.stop(style: .tango, context: context)
        let s = try #require(try context.fetch(FetchDescriptor<SavedSong>()).first)
        #expect(s.title == "Live Tango" && s.artist == "Live Orchestra" && s.shazamID == "2000")
        #expect(matcher.calls == 0, "named live, so Shazam is not asked again after saving")
    }

    @Test func withoutALiveMatchTheAfterSaveMatchStillNamesIt() async throws {
        let matcher = FakeMatcher(.match(FakeMatcher.testTango))
        let namer = FakeLiveNamer(matchAfterBuffers: 1_000_000)   // never answers
        let m = model(matcher: matcher, namer: namer)
        await m.start()
        clock.now += 14
        await m.stop(style: .tango, context: context)
        let s = try #require(try context.fetch(FetchDescriptor<SavedSong>()).first)
        #expect(s.title == "Test Tango")
        #expect(matcher.calls == 1, "the fallback ran")
        #expect(namer.began == 1 && namer.ended >= 1, "the live session was begun and ended")
    }

    @Test func noLiveNamerBehavesAsBefore() async throws {
        let matcher = FakeMatcher()
        let m = model(matcher: matcher, namer: nil)
        await m.start()
        clock.now += 14
        await m.stop(style: .tango, context: context)
        #expect(matcher.calls == 1)
        #expect(m.liveMatch == nil)
    }

    @Test func theFirstLiveMatchWinsAndAnswersOutsideRecordingAreDropped() async throws {
        let m = model(matcher: FakeMatcher(), namer: FakeLiveNamer())
        m.heard(Self.other, recording: UUID())
        #expect(m.liveMatch == nil, "not recording yet: ignored")
        await m.start()
        let id = try #require(m.recordingID)
        m.heard(Self.other, recording: id)
        m.heard(FakeMatcher.testTango, recording: id)
        #expect(m.liveMatch == Self.other, "the first answer is kept")
        m.heard(SongMatch(title: "", artist: ""), recording: id)
        #expect(m.liveMatch == Self.other)
        await m.cancel()
        #expect(m.liveMatch == nil)
        m.heard(FakeMatcher.testTango, recording: id)
        #expect(m.liveMatch == nil, "after the recording ends, a late answer is dropped")
    }

    /// The namer's answer for recording A reaches the model after recording B began: it must not name B.
    @Test func aLateAnswerFromTheLastRecordingDoesNotNameTheNextOne() async throws {
        let m = model(matcher: FakeMatcher(.nothing), namer: FakeLiveNamer())
        await m.start()
        let first = try #require(m.recordingID)
        await m.cancel()
        #expect(m.recordingID == nil)
        await m.start()
        let second = try #require(m.recordingID)
        #expect(second != first, "each recording has its own id")
        m.heard(Self.other, recording: first)
        #expect(m.liveMatch == nil, "an answer heard in the earlier recording is ignored")
        m.heard(FakeMatcher.testTango, recording: second)
        #expect(m.liveMatch == FakeMatcher.testTango)
        await m.cancel()
    }

    @Test func cancellingEndsTheLiveSessionAndSavesNothing() async throws {
        let namer = FakeLiveNamer(matchAfterSeconds: 0.05)
        let matcher = FakeMatcher()
        let m = model(matcher: matcher, namer: namer)
        await m.start()
        try await waitForLiveMatch(m)
        await m.cancel()
        #expect(namer.ended >= 1)
        #expect(try context.fetch(FetchDescriptor<SavedSong>()).isEmpty)
        #expect(matcher.calls == 0)
        // A new recording starts clean: the old answer is not carried over.
        await m.start()
        #expect(m.liveMatch == nil, "checked at once, before the fake's 50 ms answer")
        await m.cancel()
    }

    @Test func aLiveAnswerAfterStopIsNotUsed() async throws {
        let matcher = FakeMatcher(.nothing)
        let namer = FakeLiveNamer(matchAfterSeconds: 0.4)
        let m = model(matcher: matcher, namer: namer)
        await m.start()
        clock.now += 14
        await m.stop(style: .tango, context: context)   // stops long before the namer answers
        try await Task.sleep(for: .milliseconds(600))
        #expect(m.liveMatch == nil, "the answer arrived after Stop and was dropped")
        let s = try #require(try context.fetch(FetchDescriptor<SavedSong>()).first)
        #expect(!s.isNamed, "Shazam found nothing after saving, and the late live answer did not name it")
    }
}
