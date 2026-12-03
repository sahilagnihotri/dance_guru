import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import Foundation
import Observation
import SwiftData

/// What plays the song while the dancer taps, and says how far into it the dancer has heard. The real one
/// is `SongPlayer` (output latency already taken off); tests use a fixed clock.
@MainActor
protocol SongClock: AnyObject {
    /// Seconds of the song heard so far, nil until it plays.
    var seconds: Double? { get }
    /// Plays `file`, returning once it plays. A `halt` meanwhile wins: nothing plays then.
    func begin(_ file: URL) async throws
    func halt()
    /// Called on the main actor when the whole song has played.
    var onFinish: (() -> Void)? { get set }
}

extension SongPlayer: SongClock {
    /// Through the off main thread starter: `setActive` on the main thread can hang the UI.
    func begin(_ file: URL) async throws { try await startActivatingSession(file: file) }
    func halt() { stop() }
}

extension MusicLibrary {
    /// Shifts and rescales the song's saved grid so it lands on the dancer's taps (DG-50). Analyses the
    /// audio first when the grid is missing. Throws `BeatGridCorrection.Problem` for taps that are too few
    /// or too uneven, and then changes nothing.
    @MainActor
    @discardableResult
    static func correctBeat(of song: SavedSong, taps: [Double], files: SongFiles, context: ModelContext) async throws -> BeatGrid {
        guard let grid = try await grid(for: song, files: files, context: context) else {
            throw AudioFileError.unreadable
        }
        let fixed = try BeatGridCorrection.corrected(grid, taps: taps,
                                                     beatsPerBar: PracticeTimeline.pattern(for: song.style).beatsPerBar)
        try apply(fixed, to: song, files: files, context: context, corrected: true)
        return fixed
    }
}

/// Tapping the beat on a saved song while it plays. Taps are times in the song (`TapTempo` keeps the last
/// eight and starts over after a pause of more than two seconds); saving corrects the song's grid.
@MainActor
@Observable
final class BeatTapModel {
    private(set) var tapper = TapTempo()
    private(set) var playing = false
    private(set) var failure: String?
    private(set) var saving = false

    @ObservationIgnored let clock: SongClock
    /// Bumped by every start and stop, so a stop (or a newer start) while the song is starting wins.
    @ObservationIgnored private var generation = 0

    init(clock: SongClock) {
        self.clock = clock
        clock.onFinish = { [weak self] in self?.songEnded() }
    }

    /// The song has played to its end: the clock keeps counting past it, so taps stop here and the sheet
    /// offers Play again.
    private func songEnded() {
        generation += 1
        clock.halt()
        playing = false
    }

    var tapCount: Int { tapper.taps.count }
    var bpm: Double? { tapper.bpm }
    var canSave: Bool { tapCount >= BeatGridCorrection.minimumTaps && !saving }

    /// Plays the song. `playing` turns on once it really plays; the returned task ends then, or on a
    /// failure or a stop.
    @discardableResult
    func start(_ file: URL) -> Task<Void, Never> {
        failure = nil
        generation += 1
        let mine = generation
        let clock = self.clock
        return Task { [weak self] in
            do {
                try await clock.begin(file)
                guard let self, mine == generation else { return }
                playing = true
            } catch {
                guard let self, mine == generation else { return }
                failure = "The song could not be played."
            }
        }
    }

    func stop() {
        generation += 1
        clock.halt()
        playing = false
    }

    /// One tap, at the song's current time. Ignored until the song is playing and after it has ended.
    func tap() {
        guard playing, let t = clock.seconds else { return }
        tapper.tap(at: t)
        failure = nil
    }

    func reset() {
        tapper = TapTempo()
        failure = nil
    }

    /// Corrects the song's grid from the taps. Nil on success, else what to tell the dancer.
    func save(_ song: SavedSong, files: SongFiles, context: ModelContext) async -> String? {
        guard canSave else { return Self.text(.tooFewTaps) }
        saving = true
        defer { saving = false }
        do {
            try await MusicLibrary.correctBeat(of: song, taps: tapper.taps, files: files, context: context)
            return nil
        } catch let problem as BeatGridCorrection.Problem {
            failure = Self.text(problem)
        } catch {
            failure = "The beat could not be saved: \(error.localizedDescription)"
        }
        return failure
    }

    static func text(_ p: BeatGridCorrection.Problem) -> String {
        switch p {
        case .tooFewTaps: "Tap at least \(BeatGridCorrection.minimumTaps) beats in a row."
        case .uneven: "Those taps were not steady. Tap again on the beat, evenly."
        case .impossibleTempo: "That is too slow or too fast to be the beat. Tap once per beat."
        }
    }
}
