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

public enum SongStore {
    /// Folds records that point to the same audio file into one (DG-54). It happens when a recording is
    /// added back from Settings > Recordings not in the library and CloudKit later delivers the old record
    /// for that file: the library would list the song twice.
    ///
    /// The record kept is the oldest by `createdAt`, then the lowest `id`. Both are set once at creation and
    /// sync unchanged, so every device keeps the same record and deletes the same others; a choice from
    /// anything a device can still change would let two devices each delete the record the other kept.
    /// What only a removed record knows is copied onto the kept one first: a name (typed beats Shazam beats
    /// placeholder) with its artist, artwork and links, a tempo, a duration.
    ///
    /// Records with no file name are left alone. Saves when it removed anything. Returns how many it removed.
    @discardableResult
    public static func mergeDuplicates(in context: ModelContext) throws -> Int {
        let all = try context.fetch(FetchDescriptor<SavedSong>())
        let groups = Dictionary(grouping: all.filter { !$0.audioFileName.isEmpty }, by: \.audioFileName)
        var removed = 0
        for (_, songs) in groups where songs.count > 1 {
            let ordered = songs.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            let kept = ordered[0]
            for other in ordered.dropFirst() {
                adopt(other, into: kept)
                context.delete(other)
                removed += 1
            }
        }
        if removed > 0 { try context.save() }
        return removed
    }

    /// How firmly a record is named: typed by the dancer, matched by Shazam, or a placeholder.
    static func nameRank(_ song: SavedSong) -> Int {
        song.titleTypedByUser ? 2 : (song.shazamID.isEmpty ? 0 : 1)
    }

    static func adopt(_ other: SavedSong, into kept: SavedSong) {
        if nameRank(other) > nameRank(kept) {
            kept.title = other.title
            kept.titleTypedByUser = other.titleTypedByUser
            kept.shazamID = other.shazamID
            kept.artist = other.artist
            kept.artworkURLString = other.artworkURLString
            kept.appleMusicURLString = other.appleMusicURLString
        }
        if kept.artist.isEmpty { kept.artist = other.artist }
        if kept.artworkURLString.isEmpty { kept.artworkURLString = other.artworkURLString }
        if kept.appleMusicURLString.isEmpty { kept.appleMusicURLString = other.appleMusicURLString }
        if kept.bpm == 0 { kept.bpm = other.bpm }
        if kept.durationSeconds == 0 { kept.durationSeconds = other.durationSeconds }
    }
}
