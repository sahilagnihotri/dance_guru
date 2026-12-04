import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

@MainActor
struct MusicLibraryTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
    }

    static let date = Date(timeIntervalSince1970: 1_796_000_000)

    func tempSong(seconds: Double = 20) throws -> URL {
        let u = root.appendingPathComponent("\(UUID().uuidString).m4a")
        try MusicTestAudio.writeSynth(to: u, seconds: seconds)
        return u
    }

    @Test func savingMovesTheAudioInAndRecordsIt() throws {
        let temp = try tempSong()
        let s = try MusicLibrary.save(temp, origin: .recorded, style: .vals, duration: 20, at: Self.date,
                                      files: files, context: context)
        #expect(!FileManager.default.fileExists(atPath: temp.path), "moved, not copied")
        #expect(files.exists(s.audioFileName))
        #expect(s.audioFileName.hasPrefix("song-") && s.audioFileName.hasSuffix(".m4a"))
        let all = try context.fetch(FetchDescriptor<SavedSong>())
        #expect(all.count == 1)
        #expect(all.first?.style == .vals && all.first?.origin == .recorded && all.first?.durationSeconds == 20)
        #expect(all.first?.title.hasPrefix("Song, ") == true)
        #expect(all.first?.isNamed == false)
    }

    @Test func placeholderTitleNamesTheDayAndTime() {
        let t = MusicLibrary.placeholderTitle(at: Self.date, timeZone: TimeZone(identifier: "UTC")!)
        // 1_796_000_000 is 2026-11-30 00:53:20 UTC (checked with `date -u -r`).
        #expect(t == "Song, 30 Nov 00:53")
    }

    @Test func twoSongsInTheSameSecondKeepSeparateFiles() throws {
        let a = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 1, at: Self.date,
                                      files: files, context: context)
        let b = try MusicLibrary.save(try tempSong(), origin: .imported, style: .tango, duration: 1, at: Self.date,
                                      files: files, context: context)
        #expect(a.audioFileName != b.audioFileName)
        #expect(files.exists(a.audioFileName) && files.exists(b.audioFileName))
    }

    @Test func analysingASavedSongFindsItsBeatsAndKeepsTheGrid() async throws {
        let s = try MusicLibrary.save(try tempSong(seconds: 30), origin: .recorded, style: .tango, duration: 0,
                                      at: Self.date, files: files, context: context)
        let g = try await MusicLibrary.analyse(files.url(for: s.audioFileName), style: .tango)
        #expect(g.isUsable, "confidence \(g.confidence)")
        #expect(abs(g.bpm - 120) < 1.5, "bpm \(g.bpm) through an AAC round trip")
        try MusicLibrary.apply(g, to: s, files: files, context: context)
        #expect(abs(s.bpm - g.bpm) < 1e-9)
        #expect(abs(s.durationSeconds - 30) < 0.2)
        #expect(files.readGrid(for: s.audioFileName) == g, "the sidecar reads back the same grid")
    }

    @Test func anUnusableGridLeavesNoTempo() throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 20, at: Self.date,
                                      files: files, context: context)
        // A tempo guess held with too little confidence to dance to.
        let weak = BeatGrid(bpm: 118, beatTimes: (0..<40).map { Double($0) * 0.5 }, downbeatTimes: [0],
                            confidence: 0.1, durationSeconds: 20)
        #expect(!weak.isUsable)
        try MusicLibrary.apply(weak, to: s, files: files, context: context)
        #expect(s.bpm == 0)
    }

    @Test func aMissingGridIsFoundAgain() async throws {
        let s = try MusicLibrary.save(try tempSong(seconds: 30), origin: .recorded, style: .tango, duration: 30,
                                      at: Self.date, files: files, context: context)
        #expect(files.readGrid(for: s.audioFileName) == nil)
        let g = try #require(try await MusicLibrary.grid(for: s, files: files, context: context))
        #expect(g.isUsable)
        #expect(files.readGrid(for: s.audioFileName) == g, "written so the next practice does not analyse again")
        // A newer format on disk is analysed again rather than misread.
        var newer = g
        newer.version = BeatGrid.formatVersion + 1
        try JSONEncoder().encode(newer).write(to: files.gridURL(for: s.audioFileName))
        let again = try #require(try await MusicLibrary.grid(for: s, files: files, context: context))
        #expect(again.version == BeatGrid.formatVersion)
    }

    @Test func aSongOnAnotherDeviceHasNoGrid() async throws {
        let s = SavedSong(createdAt: Self.date)
        s.audioFileName = "song-elsewhere.m4a"
        context.insert(s)
        #expect(try await MusicLibrary.grid(for: s, files: files, context: context) == nil)
    }

    @Test func renamingKeepsTheDancersTitle() throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 20, at: Self.date,
                                      files: files, context: context)
        try MusicLibrary.rename(s, title: "  Poema ", artist: "Canaro", context: context)
        #expect(s.title == "Poema" && s.artist == "Canaro" && s.isNamed)
        try MusicLibrary.rename(s, title: "   ", artist: "x", context: context)
        #expect(s.title == "Poema", "an empty title is ignored")
    }

    @Test func changingTheStyleFindsTheBeatsAgain() async throws {
        let u = root.appendingPathComponent("vals.m4a")
        try MusicTestAudio.writeSynth(to: u, pattern: .vals, bpm: 165, seconds: 30)
        let s = try MusicLibrary.save(u, origin: .imported, style: .tango, duration: 30, at: Self.date,
                                      files: files, context: context)
        try await MusicLibrary.setStyle(.vals, of: s, files: files, context: context)
        #expect(s.style == .vals)
        let g = try #require(files.readGrid(for: s.audioFileName))
        #expect(abs(g.bpm - 165) / 165 < 0.03, "bpm \(g.bpm) with the vals tempo prior")
        #expect(abs(s.bpm - g.bpm) < 1e-9)
    }

    @Test func deletingRemovesAudioGridAndRecord() throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 20, at: Self.date,
                                      files: files, context: context)
        try files.writeGrid(.empty(durationSeconds: 1), for: s.audioFileName)
        let name = s.audioFileName
        try MusicLibrary.delete(s, files: files, context: context)
        #expect(!files.exists(name))
        #expect(!FileManager.default.fileExists(atPath: files.gridURL(for: name).path), "no orphan sidecar")
        #expect(try context.fetchCount(FetchDescriptor<SavedSong>()) == 0)
    }

    /// The record syncs but the audio stays on the device that recorded it. Deleting the record here
    /// would delete it there too, by sync, and leave that device's only copy of the recording orphaned.
    @Test func aSongOnAnotherDeviceIsNotDeletedFromHere() throws {
        let s = SavedSong(createdAt: Self.date)
        s.audioFileName = "song-elsewhere.m4a"
        context.insert(s)
        try context.save()
        #expect(!MusicLibrary.canDelete(s, files: files))
        #expect(throws: MusicLibrary.DeleteError.onAnotherDevice) {
            try MusicLibrary.delete(s, files: files, context: context)
        }
        #expect(try context.fetchCount(FetchDescriptor<SavedSong>()) == 1, "the record is kept")
    }

    /// DG-48: the record of a song whose device is gone can be removed. Invariant for the second half:
    /// a song with its audio here is never removed this way, because that would leave the audio unlisted.
    @Test func aSongWhoseAudioIsGoneCanBeRemovedFromTheLibrary() throws {
        let s = SavedSong(createdAt: Self.date)
        s.audioFileName = "song-elsewhere.m4a"
        context.insert(s)
        try context.save()
        try MusicLibrary.removeFromLibrary(s, files: files, context: context)
        #expect(try context.fetchCount(FetchDescriptor<SavedSong>()) == 0)
    }

    @Test func aSongWithItsAudioHereIsNotRemovedFromTheLibrary() throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 20,
                                      at: Self.date, files: files, context: context)
        #expect(throws: MusicLibrary.RemoveError.audioIsHere) {
            try MusicLibrary.removeFromLibrary(s, files: files, context: context)
        }
        #expect(try context.fetchCount(FetchDescriptor<SavedSong>()) == 1, "record kept")
        #expect(files.exists(s.audioFileName), "audio untouched")
    }

    @Test func aSongOnThisDeviceCanBeDeleted() throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .recorded, style: .tango, duration: 20,
                                      at: Self.date, files: files, context: context)
        #expect(MusicLibrary.canDelete(s, files: files))
    }

    @Test func readingConvertsToMonoAtTheAskedRate() throws {
        let u = root.appendingPathComponent("r.wav")
        try MusicTestAudio.writeSynth(to: u, seconds: 10)
        let all = try AudioFileReader.read(u)
        #expect(all.sampleRate == 44_100)
        #expect(abs(all.seconds - 10) < 0.01)
        let part = try AudioFileReader.read(u, start: 2, duration: 3, sampleRate: 16_000)
        #expect(part.sampleRate == 16_000)
        #expect(abs(part.seconds - 3) < 0.02, "\(part.seconds)")
        #expect(abs(AudioFileReader.duration(of: u) - 10) < 0.01)
    }

    @Test func aFileThatIsNotAudioCannotBeRead() throws {
        let u = root.appendingPathComponent("fake.mp3")
        try Data("not audio at all".utf8).write(to: u)
        #expect(throws: AudioFileError.unreadable) { try AudioFileReader.read(u) }
        #expect(AudioFileReader.duration(of: u) == 0)
    }

    /// DG-89: the record sheet's style menu reads as the style's song tag. Every label is distinct, so the two
    /// tangos never show the same word.
    @Test func recordStyleMenuLabelsAreDistinct() {
        let labels = Style.allCases.map(SongStyleMenu.label)
        #expect(labels == ["Tango", "Milonga", "Vals", "Ballroom tango"])
        #expect(Set(labels).count == labels.count, "\(labels)")
    }

    /// DG-91: a new recording or import takes the style chosen on Learn and Practice, tango before settings exist.
    @Test func newSongsTakeTheChosenStyle() {
        #expect(MusicLibrary.newSongStyle([]) == .tango)
        let settings = UserSettings()
        settings.style = .ballroomTango
        #expect(MusicLibrary.newSongStyle([settings]) == .ballroomTango)
        settings.style = .milonga
        #expect(MusicLibrary.newSongStyle([settings]) == .milonga)
    }

    /// DG-91: Practice offers the chosen style's songs, in their order, and every song when asked.
    @Test func practiceSongListFollowsTheChosenStyle() {
        func song(_ title: String, _ style: Style) -> SavedSong {
            let s = SavedSong()
            s.title = title
            s.style = style
            return s
        }
        let all = [song("A", .tango), song("B", .ballroomTango), song("C", .milonga), song("D", .ballroomTango)]
        #expect(PracticeView.songs(all, style: .ballroomTango, showAll: false).map(\.title) == ["B", "D"])
        #expect(PracticeView.songs(all, style: .tango, showAll: false).map(\.title) == ["A"])
        #expect(PracticeView.songs(all, style: .vals, showAll: false).isEmpty)
        #expect(PracticeView.songs(all, style: .vals, showAll: true).map(\.title) == ["A", "B", "C", "D"])
    }

    /// DG-106: an old tango-tagged song is retagged ballroom tango, persists, and moves lists in Practice.
    @Test func retaggingASongMovesItIntoThatStylesPracticeList() async throws {
        let s = try MusicLibrary.save(try tempSong(), origin: .imported, style: .tango, duration: 20, at: Self.date,
                                      files: files, context: context)
        #expect(PracticeView.songs([s], style: .ballroomTango, showAll: false).isEmpty)
        try await MusicLibrary.setStyle(.ballroomTango, of: s, files: files, context: context)
        let fresh = ModelContext(container)
        let stored = try fresh.fetch(FetchDescriptor<SavedSong>())
        #expect(stored.map(\.style) == [.ballroomTango], "saved, visible from another context")
        #expect(PracticeView.songs(stored, style: .ballroomTango, showAll: false).map(\.id) == [s.id])
        #expect(PracticeView.songs(stored, style: .tango, showAll: false).isEmpty)
    }
}
