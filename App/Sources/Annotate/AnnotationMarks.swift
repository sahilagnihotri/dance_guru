import DanceGuruAudio
import Foundation

/// Turns touches on the annotate pad into beat marks. A tap is a beat, a long press is a downbeat,
/// a double tap is a phrase start. Every mark is timed at touch down in the music's own clock.
struct AnnotationMarks: Equatable {
    enum Kind: Equatable { case beat, downbeat, phraseStart }

    /// A touch held this long is a long press.
    static let longPress = 0.35
    /// Two taps closer than this on the wall clock are a double tap. Kept under the 0.3 s between
    /// beats of vals at 200 bpm, the fastest tempo the app tracks.
    static let doubleTapGap = 0.22

    private(set) var beats: [Double] = []
    private(set) var downbeats: [Double] = []
    private(set) var phraseStarts: [Double] = []
    private var lastTap: (media: Double, wall: Double)?

    static func == (a: Self, b: Self) -> Bool {
        a.beats == b.beats && a.downbeats == b.downbeats && a.phraseStarts == b.phraseStarts
    }

    var isEmpty: Bool { beats.isEmpty }

    /// `media` is the music position at touch down, `wall` the wall clock at touch down, `held` how long the finger stayed.
    mutating func touch(media: Double, wall: Double, held: Double) -> Kind {
        if held >= Self.longPress {
            beats.append(media)
            downbeats.append(media)
            lastTap = nil
            return .downbeat
        }
        if let last = lastTap, wall - last.wall <= Self.doubleTapGap {
            // The first tap already went in as a beat; it becomes the phrase start, the second adds nothing.
            downbeats.append(last.media)
            phraseStarts.append(last.media)
            lastTap = nil
            return .phraseStart
        }
        beats.append(media)
        lastTap = (media, wall)
        return .beat
    }

    mutating func clear() { self = AnnotationMarks() }

    func annotation(recording: String, pattern: RhythmPattern) -> BeatAnnotation {
        BeatAnnotation(recording: recording, pattern: pattern, beats: beats.sorted(),
                       downbeats: downbeats.sorted(), phraseStarts: phraseStarts.sorted())
    }
}

enum AnnotationFiles {
    static func encode(_ a: BeatAnnotation) throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try e.encode(a)
    }

    static func decode(_ data: Data) throws -> BeatAnnotation {
        try JSONDecoder().decode(BeatAnnotation.self, from: data)
    }

    /// `song.m4a` is annotated in `song.beats.json`.
    static func fileName(for recording: String) -> String {
        (recording as NSString).deletingPathExtension + ".beats.json"
    }
}
