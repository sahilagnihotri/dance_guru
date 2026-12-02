import DanceGuruAudio
import Foundation

/// The folder of songs, Documents/Music. Songs stay on this device: nothing here is uploaded, shared or
/// synced, and only the small `SavedSong` record syncs. Each song may have a sidecar
/// `<audio file>.beats.json` holding its `BeatGrid`, which is derived data.
struct SongFiles: Sendable {
    let folder: URL

    static var standard: SongFiles {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return SongFiles(folder: docs.appendingPathComponent("Music", isDirectory: true))
    }

    /// UI tests keep their songs in a temporary folder, away from real ones. The folder is emptied once
    /// per launch, so every UI test starts with no song files, as it starts with an empty in-memory store.
    static func forLaunch(uiTesting: Bool) -> SongFiles {
        guard uiTesting else { return .standard }
        _ = uiTestFolderPrepared
        return uiTestFiles
    }

    /// The only folder name `clearUITestFolder` will empty.
    static let uiTestFolderName = "UITestMusic"
    /// Launch argument for UI tests: after the clear, put one recording with no record in the folder, so
    /// the "Recordings not in the library" screen has something to add back or delete.
    static let uiTestUnlistedFlag = "-ui-unlisted-recording"
    static let uiTestUnlistedName = "unlisted-ui-test.m4a"

    private static var uiTestFiles: SongFiles {
        SongFiles(folder: FileManager.default.temporaryDirectory.appendingPathComponent(uiTestFolderName, isDirectory: true))
    }

    /// Runs once per process, on the first UI test use of the folder.
    private static let uiTestFolderPrepared: Void = {
        let files = uiTestFiles
        try? clearUITestFolder(files.folder)
        if ProcessInfo.processInfo.arguments.contains(uiTestUnlistedFlag) {
            try? writeUnlistedRecording(in: files)
        }
    }()

    enum ClearRefused: Error, Equatable {
        case notTheUITestFolder
        case symbolicLink
    }

    /// Deletes what is inside `folder`, never the folder itself and never anything outside it. Refuses a
    /// folder not named `UITestMusic`, and one that is a symbolic link (it could point at real songs).
    /// A link inside is removed as a link; what it points to is left alone. A missing folder is not an error.
    static func clearUITestFolder(_ folder: URL) throws {
        guard folder.lastPathComponent == uiTestFolderName else { throw ClearRefused.notTheUITestFolder }
        let fm = FileManager.default
        if let kind = try? fm.attributesOfItem(atPath: folder.path)[.type] as? FileAttributeType, kind == .typeSymbolicLink {
            throw ClearRefused.symbolicLink
        }
        guard let items = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: []) else { return }
        for item in items { try fm.removeItem(at: item) }
    }

    /// 12 seconds of the synth tango, written straight into the folder with no record.
    static func writeUnlistedRecording(in files: SongFiles) throws {
        try FileManager.default.createDirectory(at: files.folder, withIntermediateDirectories: true)
        let sampleRate = 44_100.0
        let r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 6, sampleRate: sampleRate)
        let n = Int(12 * sampleRate)
        let samples = Array(r.samples.prefix(n)) + [Float](repeating: 0, count: max(0, n - r.samples.count))
        try AudioFileWriter.write(samples, sampleRate: sampleRate, to: files.url(for: uiTestUnlistedName))
    }

    func url(for name: String) -> URL { folder.appendingPathComponent(name) }

    func gridURL(for name: String) -> URL { folder.appendingPathComponent(name + ".beats.json") }

    /// Marker beside a song whose grid the dancer corrected by tapping (DG-50). The grid is derived data and
    /// an analysis writes it again, so this says it is not the tracker's own: a trim keeps it.
    func tappedURL(for name: String) -> URL { folder.appendingPathComponent(name + ".tapped") }

    func isCorrected(_ name: String) -> Bool {
        !name.isEmpty && FileManager.default.fileExists(atPath: tappedURL(for: name).path)
    }

    func setCorrected(_ corrected: Bool, for name: String) throws {
        let u = tappedURL(for: name)
        if corrected {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data().write(to: u, options: .atomic)
        } else if FileManager.default.fileExists(atPath: u.path) {
            try FileManager.default.removeItem(at: u)
        }
    }

    func exists(_ name: String) -> Bool {
        !name.isEmpty && FileManager.default.fileExists(atPath: url(for: name).path)
    }

    /// A file name from the date, with a number added if that name is taken.
    func newName(at date: Date, ext: String = "m4a") -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd-HHmmss"
        let base = "song-\(f.string(from: date))"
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
        let name = newName(at: date, ext: temp.pathExtension.isEmpty ? "m4a" : temp.pathExtension)
        try FileManager.default.moveItem(at: temp, to: url(for: name))
        return name
    }

    func writeGrid(_ grid: BeatGrid, for name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try grid.encoded().write(to: gridURL(for: name), options: .atomic)
    }

    /// The saved grid, or nil when it is missing, unreadable or from a newer app.
    func readGrid(for name: String) -> BeatGrid? {
        guard !name.isEmpty, let data = try? Data(contentsOf: gridURL(for: name)) else { return nil }
        return BeatGrid.decode(data)
    }

    /// Deletes a song's audio, its grid and tap marker; files that are already gone are not an error.
    func remove(_ name: String) throws {
        guard !name.isEmpty else { return }
        for u in [url(for: name), gridURL(for: name), tappedURL(for: name)] where FileManager.default.fileExists(atPath: u.path) {
            try FileManager.default.removeItem(at: u)
        }
    }
}
