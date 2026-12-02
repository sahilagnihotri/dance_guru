import DanceGuruStore
import Foundation
import ShazamKit

/// What is sent to the dancer's own Shazam library: only the song Shazam named, never the recording.
struct ShazamEntry: Equatable, Sendable {
    var shazamID: String
    var title: String
    var artist: String
    var appleMusicURL: URL?
    var artworkURL: URL?

    /// Nil for a song Shazam did not name: there is nothing Shazam would know it by.
    @MainActor
    init?(_ song: SavedSong) {
        guard !song.shazamID.isEmpty else { return nil }
        shazamID = song.shazamID
        title = song.title
        artist = song.artist
        appleMusicURL = song.appleMusicURL
        artworkURL = song.artworkURL
    }

    init(shazamID: String, title: String, artist: String, appleMusicURL: URL? = nil, artworkURL: URL? = nil) {
        self.shazamID = shazamID
        self.title = title
        self.artist = artist
        self.appleMusicURL = appleMusicURL
        self.artworkURL = artworkURL
    }

    /// The ShazamKit item for the entry. Empty fields are left out rather than sent blank.
    var mediaItem: SHMediaItem {
        var p: [SHMediaItemProperty: Any] = [.shazamID: shazamID, .title: title]
        if !artist.isEmpty { p[.artist] = artist }
        if let appleMusicURL { p[.appleMusicURL] = appleMusicURL }
        if let artworkURL { p[.artworkURL] = artworkURL }
        return SHMediaItem(properties: p)
    }
}

/// Adds a named song to the dancer's Shazam library, behind a protocol so tests and UI tests never
/// touch the real one.
protocol ShazamLibraryAdder: Sendable {
    func add(_ entry: ShazamEntry) async throws
}

struct SystemShazamLibrary: ShazamLibraryAdder {
    func add(_ entry: ShazamEntry) async throws {
        try await SHLibrary.default.addItems([entry.mediaItem])
    }
}

/// Records what would have been added. Used by UI tests and unit tests.
final class FakeShazamLibrary: ShazamLibraryAdder, @unchecked Sendable {
    enum FakeError: LocalizedError {
        case refused
        var errorDescription: String? { "Shazam refused the song." }
    }

    private let lock = NSLock()
    private var _added: [ShazamEntry] = []
    private var _fails: Bool

    init(fails: Bool = false) { _fails = fails }

    var added: [ShazamEntry] { lock.withLock { _added } }
    var fails: Bool {
        get { lock.withLock { _fails } }
        set { lock.withLock { _fails = newValue } }
    }

    func add(_ entry: ShazamEntry) async throws {
        try lock.withLock {
            if _fails { throw FakeError.refused }
            _added.append(entry)
        }
    }
}
