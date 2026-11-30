import Foundation
import SwiftData
import Testing
import DanceGuruKit
import DanceGuruStore
@testable import DanceGuru

@MainActor
struct SessionLibraryTests {
    let root: URL
    let files: RecordingFiles
    let context: ModelContext

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("lib-\(UUID().uuidString)")
        files = RecordingFiles(folder: root.appendingPathComponent("Recordings"))
        context = ModelContext(try DanceGuruSchema.container(storage: .inMemory))
    }

    func tempVideo(_ bytes: String = "video") throws -> URL {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let u = root.appendingPathComponent("\(UUID().uuidString).mov")
        try Data(bytes.utf8).write(to: u)
        return u
    }

    static let date = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func savingMovesTheVideoInAndRecordsIt() throws {
        let temp = try tempVideo("abc")
        let s = try SessionLibrary.save(temp, duration: 12.5, style: .vals, level: .intermediate, at: Self.date,
                                        files: files, context: context)
        #expect(!FileManager.default.fileExists(atPath: temp.path), "moved, not copied")
        #expect(try Data(contentsOf: files.url(for: s.videoFileName)) == Data("abc".utf8))
        let all = try context.fetch(FetchDescriptor<SavedSession>())
        #expect(all.count == 1)
        #expect(all.first?.style == .vals && all.first?.level == .intermediate && all.first?.durationSeconds == 12.5)
    }

    @Test func twoVideosInTheSameSecondKeepSeparateFiles() throws {
        let a = try SessionLibrary.save(try tempVideo("a"), duration: 1, style: .tango, level: .beginner,
                                        at: Self.date, files: files, context: context)
        let b = try SessionLibrary.save(try tempVideo("b"), duration: 1, style: .tango, level: .beginner,
                                        at: Self.date, files: files, context: context)
        #expect(a.videoFileName != b.videoFileName)
        #expect(try Data(contentsOf: files.url(for: a.videoFileName)) == Data("a".utf8), "the first is not overwritten")
    }

    @Test func deletingRemovesTheVideoAndTheRecord() throws {
        let s = try SessionLibrary.save(try tempVideo(), duration: 1, style: .tango, level: .beginner,
                                        at: Self.date, files: files, context: context)
        let path = files.url(for: s.videoFileName).path
        try SessionLibrary.delete(s, files: files, context: context)
        #expect(!FileManager.default.fileExists(atPath: path))
        #expect(try context.fetch(FetchDescriptor<SavedSession>()).isEmpty)
    }

    @Test func aRecordWhoseVideoIsMissingCanStillBeDeleted() throws {
        // A record synced from another device has no video here.
        let s = SavedSession(createdAt: Self.date)
        s.videoFileName = "practice-from-ipad.mov"
        context.insert(s)
        try SessionLibrary.delete(s, files: files, context: context)
        #expect(try context.fetch(FetchDescriptor<SavedSession>()).isEmpty)
    }
}
