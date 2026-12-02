import Foundation
import SwiftData
import Testing
import DanceGuruKit
@testable import DanceGuruStore

@MainActor
@Suite("Saved songs")
struct SavedSongTests {
    /// Held for the whole test: SwiftData traps if a context outlives its container.
    let store: ModelContainer

    init() throws {
        store = try DanceGuruSchema.container(storage: .inMemory)
    }

    @Test func defaults() {
        let s = SavedSong()
        #expect(s.title.isEmpty && s.artist.isEmpty && s.shazamID.isEmpty)
        #expect(s.style == .tango)
        #expect(s.origin == .recorded)
        #expect(!s.isNamed)
        #expect(s.durationSeconds == 0 && s.bpm == 0)
        #expect(s.artworkURL == nil && s.appleMusicURL == nil)
    }

    @Test func unknownRawValuesFallBack() {
        let s = SavedSong()
        s.styleRaw = "foxtrot"
        s.originRaw = "streamed"
        #expect(s.style == .tango)
        #expect(s.origin == .recorded)
        s.style = .vals
        s.origin = .imported
        #expect(s.styleRaw == "vals" && s.originRaw == "imported")
    }

    @Test func namedByShazamOrByTheDancer() {
        let s = SavedSong()
        s.shazamID = "12345"
        #expect(s.isNamed)
        let typed = SavedSong()
        typed.titleTypedByUser = true
        #expect(typed.isNamed)
    }

    @Test func urlsComeFromTheirStrings() {
        let s = SavedSong()
        s.artworkURLString = "https://example.com/a.jpg"
        s.appleMusicURLString = "https://music.apple.com/x"
        #expect(s.artworkURL?.absoluteString == "https://example.com/a.jpg")
        #expect(s.appleMusicURL?.host() == "music.apple.com")
    }

    @Test func theSchemaHoldsSongs() {
        #expect(DanceGuruSchema.models.contains { $0 == SavedSong.self })
    }

    @Test func insertAndFetch() throws {
        let context = store.mainContext
        let s = SavedSong(createdAt: Date(timeIntervalSince1970: 1_000))
        s.title = "La Cumparsita"
        s.audioFileName = "song-1.m4a"
        s.style = .milonga
        context.insert(s)
        try context.save()

        let found = try ModelContext(store).fetch(FetchDescriptor<SavedSong>())
        #expect(found.count == 1)
        #expect(found.first?.title == "La Cumparsita")
        #expect(found.first?.style == .milonga)
        #expect(found.first?.id == s.id)
    }
}
