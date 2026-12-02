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

    /// UI tests keep their songs in a temporary folder, away from real ones.
    static func forLaunch(uiTesting: Bool) -> SongFiles {
        uiTesting
            ? SongFiles(folder: FileManager.default.temporaryDirectory.appendingPathComponent("UITestMusic"))
            : .standard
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
