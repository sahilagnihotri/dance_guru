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

    @ObservationIgnored private let listener = MicListener()
    @ObservationIgnored private let player = RhythmPlayer()
    @ObservationIgnored private let songPlayer = SongPlayer()
    /// The beat grid of the song playing, when the source is a song.
    @ObservationIgnored private var songGrid: BeatGrid?

    init(style: Style, level: Level) {
        self.style = style
        self.level = level
        bpm = PracticeTempo.initial(style)
    }

    /// Ask for the microphone if needed, then listen. A refusal offers the built-in rhythm instead.
    func listen() async {
        stop()
        switch MicListener.permission {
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
        do {
            makeSequence()
            session = PracticeSession()
            taps = TapTempo()
            try listener.start(style: style) { [weak self] reading in self?.heard(reading) }
            source = .mic
            phase = PracticePhase(source: .mic, session: session.state)
        } catch {
            fail("The microphone could not start: \(error.localizedDescription)")
        }
    }

    func useBuiltInRhythm() {
        stop()
        do {
            makeSequence()
            try player.start(style: style, bpm: bpm)
            source = .builtIn
            phase = .builtIn
        } catch {
            fail("The rhythm could not play: \(error.localizedDescription)")
        }
    }

    /// Dance to a saved song. The figures follow the song's own beat grid, found when it was saved.
    func useSong(id: UUID, title: String, grid: BeatGrid, file: URL) {
        stop()
        guard grid.isUsable else {
            error = "Dance Guru could not find the beat in this song."
            return
        }
        do {
            makeSequence()
            songGrid = grid
            bpm = grid.bpm
            songPlayer.onFinish = { [weak self] in self?.stop() }
            try songPlayer.start(file: file)
            source = .song(id)
            phase = PracticePhase(source: .song(id), session: session.state, songTitle: title)
        } catch {
            fail("The song could not play: \(error.localizedDescription)")
        }
    }

    /// The song's audio is not on this device, so it cannot be played here.
    func songUnavailable() {
        stop()
        error = "This song is on another device. Songs stay on the device that recorded them."
    }

    /// Built-in rhythm only: a new tempo restarts the rhythm from the top of the sequence.
    func setTempo(_ newBPM: Double) {
        bpm = PracticeTempo.clamp(newBPM)
        if source == .builtIn { useBuiltInRhythm() }
    }

    func stop() {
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
