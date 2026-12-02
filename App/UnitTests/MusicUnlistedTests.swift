import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

/// Recordings with no library record: listed, added back, or deleted, one at a time and only by the dancer.
@MainActor
struct MusicUnlistedTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
        try FileManager.default.createDirectory(at: files.folder, withIntermediateDirectories: true)
    }

    /// A 20 s synth file placed straight into the music folder, with no record.
    @discardableResult
    func drop(_ name: String, seconds: Double = 20) throws -> URL {
        let u = files.url(for: name)
        try MusicTestAudio.writeSynth(to: u, seconds: seconds)
        return u
    }

    func listed() throws -> [UnlistedRecording] {
        UnlistedRecordings.find(files: files, songs: try context.fetch(FetchDescriptor<SavedSong>()))
    }

    @Test func listsOnlyAudioWithNoRecordAndIgnoresSidecars() async throws {
        let temp = root.appendingPathComponent("\(UUID().uuidString).m4a")
        try MusicTestAudio.writeSynth(to: temp, seconds: 20)
        let song = try MusicLibrary.save(temp, origin: .recorded, style: .tango, duration: 20, files: files, context: context)
        try files.writeGrid(.empty(durationSeconds: 20), for: song.audioFileName)
        try files.setCorrected(true, for: song.audioFileName)
        try drop("lost-1.m4a")
        try drop("lost-2.m4a", seconds: 12)
        try Data("not audio".utf8).write(to: files.url(for: "notes.txt"))
        // A sidecar whose song is gone: not a recording of its own.
        try files.writeGrid(.empty(durationSeconds: 5), for: "lost-1.m4a")

        let found = try listed()
        #expect(Set(found.map(\.name)) == ["lost-1.m4a", "lost-2.m4a"], "the listed song, its sidecars and the text file are not offered")
        #expect(abs((found.first { $0.name == "lost-2.m4a" }?.duration ?? 0) - 12) < 0.2)
        #expect((found.first?.bytes ?? 0) > 0)
    }

    @Test func nothingIsListedWhenEveryFileHasARecord() throws {
        #expect(try listed().isEmpty)
        let temp = root.appendingPathComponent("\(UUID().uuidString).m4a")
        try MusicTestAudio.writeSynth(to: temp, seconds: 20)
        try MusicLibrary.save(temp, origin: .recorded, style: .tango, duration: 20, files: files, context: context)
        #expect(try listed().isEmpty)
    }

    @Test func addingBackMakesARecordForTheFileInPlaceThenAnalysesAndNamesIt() async throws {
        let url = try drop("lost.m4a", seconds: 30)
        let bytes = try Data(contentsOf: url)
        let item = try #require(try listed().first)
        let song = try UnlistedRecordings.addBack(item, style: .tango, files: files, context: context)
        #expect(song.audioFileName == "lost.m4a" && abs(song.durationSeconds - 30) < 0.2)
        #expect(try Data(contentsOf: url) == bytes, "the file is the same file, not moved or copied")
        #expect(try listed().isEmpty, "it is listed no more")
        #expect(try context.fetch(FetchDescriptor<SavedSong>()).count == 1)

        let model = SongRecordingModel(capture: SynthCapture(), matcher: FakeMatcher(), files: files)
        await model.analyseAndName(song, context: context)
        #expect(abs(song.bpm - 120) < 3, "analysed: \(song.bpm)")
        #expect(song.title == FakeMatcher.testTango.title, "named: \(song.title)")
        #expect(files.readGrid(for: "lost.m4a") != nil)
        // A second add back of the same file is refused: no duplicate record.
        #expect(throws: UnlistedRecordings.Problem.alreadyListed) {
            try UnlistedRecordings.addBack(item, style: .tango, files: files, context: context)
        }
        #expect(try context.fetch(FetchDescriptor<SavedSong>()).count == 1)
    }

    @Test func deletingRemovesTheFileAndItsSidecarsAndNothingElse() throws {
        let doomed = try drop("doomed.m4a")
        try files.writeGrid(.empty(durationSeconds: 20), for: "doomed.m4a")
        try files.setCorrected(true, for: "doomed.m4a")
        let kept = try drop("kept.m4a")
        let item = try #require(try listed().first { $0.name == "doomed.m4a" })
        try UnlistedRecordings.delete(item, files: files, context: context)
        #expect(!FileManager.default.fileExists(atPath: doomed.path))
        #expect(!FileManager.default.fileExists(atPath: files.gridURL(for: "doomed.m4a").path))
        #expect(!FileManager.default.fileExists(atPath: files.tappedURL(for: "doomed.m4a").path))
        // Invariant: another unlisted file is untouched, so a delete reaches only the one chosen.
        #expect(FileManager.default.fileExists(atPath: kept.path))
        #expect(try listed().map(\.name) == ["kept.m4a"])
        #expect(throws: UnlistedRecordings.Problem.gone) { try UnlistedRecordings.delete(item, files: files, context: context) }
    }

    /// A record can arrive from the cloud after the list was drawn: deleting must then refuse, or a
    /// restored phone would lose a real song.
    @Test func aFileWhoseRecordHasArrivedIsNotDeleted() throws {
        let url = try drop("arrived.m4a")
        let item = try #require(try listed().first)
        let song = SavedSong()
        song.audioFileName = "arrived.m4a"
        context.insert(song)
        try context.save()
        #expect(throws: UnlistedRecordings.Problem.alreadyListed) {
            try UnlistedRecordings.delete(item, files: files, context: context)
        }
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}
