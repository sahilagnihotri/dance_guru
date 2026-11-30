import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData

/// The folder of practice videos. Videos stay on this device; only the `SavedSession` record syncs.
struct RecordingFiles {
    let folder: URL

    static var standard: RecordingFiles {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return RecordingFiles(folder: docs.appendingPathComponent("Recordings", isDirectory: true))
    }

    /// UI tests keep their videos in a temporary folder, away from real recordings.
    static func forLaunch(uiTesting: Bool) -> RecordingFiles {
        uiTesting
            ? RecordingFiles(folder: FileManager.default.temporaryDirectory.appendingPathComponent("UITestRecordings"))
            : .standard
    }

    func url(for name: String) -> URL { folder.appendingPathComponent(name) }

    func exists(_ name: String) -> Bool {
        !name.isEmpty && FileManager.default.fileExists(atPath: url(for: name).path)
    }

    /// A file name from the date, with a number added if that name is taken.
    func newName(at date: Date, ext: String = "mov") -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd-HHmmss"
        let base = "practice-\(f.string(from: date))"
        var name = "\(base).\(ext)"
        var n = 2
        while FileManager.default.fileExists(atPath: url(for: name).path) {
            name = "\(base)-\(n).\(ext)"
            n += 1
        }
        return name
    }

    /// Moves a finished recording into the folder and returns its name there.
    func adopt(_ temp: URL, at date: Date) throws -> String {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = newName(at: date, ext: temp.pathExtension.isEmpty ? "mov" : temp.pathExtension)
        try FileManager.default.moveItem(at: temp, to: url(for: name))
        return name
    }

    /// Deletes a video; a file that is already gone is not an error.
    func remove(_ name: String) throws {
        let u = url(for: name)
        guard !name.isEmpty, FileManager.default.fileExists(atPath: u.path) else { return }
        try FileManager.default.removeItem(at: u)
    }
}

/// Saving and deleting practice videos together with their records.
enum SessionLibrary {
    @MainActor
    @discardableResult
    static func save(_ temp: URL, duration: Double, style: Style, level: Level, at date: Date = .now,
                     files: RecordingFiles = .standard, context: ModelContext) throws -> SavedSession {
        let name = try files.adopt(temp, at: date)
        let session = SavedSession(createdAt: date)
        session.videoFileName = name
        session.durationSeconds = duration
        session.style = style
        session.level = level
        context.insert(session)
        try context.save()
        return session
    }

    @MainActor
    static func delete(_ session: SavedSession, files: RecordingFiles = .standard, context: ModelContext) throws {
        try files.remove(session.videoFileName)
        context.delete(session)
        try context.save()
    }
}
