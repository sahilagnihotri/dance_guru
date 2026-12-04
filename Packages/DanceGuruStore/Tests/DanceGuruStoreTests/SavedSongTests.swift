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

    // MARK: DG-54, one record per file

    func song(_ file: String, at seconds: Double, id: String? = nil, in context: ModelContext) -> SavedSong {
        let s = SavedSong(createdAt: Date(timeIntervalSince1970: seconds))
        if let id { s.id = UUID(uuidString: id)! }
        s.audioFileName = file
        context.insert(s)
        return s
    }

    /// A recording added back with its placeholder name, then the old record for the same file arrives from
    /// CloudKit: one record stays, the oldest, carrying the old record's Shazam name and tempo.
    @Test func mergeKeepsOneRecordPerFile() throws {
        let context = store.mainContext
        let addedBack = song("a.m4a", at: 2_000, in: context)
        addedBack.title = "Song, 2 Dec 18:40"
        addedBack.durationSeconds = 180
        try context.save()
        let delivered = song("a.m4a", at: 1_000, in: context)
        delivered.title = "La Cumparsita"
        delivered.artist = "Juan D'Arienzo"
        delivered.shazamID = "999"
        delivered.bpm = 120
        let other = song("b.m4a", at: 1_500, in: context)
        try context.save()

        #expect(try SongStore.mergeDuplicates(in: context) == 1)
        let all = try context.fetch(FetchDescriptor<SavedSong>())
        #expect(all.count == 2)
        let kept = try #require(all.first { $0.audioFileName == "a.m4a" })
        #expect(kept.id == delivered.id, "the oldest record is kept")
        #expect(kept.title == "La Cumparsita" && kept.artist == "Juan D'Arienzo" && kept.shazamID == "999")
        #expect(kept.bpm == 120 && kept.durationSeconds == 180, "what either record knew is kept")
        #expect(all.contains { $0.id == other.id }, "a different file is not touched")
        #expect(try SongStore.mergeDuplicates(in: context) == 0, "a second run finds nothing")
    }

    /// The kept record does not depend on which arrived first or what a device has renamed since: two devices
    /// holding the same pair keep the same one, so neither deletes the record the other kept.
    @Test func mergeKeepsTheSameRecordOnEveryDevice() throws {
        let a = "00000000-0000-0000-0000-00000000000A", b = "00000000-0000-0000-0000-00000000000B"
        var keptIDs: [UUID] = []
        for order in [[a, b], [b, a]] {
            let container = try DanceGuruSchema.container(storage: .inMemory)
            let context = container.mainContext
            for id in order {
                let s = song("same.m4a", at: 1_000, id: id, in: context)
                if id == order[0] { s.title = "Typed here"; s.titleTypedByUser = true }
            }
            try context.save()
            try SongStore.mergeDuplicates(in: context)
            let all = try context.fetch(FetchDescriptor<SavedSong>())
            #expect(all.count == 1)
            keptIDs.append(try #require(all.first).id)
            #expect(all.first?.title == "Typed here", "a typed name wins whichever record carried it")
        }
        #expect(keptIDs[0] == keptIDs[1] && keptIDs[0].uuidString == a, "same createdAt: the lower id is kept")
    }

    /// A kept record already named by the dancer keeps its name over a removed record's Shazam match; records
    /// with no file name are never merged.
    @Test func mergeKeepsATypedNameAndIgnoresEmptyFileNames() throws {
        let context = store.mainContext
        let kept = song("c.m4a", at: 1_000, in: context)
        kept.title = "Mine"
        kept.titleTypedByUser = true
        let later = song("c.m4a", at: 2_000, in: context)
        later.title = "Shazam's"
        later.shazamID = "1"
        later.artworkURLString = "https://example.com/art.jpg"
        _ = song("", at: 1_000, in: context)
        _ = song("", at: 2_000, in: context)
        try context.save()

        #expect(try SongStore.mergeDuplicates(in: context) == 1)
        #expect(kept.title == "Mine" && kept.titleTypedByUser && kept.shazamID.isEmpty)
        #expect(kept.artworkURLString == "https://example.com/art.jpg", "an empty field is filled")
        #expect(try context.fetchCount(FetchDescriptor<SavedSong>()) == 3)
    }
}
