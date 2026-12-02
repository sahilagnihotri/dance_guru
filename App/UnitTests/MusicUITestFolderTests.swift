import Foundation
import Testing
@testable import DanceGuru

/// The UI test song folder is emptied on a -ui-testing launch. The clear must reach only inside a folder
/// named UITestMusic. Every test here works in its own temporary directory, never the real one.
struct MusicUITestFolderTests {
    let root: URL
    let fm = FileManager.default

    init() throws {
        root = try MusicTestAudio.folder()
    }

    func write(_ url: URL) throws {
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: url)
    }

    @Test func clearsEverythingInsideTheFolderAndNothingBesideIt() throws {
        let folder = root.appendingPathComponent(SongFiles.uiTestFolderName, isDirectory: true)
        try write(folder.appendingPathComponent("song.m4a"))
        try write(folder.appendingPathComponent("song.m4a.beats.json"))
        try write(folder.appendingPathComponent("nested/inner.m4a"))
        let beside = root.appendingPathComponent("beside.m4a")
        try write(beside)
        // A link inside the folder to a file outside it: the link goes, the file it points to stays.
        let outside = root.appendingPathComponent("outside/real.m4a")
        try write(outside)
        try fm.createSymbolicLink(at: folder.appendingPathComponent("link.m4a"), withDestinationURL: outside)

        try SongFiles.clearUITestFolder(folder)
        #expect(try fm.contentsOfDirectory(atPath: folder.path).isEmpty, "the folder is empty")
        #expect(fm.fileExists(atPath: folder.path), "the folder itself is kept")
        #expect(fm.fileExists(atPath: beside.path), "a file beside the folder is untouched")
        #expect(fm.fileExists(atPath: outside.path), "the target of a link inside is untouched")
    }

    @Test func refusesAFolderWithAnotherName() throws {
        let music = root.appendingPathComponent("Music", isDirectory: true)
        let song = music.appendingPathComponent("song.m4a")
        try write(song)
        #expect(throws: SongFiles.ClearRefused.notTheUITestFolder) { try SongFiles.clearUITestFolder(music) }
        #expect(fm.fileExists(atPath: song.path))
    }

    @Test func refusesAFolderThatIsALink() throws {
        let real = root.appendingPathComponent("RealMusic", isDirectory: true)
        let song = real.appendingPathComponent("song.m4a")
        try write(song)
        let link = root.appendingPathComponent(SongFiles.uiTestFolderName)
        try fm.createSymbolicLink(at: link, withDestinationURL: real)
        #expect(throws: SongFiles.ClearRefused.symbolicLink) { try SongFiles.clearUITestFolder(link) }
        #expect(fm.fileExists(atPath: song.path))
    }

    @Test func aMissingFolderIsNotAnError() throws {
        try SongFiles.clearUITestFolder(root.appendingPathComponent(SongFiles.uiTestFolderName))
    }

    @Test func theSeededRecordingIsListedAsNotInTheLibrary() throws {
        let files = SongFiles(folder: root.appendingPathComponent(SongFiles.uiTestFolderName))
        try SongFiles.writeUnlistedRecording(in: files)
        let found = UnlistedRecordings.find(files: files, listed: [])
        #expect(found.map(\.name) == [SongFiles.uiTestUnlistedName])
        #expect(abs((found.first?.duration ?? 0) - 12) < 0.2, "12 s, long enough to analyse")
    }
}
