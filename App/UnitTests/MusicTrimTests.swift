import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

@MainActor
struct MusicTrimTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
    }

    /// A saved, analysed song of `seconds` of synth tango at `bpm`.
    func savedSong(seconds: Double = 30, bpm: Double = 120) async throws -> SavedSong {
        let temp = root.appendingPathComponent("\(UUID().uuidString).m4a")
        try MusicTestAudio.writeSynth(to: temp, bpm: bpm, seconds: seconds)
        let song = try MusicLibrary.save(temp, origin: .recorded, style: .tango, duration: seconds, files: files,
                                         context: context)
        let g = try await MusicLibrary.analyse(files.url(for: song.audioFileName), style: .tango)
        try MusicLibrary.apply(g, to: song, files: files, context: context)
        return song
    }

    @Test func validateClampsAndRefusesWhatCannotWork() throws {
        #expect(try SongTrim.validate(start: -3, end: 40, duration: 30) == SongTrim.Range(start: 0, end: 30))
        #expect(try SongTrim.validate(start: 5, end: 20, duration: 30).length == 15)
        #expect(throws: SongTrim.Problem.endBeforeStart) { try SongTrim.validate(start: 20, end: 12, duration: 30) }
        #expect(throws: SongTrim.Problem.endBeforeStart) { try SongTrim.validate(start: 10, end: 10, duration: 30) }
        #expect(throws: SongTrim.Problem.outsideSong) { try SongTrim.validate(start: 31, end: 40, duration: 30) }
        #expect(throws: SongTrim.Problem.tooShort(minimum: 10)) { try SongTrim.validate(start: 5, end: 14.5, duration: 30) }
        #expect(try SongTrim.validate(start: 5, end: 15, duration: 30).length == 10, "exactly the minimum is allowed")
    }

    @Test func trimmingKeepsThePartAndFindsItsBeatsAgain() async throws {
        let song = try await savedSong(seconds: 30, bpm: 120)
        let name = song.audioFileName
        try await SongTrim.trim(song, start: 8, end: 26, files: files, context: context)

        #expect(song.audioFileName == name, "one file, one format: the same m4a is rewritten")
        #expect(name.hasSuffix(".m4a"))
        let onDisk = AudioFileReader.duration(of: files.url(for: name))
        #expect(abs(onDisk - 18) < 0.1, "the file is now 18 s long, was \(onDisk)")
        #expect(abs(song.durationSeconds - onDisk) < 0.01)
        let grid = try #require(files.readGrid(for: name))
        #expect(abs(grid.durationSeconds - onDisk) < 0.1)
        #expect(abs(grid.bpm - 120) < 3, "tempo found again on the trimmed audio, \(grid.bpm)")
        #expect(abs(song.bpm - grid.bpm) < 0.001)
        #expect((grid.beatTimes.last ?? 99) <= onDisk + 0.1, "no beat beyond the new end")
        #expect(FileManager.default.fileExists(atPath: files.url(for: name).path))
    }

    @Test func aRefusedTrimLeavesTheRecordingAndGridAlone() async throws {
        let song = try await savedSong()
        let name = song.audioFileName
        let before = try Data(contentsOf: files.url(for: name))
        let gridBefore = try Data(contentsOf: files.gridURL(for: name))
        for (s, e) in [(20.0, 10.0), (5.0, 9.0)] {
            await #expect(throws: SongTrim.Problem.self) {
                try await SongTrim.trim(song, start: s, end: e, files: files, context: context)
            }
        }
        // Invariant: a trim that is refused before anything is written must change nothing on disk or in the record.
        #expect(try Data(contentsOf: files.url(for: name)) == before)
        #expect(try Data(contentsOf: files.gridURL(for: name)) == gridBefore)
        #expect(song.durationSeconds == 30)
    }

    @Test func aPartWithNoBeatIsRefusedAndTheSongKept() async throws {
        // 20 s of tango, then 20 s of silence.
        let temp = root.appendingPathComponent("\(UUID().uuidString).m4a")
        var r = RhythmSynth.render(pattern: .tango, bpm: 120, bars: 10, sampleRate: 44_100)
        r.samples = Array(r.samples.prefix(20 * 44_100)) + [Float](repeating: 0, count: 20 * 44_100)
        try AudioFileWriter.write(r.samples, sampleRate: 44_100, to: temp)
        let song = try MusicLibrary.save(temp, origin: .recorded, style: .tango, duration: 40, files: files, context: context)
        let g = try await MusicLibrary.analyse(files.url(for: song.audioFileName), style: .tango)
        try MusicLibrary.apply(g, to: song, files: files, context: context)
        #expect(song.bpm > 0, "the whole song had a beat")
        let before = try Data(contentsOf: files.url(for: song.audioFileName))

        let work = root.appendingPathComponent("work")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let range = try SongTrim.validate(start: 22, end: 38, duration: 40)
        await #expect(throws: SongTrim.Problem.noBeatLeft) {
            _ = try await SongTrim.prepare(files.url(for: song.audioFileName), range: range, style: .tango,
                                           originalHadBeat: true, workFolder: work)
        }
        #expect(try Data(contentsOf: files.url(for: song.audioFileName)) == before)
        #expect(song.bpm > 0)
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path).isEmpty,
                "the temporary trimmed file is removed")
        // And through the whole call the song is left as it was.
        await #expect(throws: SongTrim.Problem.noBeatLeft) {
            try await SongTrim.trim(song, start: 22, end: 38, files: files, context: context)
        }
        #expect(try Data(contentsOf: files.url(for: song.audioFileName)) == before)
    }

    /// A grid the dancer tapped is not the tracker's: the trim keeps it, moved back by the trim start.
    @Test func aTappedBeatSurvivesATrimMovedByTheStart() async throws {
        let song = try await savedSong(seconds: 30, bpm: 120)
        var tapped = try #require(files.readGrid(for: song.audioFileName))
        // A deliberate 0.2 s offset no re-analysis would reproduce.
        tapped.beatTimes = tapped.beatTimes.map { $0 + 0.2 }
        tapped.downbeatTimes = tapped.downbeatTimes.map { $0 + 0.2 }
        try MusicLibrary.apply(tapped, to: song, files: files, context: context, corrected: true)
        #expect(files.isCorrected(song.audioFileName))
        #expect(SongTrim.beatOutcome(for: song, files: files, range: SongTrim.Range(start: 8, end: 26)) == .tappedBeatKept)

        let outcome = try await SongTrim.trim(song, start: 8, end: 26, files: files, context: context)
        #expect(outcome == .tappedBeatKept)
        let after = try #require(files.readGrid(for: song.audioFileName))
        let expected = tapped.beatTimes.filter { $0 >= 8 && $0 <= 26 }.map { $0 - 8 }
        #expect(after.beatTimes.count == expected.count && !expected.isEmpty)
        for (a, e) in zip(after.beatTimes, expected) { #expect(abs(a - e) < 1e-9, "beat \(a) vs \(e)") }
        #expect(files.isCorrected(song.audioFileName), "still the dancer's grid, so a second trim keeps it too")
        #expect(abs(after.durationSeconds - song.durationSeconds) < 1e-9)
        #expect(abs(song.durationSeconds - 18) < 0.1)
    }

    @Test func aTrimOfAnAnalysedGridFindsTheBeatAgainAndTheMarkStaysOff() async throws {
        let song = try await savedSong(seconds: 30, bpm: 120)
        #expect(!files.isCorrected(song.audioFileName))
        let outcome = try await SongTrim.trim(song, start: 8, end: 26, files: files, context: context)
        #expect(outcome == .foundAgain)
        #expect(!files.isCorrected(song.audioFileName))
    }

    @Test func aNewAnalysisClearsTheTapMarkAndDeletingTheSongRemovesIt() async throws {
        let song = try await savedSong()
        let g = try #require(files.readGrid(for: song.audioFileName))
        try MusicLibrary.apply(g, to: song, files: files, context: context, corrected: true)
        #expect(files.isCorrected(song.audioFileName))
        try await MusicLibrary.setStyle(.milonga, of: song, files: files, context: context)
        #expect(!files.isCorrected(song.audioFileName), "the style change analysed again, so the taps no longer stand")
        try MusicLibrary.apply(g, to: song, files: files, context: context, corrected: true)
        try MusicLibrary.delete(song, files: files, context: context)
        #expect(!FileManager.default.fileExists(atPath: files.tappedURL(for: song.audioFileName).path))
    }
    /// The copy before a trim and the trim itself use one decision for the chosen range: a tapped grid is
    /// kept only when 8 or more of its beats fall inside, and an unreadable grid is never "kept".
    @Test func theBeatDecisionFollowsTheChosenRange() throws {
        let grid = BeatGrid(bpm: 120, beatTimes: stride(from: 0.0, to: 30, by: 0.5).map { $0 },
                            downbeatTimes: stride(from: 0.0, to: 30, by: 2).map { $0 }, confidence: 1, durationSeconds: 30)
        #expect(SongTrim.beatOutcome(tapped: grid, range: .init(start: 0, end: 30)) == .tappedBeatKept)
        // 10.0 to 13.0 holds 7 beats: too few, so the beat is found again.
        #expect(SongTrim.beatOutcome(tapped: grid, range: .init(start: 10, end: 13)) == .foundAgain)
        // 10.0 to 13.5 holds 8: the floor itself is kept.
        #expect(SongTrim.beatOutcome(tapped: grid, range: .init(start: 10, end: 13.5)) == .tappedBeatKept)
        #expect(SongTrim.beatOutcome(tapped: nil, range: .init(start: 0, end: 30)) == .foundAgain)
    }

    @Test func aTapMarkerWithAnUnreadableGridIsNotSaidToBeKept() async throws {
        let song = try await savedSong()
        try files.setCorrected(true, for: song.audioFileName)
        try Data("not a grid".utf8).write(to: files.gridURL(for: song.audioFileName))
        #expect(SongTrim.tappedGrid(for: song, files: files) == nil)
        #expect(SongTrim.beatOutcome(for: song, files: files, range: .init(start: 0, end: 30)) == .foundAgain)
    }

    /// A tapped grid with only a few beats in the chosen part: the copy says found again, and so does the trim.
    @Test func aTappedGridWithTooFewBeatsInTheRangeIsFoundAgainAsTheCopySaid() async throws {
        let song = try await savedSong(seconds: 30, bpm: 120)
        var tapped = try #require(files.readGrid(for: song.audioFileName))
        tapped.beatTimes = tapped.beatTimes.filter { $0 < 12 }
        tapped.downbeatTimes = tapped.downbeatTimes.filter { $0 < 12 }
        try MusicLibrary.apply(tapped, to: song, files: files, context: context, corrected: true)
        let range = SongTrim.Range(start: 10, end: 26)
        #expect(SongTrim.beatOutcome(for: song, files: files, range: range) == .foundAgain)
        let outcome = try await SongTrim.trim(song, start: range.start, end: range.end, files: files, context: context)
        #expect(outcome == .foundAgain)
        #expect(!files.isCorrected(song.audioFileName))
    }
}
