import AVFoundation
import DanceGuruAudio
import DanceGuruKit
import Observation

/// Runs one practice: picks the music source, builds a sequence and says where the figures are.
@MainActor
@Observable
final class PracticeModel {
    let style: Style
    let level: Level
    private(set) var phase: PracticePhase = .choosing
    private(set) var source: PracticeSource?
    private(set) var session = PracticeSession()
    private(set) var sequence: PracticeSequence?
    private(set) var bpm: Double
    private(set) var error: String?
    private var taps = TapTempo()

    @ObservationIgnored private let listener: MicListener
    @ObservationIgnored private let player: RhythmPlayer
    @ObservationIgnored private let songPlayer: SongPlayer
    @ObservationIgnored private let micPermission: () -> MicListener.Permission
    /// The beat grid of the song playing, when the source is a song.
    @ObservationIgnored private var songGrid: BeatGrid?
    /// Bumped by every start and stop. The audio session comes up off the main thread, so a source
    /// starts a moment after it is picked; a stop or a newer start in that moment wins.
    @ObservationIgnored private var generation = 0
    /// The source whose audio session is coming up, nil once it plays or is stopped.
    @ObservationIgnored private(set) var starting: PracticeSource?

    /// Tests pass players with offline engines and a stand in session setup, and a fixed permission.
    init(style: Style, level: Level, listener: MicListener? = nil, player: RhythmPlayer? = nil,
         songPlayer: SongPlayer? = nil, micPermission: @escaping () -> MicListener.Permission = { MicListener.permission }) {
        self.style = style
        self.level = level
        self.listener = listener ?? MicListener()
        self.player = player ?? RhythmPlayer()
        self.songPlayer = songPlayer ?? SongPlayer()
        self.micPermission = micPermission
        bpm = PracticeTempo.initial(style)
    }

    /// Ask for the microphone if needed, then listen. A refusal offers the built-in rhythm instead.
    func listen() async {
        stop()
        switch micPermission() {
        case .denied:
            phase = .micDenied
            return
        case .undetermined:
            guard await MicListener.requestPermission() else {
                phase = .micDenied
                return
            }
        case .granted:
            break
        }
        makeSequence()
        session = PracticeSession()
        taps = TapTempo()
        let listener = self.listener, style = self.style
        let onReading: @MainActor (TrackerReading) -> Void = { [weak self] reading in self?.heard(reading) }
        await begin(.mic, failure: "The microphone could not start") {
            try await listener.startActivatingSession(style: style, onReading: onReading)
        } started: { [weak self] in
            guard let self else { return }
            phase = PracticePhase(source: .mic, session: session.state)
        }.value
    }

    /// Starts the built-in rhythm. The returned task ends once it plays, fails or is stopped.
    @discardableResult
    func useBuiltInRhythm() -> Task<Void, Never> {
        stop()
        return playBuiltInRhythm()
    }

    /// Starts the rhythm at `bpm` from the top of a new sequence, without a stop first: a tempo change
    /// keeps the source and phase, so the tempo control stays on screen while the rhythm restarts.
    private func playBuiltInRhythm() -> Task<Void, Never> {
        makeSequence()
        let player = self.player, style = self.style, bpm = self.bpm
        return begin(.builtIn, failure: "The rhythm could not play") {
            try await player.startActivatingSession(style: style, bpm: bpm)
        } started: { [weak self] in self?.phase = .builtIn }
    }

    /// Dance to a saved song. The figures follow the song's own beat grid, found when it was saved.
    /// The returned task ends once the song plays, fails or is stopped; nil when the grid is unusable.
    @discardableResult
    func useSong(id: UUID, title: String, grid: BeatGrid, file: URL) -> Task<Void, Never>? {
        stop()
        guard grid.isUsable else {
            error = "Dance Guru could not find the beat in this song."
            return nil
        }
        makeSequence()
        songGrid = grid
        bpm = grid.bpm
        songPlayer.onFinish = { [weak self] in self?.stop() }
        let songPlayer = self.songPlayer
        return begin(.song(id), failure: "The song could not play") {
            try await songPlayer.startActivatingSession(file: file)
        } started: { [weak self] in
            guard let self else { return }
            phase = PracticePhase(source: .song(id), session: session.state, songTitle: title)
        }
    }

    /// Runs `start`, which activates the audio session off the main thread and then plays. The source
    /// and phase change only once it really plays, and only when no stop or newer start came meanwhile.
    private func begin(_ next: PracticeSource, failure: String,
                       start: @escaping @MainActor () async throws -> Void,
                       started: @escaping @MainActor () -> Void) -> Task<Void, Never> {
        generation += 1
        let mine = generation
        starting = next
        return Task { [weak self] in
            do {
                try await start()
                guard let self, mine == generation else { return }
                starting = nil
                source = next
                started()
            } catch {
                guard let self, mine == generation else { return }
                fail("\(failure): \(error.localizedDescription)")
            }
        }
    }

    /// The song's audio is not on this device, so it cannot be played here.
    func songUnavailable() {
        stop()
        error = "This song is on another device. Songs stay on the device that recorded them."
    }

    /// Built-in rhythm only: a new tempo restarts the rhythm from the top of the sequence, also while
    /// the rhythm is still starting. The returned task ends once it plays again.
    @discardableResult
    func setTempo(_ newBPM: Double) -> Task<Void, Never>? {
        bpm = PracticeTempo.clamp(newBPM)
        guard source == .builtIn || starting == .builtIn else { return nil }
        return playBuiltInRhythm()
    }

    func stop() {
        generation += 1
        starting = nil
        listener.stop()
        player.stop()
        songPlayer.stop()
        songGrid = nil
        source = nil
        if phase != .micDenied { phase = .choosing }
    }

    /// Tap along with the music to fix the tempo or the beat the tracker picked.
    func tap() {
        guard source == .mic, let now = listener.audioTime() else { return }
        taps.tap(at: now)
        if taps.taps.count >= 3 { listener.correct(withTaps: taps.taps) }
    }

    /// The music's beat now, nil while paused or still listening.
    var musicBeat: Double? {
        switch source {
        case .builtIn: player.seconds.map { PracticeTimeline.builtInBeat(seconds: $0, bpm: bpm) }
        case .mic: listener.audioTime().flatMap { session.beat(at: $0) }
        case .song: songGrid.flatMap { grid in songPlayer.seconds.flatMap { PracticeTimeline.songBeat(seconds: $0, grid: grid) } }
        case nil: nil
        }
    }

    var sequenceBeat: Double? {
        PracticeTimeline.sequenceBeat(musicBeat: musicBeat, duration: sequence?.durationBeats ?? 0)
    }

    private func heard(_ reading: TrackerReading) {
        guard source == .mic else { return }
        session.update(reading)
        bpm = session.state == .locked ? session.bpm : reading.bpm
        phase = PracticePhase(source: .mic, session: session.state)
    }

    private func makeSequence() {
        error = nil
        let request = SequenceRequest(style: style, level: level, phrases: 4, seed: UInt64.random(in: 1...UInt64.max))
        sequence = try? SequenceGenerator.generate(request, library: StepCatalog.library)
        if sequence == nil { error = "No steps for \(style.rawValue) at this level yet." }
    }

    private func fail(_ message: String) {
        stop()
        error = message
    }
}

/// The built-in rhythm's tempo. A style with a sourced competition range (ballroom tango, 124 to 132 quicks a
/// minute) starts inside it, and the stepper still allows any tempo in `bounds`, so a dancer can practise
/// slower; a hint says where the competition range is (DG-90).
enum PracticeTempo {
    /// What the tempo stepper allows for every style.
    static let bounds: ClosedRange<Double> = 60...200

    static func clamp(_ bpm: Double) -> Double { min(max(bpm, bounds.lowerBound), bounds.upperBound) }

    /// The first tempo for `style`: its typical tempo, moved into its competition range when it has one.
    static func initial(_ style: Style) -> Double {
        initial(typical: LearnSession.defaultTempo(style), range: style.tempoRangeBPM)
    }

    static func initial(typical: Double, range: ClosedRange<Double>?) -> Double {
        let bpm = clamp(typical)
        guard let range else { return bpm }
        return min(max(bpm, range.lowerBound), range.upperBound)
    }

    /// The line under the stepper, nil for a style with no sourced range.
    static func hint(_ style: Style, bpm: Double) -> String? {
        guard let range = style.tempoRangeBPM else { return nil }
        let span = "\(Int(range.lowerBound)) to \(Int(range.upperBound)) BPM"
        if bpm < range.lowerBound { return "Slower than competition tempo, \(span)" }
        if bpm > range.upperBound { return "Faster than competition tempo, \(span)" }
        return "Competition tempo, \(span)"
    }
}
