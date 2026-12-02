import DanceGuruKit
import DanceGuruStore
import Foundation
import Observation
import SwiftData

/// Recording a song playing in the room, then saving, analysing and naming it, in that order: the
/// audio is saved first, so a failed analysis or Shazam failure never loses a recording.
@MainActor
@Observable
final class SongRecordingModel {
    enum State: Equatable {
        case idle, micDenied
        case recording(since: Date)
        /// Reading the file and finding the beats.
        case analysing
        /// Asking Shazam.
        case naming
        /// The saved song's id.
        case done(UUID)
        case failed(String)
    }

    /// Shorter recordings are discarded: too little to find a beat or a name.
    static let minimumSeconds = 10.0

    private(set) var state: State = .idle
    /// The dancer left the app while recording. Without a background audio mode iOS suspends the
    /// app, so the recording may have a gap.
    private(set) var leftApp = false

    @ObservationIgnored let capture: AudioCapture
    @ObservationIgnored let matcher: SongMatcher
    @ObservationIgnored let files: SongFiles
    @ObservationIgnored let shazamLibrary: ShazamLibraryAdder
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private(set) var tempURL: URL?

    init(capture: AudioCapture, matcher: SongMatcher, files: SongFiles,
         shazamLibrary: ShazamLibraryAdder = FakeShazamLibrary(), now: @escaping () -> Date = Date.init) {
        self.capture = capture
        self.matcher = matcher
        self.files = files
        self.shazamLibrary = shazamLibrary
        self.now = now
    }

    /// Adds a song Shazam named to the dancer's own Shazam library, and says how it went.
    func addToShazam(_ song: SavedSong) async -> String {
        guard let entry = ShazamEntry(song) else { return "Shazam has not named this song." }
        do {
            try await shazamLibrary.add(entry)
            return "Added to your Shazam library."
        } catch {
            return "Could not add it to Shazam: \(error.localizedDescription)"
        }
    }

    var isRecording: Bool { if case .recording = state { true } else { false } }
    var isBusy: Bool { state == .analysing || state == .naming }

    func start() async {
        guard !isRecording, !isBusy else { return }
        switch capture.permission {
        case .denied:
            state = .micDenied
            return
        case .undetermined:
            guard await capture.requestPermission() else {
                state = .micDenied
                return
            }
        case .granted:
            break
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("song-\(UUID().uuidString).m4a")
        do {
            leftApp = false
            try capture.start(to: url)
            tempURL = url
            state = .recording(since: now())
        } catch {
            state = .failed("The microphone could not start.")
        }
    }

    /// Stops, then saves, analyses and names the song.
    func stop(style: Style, context: ModelContext) async {
        guard isRecording, let url = tempURL else { return }
        tempURL = nil
        let seconds: Double
        do {
            seconds = try await capture.stop()
        } catch {
            discard(url)
            state = .failed("The recording could not be finished.")
            return
        }
        guard seconds >= Self.minimumSeconds else {
            discard(url)
            state = .failed("Record at least \(Int(Self.minimumSeconds)) seconds of the song.")
            return
        }
        let song: SavedSong
        do {
            song = try MusicLibrary.save(url, origin: .recorded, style: style, duration: seconds, at: now(),
                                         files: files, context: context)
        } catch {
            discard(url)
            state = .failed("The song could not be saved.")
            return
        }
        await analyseAndName(song, context: context)
    }

    /// Called when the app goes to the background while recording.
    func noteLeftApp() {
        if isRecording { leftApp = true }
    }

    /// Said on the recording sheet when the recording may have stopped growing.
    var gapWarning: String? {
        guard isRecording else { return nil }
        if capture.interrupted {
            return "Recording stopped: a call or another app took the microphone, or the microphone changed. Stop and save to keep what was recorded."
        }
        if leftApp {
            return "Dance Guru left the screen, so the recording may have a gap. Stop and save to keep what was recorded."
        }
        return nil
    }

    /// Stops and saves on its own once the recording is full (`MicCapture.maximumSeconds`), so the
    /// screen never keeps counting while nothing more is written. The recording sheet calls it while
    /// it records.
    func stopIfFull(style: Style, context: ModelContext) async {
        guard isRecording, capture.reachedLimit else { return }
        await stop(style: style, context: context)
    }

    /// Imports a picked file: converts it, saves it as `imported`, then analyses and names it like a
    /// recording. Nothing is saved when the file cannot be read.
    func importFile(_ source: URL, style: Style, context: ModelContext) async {
        guard !isRecording, !isBusy else { return }
        state = .analysing
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("import-\(UUID().uuidString).m4a")
        let seconds: Double
        do {
            seconds = try await SongImport.convert(source, to: temp)
        } catch {
            try? FileManager.default.removeItem(at: temp)
            state = .failed((error as? AudioFileError)?.errorDescription ?? AudioFileError.unreadable.errorDescription ?? "")
            return
        }
        let song: SavedSong
        do {
            song = try MusicLibrary.save(temp, origin: .imported, style: style, duration: seconds, at: .now,
                                         files: files, context: context)
        } catch {
            try? FileManager.default.removeItem(at: temp)
            state = .failed("The song could not be saved.")
            return
        }
        await analyseAndName(song, context: context)
    }

    /// Finds the beats, then asks Shazam. Neither failing removes the song: it keeps its dated title,
    /// or shows "Beat not found".
    func analyseAndName(_ song: SavedSong, context: ModelContext) async {
        let audio = files.url(for: song.audioFileName)
        state = .analysing
        if let grid = try? await MusicLibrary.analyse(audio, style: song.style) {
            try? MusicLibrary.apply(grid, to: song, files: files, context: context)
        }
        state = .naming
        if let match = try? await matcher.identify(fileAt: audio) {
            try? MusicLibrary.apply(match, to: song, context: context)
        }
        state = .done(song.id)
    }

    /// Asks Shazam again for a saved song, from the detail screen. True when Shazam named it.
    func name(_ song: SavedSong, context: ModelContext) async -> Bool {
        guard !isRecording, !isBusy, files.exists(song.audioFileName) else { return false }
        state = .naming
        defer { state = .idle }
        guard let match = try? await matcher.identify(fileAt: files.url(for: song.audioFileName)) else { return false }
        try? MusicLibrary.apply(match, to: song, context: context)
        return true
    }

    /// Stops without saving anything.
    func cancel() async {
        if isRecording { _ = try? await capture.stop() }
        if let tempURL { discard(tempURL) }
        tempURL = nil
        state = .idle
    }

    /// Back to the start after a finished or failed recording.
    func reset() {
        guard !isRecording, !isBusy else { return }
        state = .idle
    }

    private func discard(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}

/// Real capture and Shazam on a device; a synthesised rhythm and fixed answers under UI tests, so the
/// whole pipeline runs on real audio with known beats. The same switch `Recorders.make` uses.
enum MusicFactory {
    /// The Mac has no phone microphone placement to speak of, and UI tests cannot play music into the
    /// simulator, so both get the synthesised rhythm.
    @MainActor
    static func capture(uiTesting: Bool) -> AudioCapture {
        if uiTesting || ProcessInfo.processInfo.isiOSAppOnMac { return SynthCapture() }
        return MicCapture()
    }

    static func matcher(uiTesting: Bool) -> SongMatcher {
        uiTesting ? FakeMatcher() : ShazamMatcher()
    }

    static func files(uiTesting: Bool) -> SongFiles { .forLaunch(uiTesting: uiTesting) }

    static func shazamLibrary(uiTesting: Bool) -> ShazamLibraryAdder {
        uiTesting ? FakeShazamLibrary() : SystemShazamLibrary()
    }

    @MainActor
    static func recordingModel(uiTesting: Bool) -> SongRecordingModel {
        SongRecordingModel(capture: capture(uiTesting: uiTesting), matcher: matcher(uiTesting: uiTesting),
                           files: files(uiTesting: uiTesting), shazamLibrary: shazamLibrary(uiTesting: uiTesting))
    }
}
