import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData

/// Cutting a saved song down to the part the dancer wants (DG-50). The trimmed audio is written to a
/// temporary file and analysed there first; only a result that works replaces the recording, so a
/// failed trim never damages the original.
enum SongTrim {
    /// Shorter than this cannot be analysed. The same floor as a recording (SongRecordingModel.minimumSeconds).
    static let minimumSeconds = 10.0

    struct Range: Equatable, Sendable {
        var start: Double
        var end: Double
        var length: Double { end - start }
    }

    enum Problem: Error, Equatable, LocalizedError {
        case endBeforeStart
        case outsideSong
        case tooShort(minimum: Double)
        case noBeatLeft

        var errorDescription: String? {
            switch self {
            case .endBeforeStart: "The end must come after the start."
            case .outsideSong: "The start is past the end of the song."
            case .tooShort(let m): "Keep at least \(Int(m)) seconds, or there is too little to find the beat."
            case .noBeatLeft: "No beat can be found in that part, so the song was left as it was."
            }
        }
    }

    /// The part to keep, clamped to the song. Throws when the end is not after the start, the start is
    /// past the song, or fewer than `minimumSeconds` remain.
    static func validate(start: Double, end: Double, duration: Double) throws -> Range {
        guard start < duration else { throw Problem.outsideSong }
        let s = max(0, start)
        let e = min(duration, end)
        guard e > s else { throw Problem.endBeforeStart }
        guard e - s >= minimumSeconds else { throw Problem.tooShort(minimum: minimumSeconds) }
        return Range(start: s, end: e)
    }

    /// A trimmed song waiting to replace the recording.
    struct Prepared: Sendable {
        let file: URL
        let grid: BeatGrid
        let seconds: Double
        /// The grid is the dancer's tapped one, moved to the new start, not a fresh analysis.
        let keptTappedBeat: Bool
    }

    /// What became of the beat.
    enum BeatOutcome: Equatable, Sendable {
        case foundAgain
        case tappedBeatKept
    }

    /// The dancer's corrected grid for the part from `range.start`: beats and bar lines inside the part,
    /// moved back by the start. Nil when too few beats remain to dance to (the part is analysed again).
    static func shifted(_ grid: BeatGrid, by range: Range) -> BeatGrid? {
        let inside: (Double) -> Bool = { $0 >= range.start && $0 <= range.end }
        let moved = BeatGrid(bpm: grid.bpm,
                             beatTimes: grid.beatTimes.filter(inside).map { $0 - range.start },
                             downbeatTimes: grid.downbeatTimes.filter(inside).map { $0 - range.start },
                             confidence: grid.confidence, durationSeconds: range.length)
        return moved.isUsable ? moved : nil
    }

    /// Writes the kept part to a new file of the same format as the original and finds its beats.
    /// Runs off the main actor: reading, encoding and analysing a long song take a while.
    @concurrent
    static func prepare(_ source: URL, range: Range, style: Style, originalHadBeat: Bool,
                        tappedGrid: BeatGrid? = nil,
                        workFolder: URL = FileManager.default.temporaryDirectory) async throws -> Prepared {
        let audio = try AudioFileReader.read(source, start: range.start, duration: range.length)
        guard !audio.samples.isEmpty else { throw AudioFileError.noAudio }
        let temp = workFolder
            .appendingPathComponent("trim-\(UUID().uuidString).\(source.pathExtension.isEmpty ? "m4a" : source.pathExtension)")
        do {
            try AudioFileWriter.write(audio.samples, sampleRate: audio.sampleRate, to: temp)
            let seconds = AudioFileReader.duration(of: temp)
            if let tapped = tappedGrid, var kept = shifted(tapped, by: range) {
                if seconds > 0 { kept.durationSeconds = seconds }
                return Prepared(file: temp, grid: kept, seconds: seconds, keptTappedBeat: true)
            }
            let grid = try await MusicLibrary.analyse(temp, style: style)
            if originalHadBeat && !grid.isUsable { throw Problem.noBeatLeft }
            return Prepared(file: temp, grid: grid, seconds: seconds, keptTappedBeat: false)
        } catch {
            try? FileManager.default.removeItem(at: temp)
            throw error
        }
    }

    /// Swaps the trimmed file in for the recording and keeps its grid. The old grid goes first so a
    /// failure half way leaves a missing grid (analysed again on demand), never a grid for other audio.
    @MainActor
    static func commit(_ p: Prepared, to song: SavedSong, files: SongFiles, context: ModelContext) throws {
        let target = files.url(for: song.audioFileName)
        try? FileManager.default.removeItem(at: files.gridURL(for: song.audioFileName))
        _ = try FileManager.default.replaceItemAt(target, withItemAt: p.file)
        try MusicLibrary.apply(p.grid, to: song, files: files, context: context, corrected: p.keptTappedBeat)
        if p.seconds > 0 { song.durationSeconds = p.seconds }
        try context.save()
    }

    /// The dancer's tapped grid for the song, or nil when it has no tap marker or the grid does not read back.
    @MainActor
    static func tappedGrid(for song: SavedSong, files: SongFiles) -> BeatGrid? {
        files.isCorrected(song.audioFileName) ? files.readGrid(for: song.audioFileName) : nil
    }

    /// What a trim of `range` will do to the beat. The one decision the trim itself acts on and the copy
    /// shown before it: a tapped grid is kept only when enough of it falls inside the range (`shifted`,
    /// 8 or more beats); otherwise, and for any grid not tapped, the beat is found again.
    static func beatOutcome(tapped: BeatGrid?, range: Range) -> BeatOutcome {
        guard let tapped, shifted(tapped, by: range) != nil else { return .foundAgain }
        return .tappedBeatKept
    }

    @MainActor
    static func beatOutcome(for song: SavedSong, files: SongFiles, range: Range) -> BeatOutcome {
        beatOutcome(tapped: tappedGrid(for: song, files: files), range: range)
    }

    /// Validates, prepares and commits in one go.
    @MainActor
    @discardableResult
    static func trim(_ song: SavedSong, start: Double, end: Double, files: SongFiles,
                     context: ModelContext) async throws -> BeatOutcome {
        let range = try validate(start: start, end: end, duration: song.durationSeconds)
        let grid = tappedGrid(for: song, files: files)
        let tapped = beatOutcome(tapped: grid, range: range) == .tappedBeatKept ? grid : nil
        let p = try await prepare(files.url(for: song.audioFileName), range: range, style: song.style,
                                  originalHadBeat: song.bpm > 0, tappedGrid: tapped)
        do {
            try commit(p, to: song, files: files, context: context)
        } catch {
            try? FileManager.default.removeItem(at: p.file)
            throw error
        }
        return p.keptTappedBeat ? .tappedBeatKept : .foundAgain
    }
}
