import DanceGuruStore
import Foundation
import ShazamKit
import SwiftData
import Testing
@testable import DanceGuru

/// "Add to my Shazam library". Every test uses FakeShazamLibrary: nothing reaches the real library.
@MainActor
struct MusicShazamLibraryTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    init() throws { container = try DanceGuruSchema.container(storage: .inMemory) }

    private func model(_ library: FakeShazamLibrary) throws -> SongRecordingModel {
        SongRecordingModel(capture: SynthCapture(permission: { .granted }, request: { true }), matcher: FakeMatcher(),
                           files: SongFiles(folder: try MusicTestAudio.folder()), shazamLibrary: library)
    }

    private func song(shazamID: String) -> SavedSong {
        let s = SavedSong()
        s.title = "Poema"
        s.artist = "Francisco Canaro"
        s.shazamID = shazamID
        s.appleMusicURLString = "https://music.apple.com/song/1"
        context.insert(s)
        return s
    }

    @Test func aNamedSongIsAddedByItsShazamName() async throws {
        let library = FakeShazamLibrary()
        let message = try await model(library).addToShazam(song(shazamID: "123"))
        #expect(message == "Added to your Shazam library.")
        #expect(library.added == [ShazamEntry(shazamID: "123", title: "Poema", artist: "Francisco Canaro",
                                              appleMusicURL: URL(string: "https://music.apple.com/song/1"))])
    }

    @Test func anUnnamedSongIsNotSent() async throws {
        let library = FakeShazamLibrary()
        let message = try await model(library).addToShazam(song(shazamID: ""))
        #expect(message == "Shazam has not named this song.")
        #expect(library.added.isEmpty, "Shazam would not know a song it never named")
    }

    @Test func aRefusalIsReportedAndNothingIsAdded() async throws {
        let library = FakeShazamLibrary(fails: true)
        let message = try await model(library).addToShazam(song(shazamID: "123"))
        #expect(message == "Could not add it to Shazam: Shazam refused the song.")
        #expect(library.added.isEmpty)
    }

    @Test func theItemCarriesTheNameAndLeavesOutEmptyFields() {
        let full = ShazamEntry(shazamID: "123", title: "Poema", artist: "Francisco Canaro",
                               appleMusicURL: URL(string: "https://music.apple.com/song/1")).mediaItem
        #expect(full.shazamID == "123")
        #expect(full.title == "Poema")
        #expect(full.artist == "Francisco Canaro")
        #expect(full.appleMusicURL == URL(string: "https://music.apple.com/song/1"))
        let bare = ShazamEntry(shazamID: "9", title: "Untitled", artist: "").mediaItem
        #expect(bare.artist == nil, "a blank artist is left out, not sent as empty")
        #expect(bare.artworkURL == nil)
    }

    @Test func theFactoryNeverUsesTheRealLibraryUnderUITests() {
        #expect(MusicFactory.shazamLibrary(uiTesting: true) is FakeShazamLibrary)
        #expect(MusicFactory.shazamLibrary(uiTesting: false) is SystemShazamLibrary)
        #expect(MusicFactory.recordingModel(uiTesting: true).shazamLibrary is FakeShazamLibrary)
    }
}
