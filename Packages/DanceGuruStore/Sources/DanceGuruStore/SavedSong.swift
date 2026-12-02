import Foundation
import SwiftData
import DanceGuruKit

/// How a song reached the music library.
public enum SongOrigin: String, Codable, Sendable, CaseIterable {
    /// Recorded through the microphone from music playing in the room.
    case recorded
    /// Imported from an audio file in Files.
    case imported
}

/// A song in the music library. The audio stays on this device; only this record syncs.
/// CloudKit rules as for every model here: defaults on every attribute, nothing unique, enums as raw strings.
@Model
public final class SavedSong {
    public var id: UUID = UUID()
    public var createdAt: Date = Date.distantPast
    /// Shazam's title, the dancer's own, or a dated placeholder such as "Song, 2 Dec 18:40".
    public var title: String = ""
    public var artist: String = ""
    /// True once the dancer typed the title, so a later Shazam match does not overwrite it.
    public var titleTypedByUser: Bool = false
    public var artworkURLString: String = ""
    public var appleMusicURLString: String = ""
    /// Shazam's catalog id, empty when Shazam has not named the song.
    public var shazamID: String = ""
    var styleRaw: String = Style.tango.rawValue
    var originRaw: String = SongOrigin.recorded.rawValue
    /// File name inside the app's Documents/Music folder.
    public var audioFileName: String = ""
    public var durationSeconds: Double = 0
    /// Copied from the beat grid for the list row; 0 when no beat was found.
    public var bpm: Double = 0

    public init(createdAt: Date = .now) {
        self.createdAt = createdAt
    }

    public var style: Style {
        get { Style(rawValue: styleRaw) ?? .tango }
        set { styleRaw = newValue.rawValue }
    }

    public var origin: SongOrigin {
        get { SongOrigin(rawValue: originRaw) ?? .recorded }
        set { originRaw = newValue.rawValue }
    }

    /// Named by Shazam or by the dancer, rather than carrying its dated placeholder.
    public var isNamed: Bool { !shazamID.isEmpty || titleTypedByUser }

    public var artworkURL: URL? { artworkURLString.isEmpty ? nil : URL(string: artworkURLString) }
    public var appleMusicURL: URL? { appleMusicURLString.isEmpty ? nil : URL(string: appleMusicURLString) }
}
