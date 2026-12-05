import Foundation
import Testing
@testable import DanceGuruKit

/// DG-81: a traspie touch takes part of the weight (`CouplePoseSolver.traspieShare`), then rebounds.
@Suite("Traspie partial weight")
struct TraspieWeightTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []

    /// Every touch in the library, as (step, movement index, role).
    static var touches: [(Step, Int, Role)] {
        library.flatMap { step in
            step.movements.indices.flatMap { i in
                Role.allCases.filter { CouplePoseSolver.isTraspieTouch(step, i, role: $0) }.map { (step, i, $0) }
            }
        }
    }

    /// The touches found are the milonga traspies' first quick (and the box's side touch) for both roles, the
    /// tango traspie's touch, and nothing else: no ballroom, no full weight change.
    @Test func touchesAreTheTraspies() {
        let found = Set(Self.touches.map { "\($0.0.id) \($0.1) \($0.2)" })
        print("TRASPIE-TOUCHES \(found.sorted())")
        for role in Role.allCases {
            #expect(found.contains("milonga.traspie 0 \(role)"))
            #expect(found.contains("milonga.traspie.back 0 \(role)"))
            #expect(found.contains("milonga.traspie.box 1 \(role)"))
        }
        #expect(!found.contains { $0.hasPrefix("ballroom.") })
        // A rebound itself is a full return, never a touch.
        #expect(!found.contains("milonga.traspie 1 leader") && !found.contains("milonga.traspie.back 1 leader"))
    }

    /// At the end of a touch the body stands half way between the foot it left and the touching foot, not over
    /// the touching foot; the rebound then returns it over the standing foot.
    @Test func bodyGoesHalfWayOnTheTouch() throws {
        let solver = CouplePoseSolver()
        #expect(!Self.touches.isEmpty)
        for (step, i, role) in Self.touches {
            let seq = PracticeSequence.single(step), m = step.movements[i]
            let from = i == 0 ? step.start.pose(for: role) : step.movements[i - 1].end.pose(for: role)
            let stood = from.placement(from.weight).pos, touch = m.end.pose(for: role)
            let toe = touch.placement(touch.weight).pos
            let body = try #require(solver.bodyPath(seq, beat: m.endBeat, role: role)).floor
            let share = ((body - stood) * (toe - stood)).sum() / ((toe - stood) * (toe - stood)).sum()
            // The source's "maybe 50%" (fredosaurus, at `traspieShare`), written out so a full change fails here.
            #expect(abs(share - 0.5) < 0.01, "\(step.id) \(i) \(role): share \(share)")
            let back = try #require(solver.bodyPath(seq, beat: step.movements[i + 1].endBeat, role: role)).floor
            #expect(StepValidator.distance(back, stood) < 1e-6, "\(step.id) \(i) \(role): rebound ends off the foot")
        }
    }
}
