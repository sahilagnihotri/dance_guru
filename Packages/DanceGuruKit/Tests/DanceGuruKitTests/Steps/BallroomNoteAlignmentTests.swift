import Foundation
import Testing
@testable import DanceGuruKit

/// DG-115: ballroom teaching notes that name a room alignment.
///
/// A practice sequence chains any ballroom figure after any other and turns it by what came before (DG-103), so
/// a figure does not start in the room alignment its chart gives. A note that names the room (line of dance,
/// wall, centre, a diagonal) is then only true of the chart, so it must say it is the charted alignment, and the
/// figure must also say that in a practice sequence it starts where the one before it ended. The per movement
/// cues carry no room words at all (SequenceGeneratorTests.ballroomCuesHoldAfterAnyPredecessor).
@Suite("Ballroom note alignment")
struct BallroomNoteAlignmentTests {
    static let roomWords = SequenceGeneratorTests.roomWords
    static let sequenceNote = "starts wherever the one before it ended"

    static func namesTheRoom(_ note: String) -> Bool {
        roomWords.contains(where: note.lowercased().contains)
    }

    @Test func roomAlignmentNotesSayTheyAreCharted() throws {
        let figures = try StepLibrary.loadBundled().filter { $0.style == .ballroomTango }
        var roomNotes = 0
        for step in figures {
            let naming = step.teachingNotes.filter(Self.namesTheRoom)
            roomNotes += naming.count
            for note in naming {
                #expect(note.lowercased().contains("charted"), "\(step.id) states a room alignment as absolute: \(note)")
            }
            if !naming.isEmpty {
                #expect(step.teachingNotes.contains { $0.contains(Self.sequenceNote) },
                        "\(step.id) names the room but not that a practice sequence starts where the last figure ended")
            }
        }
        // The notes do name the room, so the checks above ran on real text rather than on nothing.
        #expect(roomNotes >= 4, "only \(roomNotes) ballroom notes name the room")
    }
}
