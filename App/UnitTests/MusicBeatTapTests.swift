import AVFoundation
import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

@MainActor
final class FakeSongClock: SongClock {
    var seconds: Double?
    var started: URL?
    var failToStart = false
    var onFinish: (() -> Void)?
    func begin(_ file: URL) async throws {
        if failToStart { throw AudioFileError.unreadable }
        started = file
    }
    func halt() { started = nil }
}

@MainActor
struct MusicBeatTapTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
    }

    func savedSong() async throws -> SavedSong {
        let temp = root.appendingPathComponent("\(UUID().uuidString).m4a")
        try MusicTestAudio.writeSynth(to: temp, bpm: 120, seconds: 40)
        let song = try MusicLibrary.save(temp, origin: .recorded, style: .tango, duration: 40, files: files, context: context)
        let g = try await MusicLibrary.analyse(files.url(for: song.audioFileName), style: .tango)
        try MusicLibrary.apply(g, to: song, files: files, context: context)
        return song
    }

    /// Taps `offset` seconds after eight of the grid's own beats, from `from`.
    func tap(_ model: BeatTapModel, clock: FakeSongClock, grid: BeatGrid, offset: Double, count: Int = 8) async {
        if !model.playing { await model.start(URL(fileURLWithPath: "/tmp/x.m4a")).value }
        let i = grid.beatTimes.firstIndex { $0 >= 12 }!
        for k in 0..<count {
            clock.seconds = grid.beatTimes[i + k] + offset
            model.tap()
        }
    }

    @Test func tapsAreTimedByTheSongAndCounted() async {
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)
        await model.start(URL(fileURLWithPath: "/tmp/x.m4a")).value
        clock.seconds = nil
        model.tap()
        #expect(model.tapCount == 0, "nothing is heard yet, so a tap means nothing")
        for t in [10.0, 10.5, 11.0] {
            clock.seconds = t
            model.tap()
        }
        #expect(model.tapCount == 3)
        #expect(abs((model.bpm ?? 0) - 120) < 0.01)
        #expect(!model.canSave, "four taps are needed")
        clock.seconds = 11.5
        model.tap()
        #expect(model.canSave)
        model.reset()
        #expect(model.tapCount == 0 && model.bpm == nil)
    }

    @Test func whenTheSongEndsPlayingStopsAndTapsAreRefused() async {
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)
        await model.start(URL(fileURLWithPath: "/tmp/x.m4a")).value
        clock.seconds = 10
        model.tap()
        #expect(model.tapCount == 1 && model.playing)
        clock.onFinish?()
        #expect(!model.playing, "the sheet shows Play again once the song is over")
        #expect(clock.started == nil, "the clock is halted")
        clock.seconds = 41
        model.tap()
        #expect(model.tapCount == 1, "a clock running past the end must not count taps")
        await model.start(URL(fileURLWithPath: "/tmp/x.m4a")).value
        #expect(model.playing)
    }

    @Test func startingPlaysTheFileAndAFailureIsSaid() async {
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)
        let url = URL(fileURLWithPath: "/tmp/x.m4a")
        await model.start(url).value
        #expect(clock.started == url && model.playing)
        model.stop()
        #expect(clock.started == nil && !model.playing)
        clock.failToStart = true
        await model.start(url).value
        #expect(!model.playing && model.failure == "The song could not be played.")
    }

    @Test func savingMovesTheSavedGridOntoTheTaps() async throws {
        let song = try await savedSong()
        let before = try #require(files.readGrid(for: song.audioFileName))
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)
        await tap(model, clock: clock, grid: before, offset: 0.2)

        let said = await model.save(song, files: files, context: context)
        #expect(said == nil, "\(said ?? "")")
        let after = try #require(files.readGrid(for: song.audioFileName), "the corrected grid is saved beside the song")
        let wanted = before.beatTimes.map { $0 + 0.2 }
        for b in after.beatTimes where b > 3 && b < 36 {
            let miss = wanted.map { abs($0 - b) }.min()!
            #expect(miss < 0.04, "beat \(b) is \(miss) from the tapped line")
        }
        #expect(files.isCorrected(song.audioFileName), "a grid made from taps is marked, so a trim keeps it")
        #expect(abs(song.bpm - after.bpm) < 0.001, "the record carries the corrected tempo")
        #expect(abs(song.bpm - 120) < 2)
    }

    @Test func refusedTapsLeaveTheGridAlone() async throws {
        let song = try await savedSong()
        let bytes = try Data(contentsOf: files.gridURL(for: song.audioFileName))
        let bpm = song.bpm
        let grid = try #require(files.readGrid(for: song.audioFileName))
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)

        await tap(model, clock: clock, grid: grid, offset: 0, count: 3)
        #expect(await model.save(song, files: files, context: context) == "Tap at least 4 beats in a row.")

        model.reset()
        for t in [12.0, 12.45, 13.2, 13.45, 14.3, 14.35] {
            clock.seconds = t
            model.tap()
        }
        #expect(await model.save(song, files: files, context: context) == BeatTapModel.text(.uneven))
        // Invariant: a refused correction writes nothing, so the grid file and the tempo are exactly as before.
        #expect(try Data(contentsOf: files.gridURL(for: song.audioFileName)) == bytes)
        #expect(song.bpm == bpm)
    }

    @Test func aMissingGridIsFoundAgainBeforeItIsCorrected() async throws {
        let song = try await savedSong()
        let reference = try #require(files.readGrid(for: song.audioFileName))
        try FileManager.default.removeItem(at: files.gridURL(for: song.audioFileName))
        let clock = FakeSongClock()
        let model = BeatTapModel(clock: clock)
        await tap(model, clock: clock, grid: reference, offset: 0.1)
        #expect(await model.save(song, files: files, context: context) == nil)
        let after = try #require(files.readGrid(for: song.audioFileName))
        #expect(after.isUsable && abs(after.bpm - 120) < 2)
    }
}

/// The tap sheet plays through SongPlayer's off main thread starter (the system warns that `setActive`
/// on the main thread can hang the UI). Offline engine and a stand in session setup: no real session.
@MainActor
struct MusicBeatTapSessionTests {
    private func player(_ probe: SessionSetupProbe) throws -> SongPlayer {
        let engine = AVAudioEngine()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        return SongPlayer(engine: engine, latency: { 0 }, sessionSetup: { probe.run() })
    }

    @Test func playingSetsUpTheSessionOffTheMainThreadThenTurnsOn() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let probe = SessionSetupProbe(hold: true)
        let song = try player(probe)
        let model = BeatTapModel(clock: song)
        defer { model.stop() }
        let start = model.start(url)
        try await probe.waitUntilEntered()
        #expect(!model.playing, "taps are refused until the song really plays")
        probe.release()
        await start.value
        #expect(probe.ranOnMain == false, "session set up off the main thread")
        #expect(model.playing && song.running && model.failure == nil)
    }

    /// A session that will not come up: the sheet says the song could not be played, as it did when the
    /// synchronous start threw, and taps stay off.
    @Test func aFailedSessionSetupSaysTheSongCouldNotPlay() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let engine = AVAudioEngine()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        let song = SongPlayer(engine: engine, latency: { 0 }, sessionSetup: { throw SessionSetupFailure() })
        let model = BeatTapModel(clock: song)
        defer { model.stop() }
        await model.start(url).value
        #expect(model.failure == "The song could not be played.")
        #expect(!model.playing && !song.running)
    }

    @Test func aStopWhileTheSongStartsLeavesTheSheetStopped() async throws {
        let folder = try MusicTestAudio.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("song.wav")
        try MusicTestAudio.writeSynth(to: url, seconds: 3)
        let probe = SessionSetupProbe(hold: true)
        let song = try player(probe)
        let model = BeatTapModel(clock: song)
        let start = model.start(url)
        try await probe.waitUntilEntered()
        model.stop()
        probe.release()
        await start.value
        #expect(!model.playing && !song.running, "the stop came last")
        #expect(model.failure == nil)
    }
}
