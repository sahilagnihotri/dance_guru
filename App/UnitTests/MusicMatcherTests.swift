import DanceGuruStore
import Foundation
import ShazamKit
import SwiftData
import Testing
@testable import DanceGuru

@MainActor
struct MusicMatcherTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    init() throws { container = try DanceGuruSchema.container(storage: .inMemory) }

    static let art = URL(string: "https://example.com/art.jpg")!
    static let music = URL(string: "https://music.apple.com/song/1")!

    @Test func aShazamItemMapsEveryField() {
        let item = SHMediaItem(properties: [.title: "Poema", .artist: "Francisco Canaro", .shazamID: "123",
                                            .artworkURL: Self.art, .appleMusicURL: Self.music])
        let m = SongMatch(item)
        #expect(m.title == "Poema")
        #expect(m.artist == "Francisco Canaro")
        #expect(m.shazamID == "123")
        #expect(m.artworkURL == Self.art)
        #expect(m.appleMusicURL == Self.music)
    }

    @Test func missingFieldsMapToEmptyOrNil() {
        let m = SongMatch(SHMediaItem(properties: [.title: "Poema"]))
        #expect(m.title == "Poema" && m.artist == "")
        #expect(m.artworkURL == nil && m.appleMusicURL == nil && m.shazamID == nil)
    }

    @Test func windowsSkipTheIntroThenTryTheStartThenLater() {
        #expect(ShazamMatcher.windowStarts(duration: 180) == [36, 0, 108])
        // Every window fits inside the song.
        #expect(ShazamMatcher.windowStarts(duration: 20) == [4, 0, 8])
        // Shorter than one window: tried once, from the start.
        #expect(ShazamMatcher.windowStarts(duration: 10) == [0])
        #expect(ShazamMatcher.windowStarts(duration: 0) == [])
    }

    @Test func aFileThatIsNotAudioIsNotSentToShazam() async throws {
        let u = try MusicTestAudio.folder().appendingPathComponent("x.m4a")
        try Data("nope".utf8).write(to: u)
        await #expect(throws: AudioFileError.unreadable) { try await ShazamMatcher().identify(fileAt: u) }
    }

    func song(in context: ModelContext) -> SavedSong {
        let s = SavedSong(createdAt: .now)
        s.title = "Song, 2 Dec 18:40"
        context.insert(s)
        return s
    }

    @Test func aMatchNamesAnUnnamedSong() throws {
        let s = song(in: context)
        let m = SongMatch(title: "Poema", artist: "Canaro", artworkURL: Self.art, appleMusicURL: Self.music, shazamID: "123")
        try MusicLibrary.apply(m, to: s, context: context)
        #expect(s.title == "Poema" && s.artist == "Canaro")
        #expect(s.shazamID == "123" && s.artworkURL == Self.art && s.appleMusicURL == Self.music)
        #expect(s.isNamed)
    }

    @Test func aMatchKeepsTheDancersOwnTitle() throws {
        let s = song(in: context)
        try MusicLibrary.rename(s, title: "Our first dance", artist: "", context: context)
        try MusicLibrary.apply(SongMatch(title: "Poema", artist: "Canaro", shazamID: "123"), to: s, context: context)
        #expect(s.title == "Our first dance" && s.artist == "")
        #expect(s.shazamID == "123", "the link to Shazam is still kept")
    }

    @Test func theFakeGivesWhatTheTestSet() async throws {
        let f = FakeMatcher(.nothing)
        let u = URL(fileURLWithPath: "/nonexistent")
        #expect(try await f.identify(fileAt: u) == nil)
        f.answer = .fail
        await #expect(throws: FakeMatcher.FakeError.offline) { try await f.identify(fileAt: u) }
        f.answer = .match(FakeMatcher.testTango)
        #expect(try await f.identify(fileAt: u)?.title == "Test Tango")
        #expect(f.calls == 3)
    }
}
