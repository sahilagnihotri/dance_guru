import Testing
import DanceGuruAudio
@testable import DanceGuru

struct AnnotationMarksTests {
    @Test func aShortTapIsABeat() {
        var m = AnnotationMarks()
        #expect(m.touch(media: 1.0, wall: 10.0, held: 0.1) == .beat)
        #expect(m.beats == [1.0] && m.downbeats.isEmpty && m.phraseStarts.isEmpty)
    }

    @Test func aLongPressIsADownbeatAtTheMomentOfTouch() {
        var m = AnnotationMarks()
        #expect(m.touch(media: 2.0, wall: 10.0, held: 0.5) == .downbeat)
        #expect(m.beats == [2.0] && m.downbeats == [2.0], "a downbeat is also a beat, timed at touch down")
    }

    @Test func aDoubleTapMarksAPhraseStartAtTheFirstTap() {
        var m = AnnotationMarks()
        _ = m.touch(media: 3.0, wall: 10.0, held: 0.05)
        #expect(m.touch(media: 3.15, wall: 10.15, held: 0.05) == .phraseStart)
        #expect(m.beats == [3.0], "the second tap of a double tap adds no beat")
        #expect(m.downbeats == [3.0] && m.phraseStarts == [3.0])
    }

    @Test func beatsAtFastValsTempoStayBeats() {
        // Vals at 200 bpm puts beats 0.3 s apart; they must not read as double taps.
        var m = AnnotationMarks()
        for i in 0..<4 { #expect(m.touch(media: Double(i) * 0.3, wall: 20 + Double(i) * 0.3, held: 0.05) == .beat) }
        #expect(m.beats.count == 4 && m.phraseStarts.isEmpty)
    }

    @Test func aTripleTapIsOnePhraseStartThenABeat() {
        var m = AnnotationMarks()
        _ = m.touch(media: 1.0, wall: 1.0, held: 0.05)
        _ = m.touch(media: 1.1, wall: 1.1, held: 0.05)
        #expect(m.touch(media: 1.2, wall: 1.2, held: 0.05) == .beat)
        #expect(m.beats == [1.0, 1.2] && m.phraseStarts == [1.0])
    }

    @Test func pausedPlaybackStillUsesTheWallClockForDoubleTaps() {
        // The media clock stands still while paused, so only wall time can separate taps.
        var m = AnnotationMarks()
        _ = m.touch(media: 5.0, wall: 1.0, held: 0.05)
        #expect(m.touch(media: 5.0, wall: 2.0, held: 0.05) == .beat)
    }

    @Test func theExportIsSortedAndNamedForTheRecording() throws {
        var m = AnnotationMarks()
        _ = m.touch(media: 2.0, wall: 1.0, held: 0.05)
        _ = m.touch(media: 1.0, wall: 2.0, held: 0.5)
        let a = m.annotation(recording: "song.m4a", pattern: .vals)
        #expect(a.recording == "song.m4a" && a.pattern == .vals)
        #expect(a.beats == [1.0, 2.0] && a.downbeats == [1.0])
        let back = try AnnotationFiles.decode(AnnotationFiles.encode(a))
        #expect(back == a)
    }

    /// DG-89: the Annotate rhythm picker names each rhythm as its style's song tag, so ballroom reads
    /// "Ballroom tango" and not the capitalised raw value "Ballroomtango".
    @MainActor @Test func rhythmPickerUsesStyleNames() {
        #expect(RhythmPattern.allCases.map(AnnotateView.patternName) == ["Tango", "Milonga", "Vals", "Ballroom tango"])
    }
}
