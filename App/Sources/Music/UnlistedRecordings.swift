import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData

/// A recording in Documents/Music that no library record points to.
struct UnlistedRecording: Identifiable, Equatable, Sendable {
    /// The file name, which is also its identity.
    let name: String
    let bytes: Int64
    let created: Date
    let duration: Double
    var id: String { name }
}

/// Recordings that sit on this device with no record (DG-48 follow up). It happens when the song was
/// removed from the library on another device: the record syncs and the audio does not, so the file stays
/// here unseen.
///
/// Nothing here ever deletes a file by itself. A restored phone gets its files back before CloudKit has
/// delivered the records, so for a while every real song looks unlisted, and a sweep would destroy them.
/// The dancer decides, one file at a time, in Settings.
enum UnlistedRecordings {
    /// Audio extensions the library writes (m4a) or an import may have kept.
    static let audioExtensions: Set<String> = ["m4a", "mp3", "wav", "aac", "caf", "aif", "aiff", "mp4"]

    enum Problem: Error, Equatable, LocalizedError {
        case gone
        case alreadyListed
        var errorDescription: String? {
            switch self {
            case .gone: "That recording is no longer on this device."
            case .alreadyListed: "That recording is already in the library."
            }
        }
    }

    /// Audio files in the music folder whose name no record carries, oldest first. Grid and tap marker
    /// files beside a song are not recordings and never listed.
    static func find(files: SongFiles, listed names: Set<String>) -> [UnlistedRecording] {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(at: files.folder,
                                                     includingPropertiesForKeys: [.fileSizeKey, .creationDateKey, .isDirectoryKey],
                                                     options: [.skipsHiddenFiles]) else { return [] }
        var out: [UnlistedRecording] = []
        for url in urls where audioExtensions.contains(url.pathExtension.lowercased()) && !names.contains(url.lastPathComponent) {
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey, .isDirectoryKey])
            if values?.isDirectory == true { continue }
            out.append(UnlistedRecording(name: url.lastPathComponent, bytes: Int64(values?.fileSize ?? 0),
                                         created: values?.creationDate ?? .distantPast,
                                         duration: AudioFileReader.duration(of: url)))
        }
        return out.sorted { ($0.created, $0.name) < ($1.created, $1.name) }
    }

    @MainActor
    static func find(files: SongFiles, songs: [SavedSong]) -> [UnlistedRecording] {
        find(files: files, listed: Set(songs.map(\.audioFileName)))
    }

    /// Makes a record for the file, in place: the audio is not moved or copied. The caller then analyses
    /// and names it (`SongRecordingModel.analyseAndName`), as for a new recording.
    @MainActor
    @discardableResult
    static func addBack(_ item: UnlistedRecording, style: Style, files: SongFiles, context: ModelContext) throws -> SavedSong {
        guard files.exists(item.name) else { throw Problem.gone }
        let existing = try context.fetch(FetchDescriptor<SavedSong>())
        guard !existing.contains(where: { $0.audioFileName == item.name }) else { throw Problem.alreadyListed }
        let date = item.created == .distantPast ? Date.now : item.created
        let song = SavedSong(createdAt: date)
        song.audioFileName = item.name
        song.origin = .recorded
        song.style = style
        song.durationSeconds = item.duration
        song.title = MusicLibrary.placeholderTitle(at: date)
        context.insert(song)
        try context.save()
        return song
    }

    /// Deletes the recording and the grid and tap marker beside it. Refuses a file a record now points
    /// to (a record may have arrived since the list was made), and one that is gone.
    @MainActor
    static func delete(_ item: UnlistedRecording, files: SongFiles, context: ModelContext) throws {
        guard files.exists(item.name) else { throw Problem.gone }
        let existing = try context.fetch(FetchDescriptor<SavedSong>())
        guard !existing.contains(where: { $0.audioFileName == item.name }) else { throw Problem.alreadyListed }
        try files.remove(item.name)
    }
}
