import Foundation
import DanceGuruAudio
import DanceGuruKit

/// Where the music comes from while practising.
enum PracticeSource: Equatable {
    case mic
    case builtIn
    /// A saved song from the Library, by its id.
    case song(UUID)
}

/// What the Practice screen shows. Plain data so the rules are tested without audio.
enum PracticePhase: Equatable {
    /// Nothing running: offer the microphone and the built-in rhythm.
    case choosing
    /// The microphone was refused: say so and offer the built-in rhythm instead.
    case micDenied
    case listening
    case locked
    /// The tracker lost the beat; the figures hold still until it locks again.
    case paused
    case builtIn
    /// Playing a saved song; its beats were found once over the whole recording.
    case song(title: String)

    init(source: PracticeSource, session: PracticeSession.State, songTitle: String = "") {
        switch (source, session) {
        case (.builtIn, _): self = .builtIn
        case (.song, _): self = .song(title: songTitle)
        case (.mic, .listening): self = .listening
        case (.mic, .locked): self = .locked
        case (.mic, .paused): self = .paused
        }
    }

    var status: String {
        switch self {
        case .choosing: "Play music near the phone, or use the built-in rhythm."
        case .micDenied: "The microphone is off for Dance Guru."
        case .listening: "Listening for the beat"
        case .locked: "Dancing with the music"
        case .paused: "Lost the beat, listening again"
        case .builtIn: "Built-in rhythm"
        case .song(let title): "Dancing to \(title)"
        }
    }
}

enum PracticeTimeline {
    /// The rhythm pattern the synth and tracker use for a style.
    static func pattern(for style: Style) -> RhythmPattern {
        switch style {
        case .tango: .tango
        case .milonga: .milonga
        case .vals: .vals
        case .ballroomTango: .ballroomTango
        }
    }

    /// The music's beat after `seconds` of the built-in rhythm. The loop starts on beat 0 of a phrase
    /// and holds whole bars, so the player's running sample time maps straight to beats.
    static func builtInBeat(seconds: Double, bpm: Double) -> Double {
        max(0, seconds) * bpm / 60
    }

    /// The music beat for a saved song after `seconds` of playback: the grid's own beat, so the
    /// figures follow the song's real timing, not an average tempo. Nil for a grid with no usable beat
    /// and after the song has ended.
    static func songBeat(seconds: Double, grid: BeatGrid) -> Double? {
        guard grid.isUsable, seconds <= grid.durationSeconds || grid.durationSeconds <= 0 else { return nil }
        return grid.beat(atSeconds: seconds)
    }

    /// The beat in the practice sequence for a music beat: the sequence repeats, and before the
    /// session's start (a negative beat) the figures wait in their starting pose.
    static func sequenceBeat(musicBeat: Double?, duration: Double) -> Double? {
        guard let musicBeat else { return nil }
        guard duration > 0 else { return 0 }
        return max(0, musicBeat).truncatingRemainder(dividingBy: duration)
    }

    /// Brightness of the beat pulse, 1 on the beat fading to 0 by the next.
    static func pulse(atBeat beat: Double) -> Double {
        let f = beat - beat.rounded(.down)
        return max(0, 1 - f * 2)
    }
}
