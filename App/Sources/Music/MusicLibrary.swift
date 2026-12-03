import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData

/// Saving, analysing, naming and deleting songs together with their files.
enum MusicLibrary {
    /// The title a song carries until Shazam or the dancer names it, such as "Song, 2 Dec 18:40".
    static func placeholderTitle(at date: Date, timeZone: TimeZone = .current) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.timeZone = timeZone
        f.dateFormat = "d MMM HH:mm"
        return "Song, \(f.string(from: date))"
    }

    /// Moves the audio into the library and records it. Called first, before any analysis or naming,
    /// so nothing that fails later can lose the recording.
    @MainActor
    @discardableResult
    static func save(_ temp: URL, origin: SongOrigin, style: Style, duration: Double, at date: Date = .now,
                     files: SongFiles, context: ModelContext) throws -> SavedSong {
        let name = try files.adopt(temp, at: date)
        let song = SavedSong(createdAt: date)
        song.audioFileName = name
        song.origin = origin
        song.style = style
        song.durationSeconds = duration
        song.title = placeholderTitle(at: date)
        context.insert(song)
        try context.save()
        return song
    }

    /// Finds the beats of a whole song file. Runs off the main actor: a long song takes a moment to read.
    @concurrent
    static func analyse(_ audio: URL, style: Style) async throws -> BeatGrid {
        let a = try AudioFileReader.read(audio)
        guard !a.samples.isEmpty else { throw AudioFileError.noAudio }
        return SongAnalysis.beatGrid(samples: a.samples, sampleRate: a.sampleRate, pattern: PracticeTimeline.pattern(for: style))
    }

    /// Keeps the grid beside the audio and copies its tempo into the record. `corrected` says the dancer's
    /// taps made this grid; any other grid (an analysis) clears that mark.
    @MainActor
    static func apply(_ grid: BeatGrid, to song: SavedSong, files: SongFiles, context: ModelContext,
                      corrected: Bool = false) throws {
        try files.writeGrid(grid, for: song.audioFileName)
        try files.setCorrected(corrected, for: song.audioFileName)
        song.bpm = grid.isUsable ? grid.bpm : 0
        if grid.durationSeconds > 0 { song.durationSeconds = grid.durationSeconds }
        try context.save()
    }

    /// The song's saved grid, analysing the audio again when the grid is missing or from a newer app.
    /// Nil when the audio is not on this device.
    @MainActor
    static func grid(for song: SavedSong, files: SongFiles, context: ModelContext) async throws -> BeatGrid? {
        if let g = files.readGrid(for: song.audioFileName) { return g }
        guard files.exists(song.audioFileName) else { return nil }
        let g = try await analyse(files.url(for: song.audioFileName), style: song.style)
        try apply(g, to: song, files: files, context: context)
        return g
    }

    /// Shazam's name for the song. A title the dancer typed is kept; the Shazam id, artwork and link
    /// are stored either way.
    @MainActor
    static func apply(_ match: SongMatch, to song: SavedSong, context: ModelContext) throws {
        if !song.titleTypedByUser {
            if !match.title.isEmpty { song.title = match.title }
            song.artist = match.artist
        }
        song.shazamID = match.shazamID ?? ""
        song.artworkURLString = match.artworkURL?.absoluteString ?? ""
        song.appleMusicURLString = match.appleMusicURL?.absoluteString ?? ""
        try context.save()
    }

    /// The dancer's own title and artist. A later Shazam match keeps them.
    @MainActor
    static func rename(_ song: SavedSong, title: String, artist: String, context: ModelContext) throws {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        song.title = t
        song.artist = artist.trimmingCharacters(in: .whitespacesAndNewlines)
        song.titleTypedByUser = true
        try context.save()
    }

    /// A new style changes the tempo prior and the bar, so the beats are found again.
    @MainActor
    static func setStyle(_ style: Style, of song: SavedSong, files: SongFiles, context: ModelContext) async throws {
        song.style = style
        try context.save()
        guard files.exists(song.audioFileName) else { return }
        let g = try await analyse(files.url(for: song.audioFileName), style: style)
        try apply(g, to: song, files: files, context: context)
    }

    enum DeleteError: Error, Equatable, LocalizedError {
        case onAnotherDevice
        var errorDescription: String? { "Delete this song on the device that recorded it." }
    }

    /// The style a new recording or import is saved under: the one chosen on Learn and Practice, so a
    /// ballroom dancer's songs are not tagged tango (DG-91). Tango before the settings exist. Main actor
    /// because it reads a SwiftData model the views fetched on the main context.
    @MainActor
    static func newSongStyle(_ settings: [UserSettings]) -> Style { settings.first?.style ?? .tango }

    /// Only the device that holds the audio deletes a song. The record syncs and the audio does not,
    /// so deleting the record anywhere else would remove the song from that device too and leave its
    /// only copy of the recording behind, unseen.
    @MainActor
    static func canDelete(_ song: SavedSong, files: SongFiles) -> Bool { files.exists(song.audioFileName) }

    enum RemoveError: Error, Equatable, LocalizedError {
        case audioIsHere
        var errorDescription: String? { "The recording is on this device. Delete the song instead." }
    }

    /// Takes a song whose recording is not on this device out of the library, for a recording lost
    /// with a device that is gone for good (DG-48). Only the record is removed. It syncs, so the song
    /// leaves the other devices' lists too, and a device still holding the audio keeps an unlisted file.
    /// It refuses when the audio is here: that song is deleted with `delete`, which removes the audio.
    @MainActor
    static func removeFromLibrary(_ song: SavedSong, files: SongFiles, context: ModelContext) throws {
        guard !files.exists(song.audioFileName) else { throw RemoveError.audioIsHere }
        context.delete(song)
        try context.save()
    }

    /// Deletes the audio, its grid and the record.
    @MainActor
    static func delete(_ song: SavedSong, files: SongFiles, context: ModelContext) throws {
        guard canDelete(song, files: files) else { throw DeleteError.onAnotherDevice }
        try files.remove(song.audioFileName)
        context.delete(song)
        try context.save()
    }
}
