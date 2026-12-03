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
    /// What Shazam named the song while it was still recording (DG-50), nil until it does. Shown on the
    /// recording sheet and used at save so the after-save match is skipped.
    private(set) var liveMatch: SongMatch?
    /// Names the recording in progress. A live answer carries the id of the recording it was heard in, so
    /// a late answer from one recording can never name the next one.
    @ObservationIgnored private(set) var recordingID: UUID?

    @ObservationIgnored let capture: AudioCapture
    @ObservationIgnored let matcher: SongMatcher
    @ObservationIgnored let files: SongFiles
    @ObservationIgnored let shazamLibrary: ShazamLibraryAdder
    @ObservationIgnored let liveNamer: LiveSongNamer?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private(set) var tempURL: URL?
    /// The file a recording is about to write while its audio session comes up off the main thread, nil
    /// otherwise. A second start is refused then, and a cancel stops the start.
    @ObservationIgnored private(set) var startingURL: URL?
    /// Bumped by every start and cancel, so a cancel while the session comes up wins.
    @ObservationIgnored private var generation = 0

    init(capture: AudioCapture, matcher: SongMatcher, files: SongFiles,
         shazamLibrary: ShazamLibraryAdder = FakeShazamLibrary(), liveNamer: LiveSongNamer? = nil,
         now: @escaping () -> Date = Date.init) {
        self.capture = capture
        self.matcher = matcher
        self.files = files
        self.shazamLibrary = shazamLibrary
        self.liveNamer = liveNamer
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
        guard !isRecording, !isBusy, startingURL == nil else { return }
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
        generation += 1
        let mine = generation
        do {
            leftApp = false
            liveMatch = nil
            let id = UUID()
            recordingID = id
            // The namer is begun and handed to the capture before it starts, so the first buffer reaches it.
            liveNamer?.begin(onMatch: Self.heardCallback(self, recording: id))
            capture.liveNamer = liveNamer
            startingURL = url
            defer { if mine == generation { startingURL = nil } }
            try await capture.startActivatingSession(to: url)
            guard mine == generation else {
                discard(url)
                return
            }
            tempURL = url
            state = .recording(since: now())
        } catch {
            guard mine == generation else { return }
            endLiveNaming()
            state = .failed("The microphone could not start.")
        }
    }

    /// Shazam's answer arrives on its own thread. The callback is built here, outside the main actor, so
    /// it is not main actor isolated, and hops to the main actor itself.
    nonisolated static func heardCallback(_ model: SongRecordingModel, recording: UUID) -> @Sendable (SongMatch) -> Void {
        let ref = WeakModel(model)
        return { match in
            Task { @MainActor in ref.model?.heard(match, recording: recording) }
        }
    }

    private final class WeakModel: @unchecked Sendable {
        weak var model: SongRecordingModel?
        init(_ model: SongRecordingModel) { self.model = model }
    }

    /// The first live match wins, and only while recording: a late answer after Stop is dropped, and so
    /// is one heard in another recording than the one in progress.
    func heard(_ match: SongMatch, recording: UUID) {
        guard isRecording, recording == recordingID, liveMatch == nil, !match.title.isEmpty else { return }
        liveMatch = match
    }

    private func endLiveNaming() {
        capture.liveNamer = nil
        recordingID = nil
        liveNamer?.end()
    }

    /// Stops, then saves, analyses and names the song.
    func stop(style: Style, context: ModelContext) async {
        guard isRecording, let url = tempURL else { return }
        tempURL = nil
        let seconds: Double
        do {
            seconds = try await capture.stop()
            endLiveNaming()
        } catch {
            endLiveNaming()
            discard(url)
            state = .failed("The recording could not be finished.")
            return
        }
        let live = liveMatch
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
        await analyseAndName(song, context: context, live: live)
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
        if capture.restarted {
            return "The microphone changed during the recording, so it has a short silent gap where it switched. It carries on and you can still save it."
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
    /// or shows "Beat not found". A beat the dancer tapped (the `.tapped` marker with a grid that reads
    /// back) is kept and only named: a recording added back from Settings may carry one, and an analysis
    /// would overwrite the grid and clear the marker.
    func analyseAndName(_ song: SavedSong, context: ModelContext, live: SongMatch? = nil) async {
        let audio = files.url(for: song.audioFileName)
        state = .analysing
        if files.isCorrected(song.audioFileName), let tapped = files.readGrid(for: song.audioFileName) {
            try? MusicLibrary.apply(tapped, to: song, files: files, context: context, corrected: true)
        } else if let grid = try? await MusicLibrary.analyse(audio, style: song.style) {
            try? MusicLibrary.apply(grid, to: song, files: files, context: context)
        }
        if let live {
            // Named while recording: no second question to Shazam.
            try? MusicLibrary.apply(live, to: song, context: context)
        } else {
            state = .naming
            if let match = try? await matcher.identify(fileAt: audio) {
                try? MusicLibrary.apply(match, to: song, context: context)
            }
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
        generation += 1
        if let startingURL {
            // The session is still coming up: the stop cancels the capture's start, and nothing was written.
            self.startingURL = nil
            _ = try? await capture.stop()
            discard(startingURL)
        }
        if isRecording { _ = try? await capture.stop() }
        endLiveNaming()
        liveMatch = nil
        if let tempURL { discard(tempURL) }
        tempURL = nil
        state = .idle
    }

    /// Back to the start after a finished or failed recording.
    func reset() {
        guard !isRecording, !isBusy else { return }
        liveMatch = nil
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

    /// Streaming Shazam on a phone; under UI tests a fake that names the synthesised recording after 3 s.
    /// Nil on the Mac, where the capture is synthesised and has no live microphone buffers.
    static func liveNamer(uiTesting: Bool) -> LiveSongNamer? {
        if uiTesting { return FakeLiveNamer(matchAfterSeconds: 3) }
        return ProcessInfo.processInfo.isiOSAppOnMac ? nil : ShazamLiveNamer()
    }

    @MainActor
    static func recordingModel(uiTesting: Bool) -> SongRecordingModel {
        SongRecordingModel(capture: capture(uiTesting: uiTesting), matcher: matcher(uiTesting: uiTesting),
                           files: files(uiTesting: uiTesting), shazamLibrary: shazamLibrary(uiTesting: uiTesting),
                           liveNamer: liveNamer(uiTesting: uiTesting))
    }
}
