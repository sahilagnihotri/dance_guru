import AVFoundation
import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

@MainActor
struct MusicImportTests {
    let root: URL
    let files: SongFiles
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        root = try MusicTestAudio.folder()
        files = SongFiles(folder: root.appendingPathComponent("Music"))
        container = try DanceGuruSchema.container(storage: .inMemory)
    }

    func model(_ matcher: SongMatcher = FakeMatcher()) -> SongRecordingModel {
        SongRecordingModel(capture: SynthCapture(permission: { .granted }, request: { true }), matcher: matcher, files: files)
    }

    func songs() throws -> [SavedSong] { try context.fetch(FetchDescriptor<SavedSong>()) }

    func folderContents() -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: files.folder.path)) ?? []
    }

    @Test func aWavFileBecomesAnAnalysedNamedM4a() async throws {
        let wav = root.appendingPathComponent("Poema.wav")
        try MusicTestAudio.writeSynth(to: wav, seconds: 30)
        let m = model()
        await m.importFile(wav, style: .tango, context: context)
        let s = try #require(try songs().first)
        #expect(m.state == .done(s.id))
        #expect(s.origin == .imported)
        #expect(s.audioFileName.hasSuffix(".m4a"))
        let saved = try AVAudioFile(forReading: files.url(for: s.audioFileName))
        let format = saved.fileFormat.settings[AVFormatIDKey] as? UInt32
        #expect(format == kAudioFormatMPEG4AAC, "converted, not copied")
        #expect(saved.fileFormat.channelCount == 1)
        #expect(abs(s.durationSeconds - 30) < 0.5, "duration \(s.durationSeconds)")
        #expect(abs(s.bpm - 120) < 1.5, "bpm \(s.bpm)")
        #expect(files.readGrid(for: s.audioFileName)?.isUsable == true)
        #expect(s.title == "Test Tango")
        #expect(FileManager.default.fileExists(atPath: wav.path), "the picked file is left where it was")
    }

    @Test func aTextFileNamedMp3SavesNothing() async throws {
        let fake = root.appendingPathComponent("song.mp3")
        try Data("this is not a song".utf8).write(to: fake)
        let matcher = FakeMatcher()
        let m = model(matcher)
        await m.importFile(fake, style: .tango, context: context)
        #expect(m.state == .failed("This file cannot be read."))
        #expect(try songs().isEmpty)
        #expect(folderContents().isEmpty)
        #expect(matcher.calls == 0, "nothing sent to Shazam")
    }

    @Test func aFileLongerThanTheLimitIsRefused() async throws {
        let wav = root.appendingPathComponent("mix.wav")
        try MusicTestAudio.writeSynth(to: wav, seconds: 30, sampleRate: 8_000)
        let out = root.appendingPathComponent("out.m4a")
        await #expect(throws: AudioFileError.tooLong(minutes: 1)) {
            try await SongImport.convert(wav, to: out, maximumSeconds: 20)
        }
        #expect(!FileManager.default.fileExists(atPath: out.path))
        #expect(try await SongImport.convert(wav, to: out, maximumSeconds: 60) > 29)
    }
}
