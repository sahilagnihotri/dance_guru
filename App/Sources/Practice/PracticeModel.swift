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

    init(style: Style, level: Level) {
        self.style = style
        self.level = level
        bpm = LearnSession.defaultTempo(style)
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

    /// Built-in rhythm only: a new tempo restarts the rhythm from the top of the sequence.
    func setTempo(_ newBPM: Double) {
        bpm = min(max(newBPM, 60), 200)
        if source == .builtIn { useBuiltInRhythm() }
    }

    func stop() {
        listener.stop()
        player.stop()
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
