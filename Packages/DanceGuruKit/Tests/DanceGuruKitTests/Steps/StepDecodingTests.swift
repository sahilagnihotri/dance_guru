import Foundation
import Testing
@testable import DanceGuruKit

@Suite("Step decoding and bundled library")
struct StepDecodingTests {
    static func bundledBasic8() throws -> Step {
        let steps = try StepLibrary.loadBundled()
        return try #require(steps.first { $0.id == "tango.basic8" })
    }

    @Test func decodesBasic8() throws {
        let step = try Self.bundledBasic8()
        #expect(step.schemaVersion == 1)
        #expect(step.dance == .tango)
        #expect(step.style == .tango)
        #expect(step.level == .beginner)
        #expect(step.embrace == .close)
        #expect(step.reviewed == false)
        #expect(step.movements.count == 8)
        #expect(step.durationBeats == 16)
        #expect(step.durationCounts == 8)
    }

    @Test func basic8StartsWithLeaderBackStepOnRight() throws {
        let step = try Self.bundledBasic8()
        #expect(step.start.leader.weight == .left)
        #expect(step.start.follower.weight == .right)
        let first = try #require(step.movements.first)
        #expect(first.leader.weight == .right)
        #expect(first.leader.right.pos.y < step.start.leader.right.pos.y)
        #expect(first.follower.weight == .left)
        #expect(first.cue.text(for: .follower).contains("left"))
    }

    @Test func endIsLastMovement() throws {
        let step = try Self.bundledBasic8()
        #expect(step.end == step.movements.last?.end)
    }

    @Test func positionsDecodeFromArrays() throws {
        let json = Data("""
        {"pos": [0.25, -0.5], "angle": 90}
        """.utf8)
        let placement = try JSONDecoder().decode(FootPlacement.self, from: json)
        #expect(placement.pos == SIMD2(0.25, -0.5))
        #expect(placement.angle == 90)
    }

    @Test func rejectsUnknownSchemaVersion() throws {
        let json = Data("""
        {"schema_version": 2, "id": "x", "dance": "tango", "style": "tango", "level": "beginner",
         "name": "x", "embrace": "close", "reviewed": false, "teaching_notes": [], "movements": [],
         "start": {"leader": {"left": {"pos": [0,0], "angle": 0}, "right": {"pos": [0,0], "angle": 0}, "weight": "left", "torso": 0, "pivot": 0},
                   "follower": {"left": {"pos": [0,0], "angle": 0}, "right": {"pos": [0,0], "angle": 0}, "weight": "left", "torso": 0, "pivot": 0}}}
        """.utf8)
        #expect(throws: StepLibraryError.unsupportedSchema(2)) {
            try StepLibrary.decode(json)
        }
    }

    static func minimalJSON(extra: String, embrace: String = "close") -> Data {
        Data("""
        {"schema_version": 1, "id": "x", "dance": "tango", "style": "tango", "level": "beginner",
         "name": "x", "embrace": "\(embrace)", "reviewed": false, "teaching_notes": [], "movements": [],\(extra)
         "start": {"leader": {"left": {"pos": [0,0], "angle": 0}, "right": {"pos": [0,0], "angle": 0}, "weight": "left", "torso": 0, "pivot": 0},
                   "follower": {"left": {"pos": [0,0], "angle": 0}, "right": {"pos": [0,0], "angle": 0}, "weight": "left", "torso": 0, "pivot": 0}}}
        """.utf8)
    }

    @Test func kindDefaultsToFigure() throws {
        let step = try StepLibrary.decode(Self.minimalJSON(extra: ""))
        #expect(step.kind == nil)
        #expect(step.isLesson == false)
        let figure = try StepLibrary.decode(Self.minimalJSON(extra: #" "kind": "figure","#))
        #expect(figure.isLesson == false)
    }

    @Test func endsTurnedByDefaultsToNoTurn() throws {
        let plain = try StepLibrary.decode(Self.minimalJSON(extra: ""))
        #expect(plain.endsTurnedBy == nil)
        #expect(plain.netTurn == 0)
        let turned = try StepLibrary.decode(Self.minimalJSON(extra: #" "ends_turned_by": 135,"#))
        #expect(turned.endsTurnedBy == 135)
        #expect(turned.netTurn == 135)
        // Encoding a figure without a turn writes no key, so existing JSON round trips unchanged.
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        #expect(!String(decoding: try encoder.encode(plain), as: UTF8.self).contains("ends_turned_by"))
        #expect(String(decoding: try encoder.encode(turned), as: UTF8.self).contains("\"ends_turned_by\":135"))
    }

    @Test func decodesLessonKindAndVEmbrace() throws {
        let step = try StepLibrary.decode(Self.minimalJSON(extra: #" "kind": "lesson","#, embrace: "v"))
        #expect(step.kind == .lesson)
        #expect(step.isLesson)
        #expect(step.embrace == .v)
    }

    @Test func loadBundledFindsEveryFile() throws {
        let steps = try StepLibrary.loadBundled()
        let files = try StepLibrary.bundledFileNames()
        #expect(!files.isEmpty)
        #expect(steps.count == files.count)
    }
}
