import Foundation
import Testing
@testable import DanceGuruKit

/// The DG-66 ballroom tango figures authored in `scripts/content/author_steps_ballroom.py`, checked against
/// the timing and footwork in agent-notes/ballroom-research.md (ISTD and WDSF syllabus descriptions).
/// A slow is two beats and a quick one beat.
@Suite("Ballroom tango figures")
struct BallroomFigureTests {
    static func bundled(_ id: String) throws -> Step { try GiroAxisTests.bundled(id) }

    /// Each figure's rhythm in beats, as the syllabus counts it.
    static let timing: [String: [Double]] = [
        "ballroom.tango.walks": [2, 2, 1, 1, 2, 1, 1, 2],                  // S S, link Q Q, promenade S Q Q S
        "ballroom.tango.promenade": [1, 1, 2, 1, 1, 2],                    // link Q Q, then S Q Q S
        "ballroom.tango.side.step": [1, 1, 2, 2, 1, 1, 2, 1, 1, 2],        // Q Q S, rock turn S Q Q S Q Q S
        "ballroom.tango.rock.turn": [2, 2, 1, 1, 2, 1, 1, 2],              // LF walk S, rock turn S Q Q S Q Q S
        "ballroom.tango.back.corte": [2, 1, 1, 2],                         // S Q Q S
        "ballroom.tango.pause": [2],
    ]

    @Test func everyFigureKeepsItsSyllabusRhythm() throws {
        let ids = Set(try StepLibrary.loadBundled().filter { $0.style == .ballroomTango }.map(\.id))
        #expect(ids == Set(Self.timing.keys), "ballroom figures are \(ids.sorted())")
        for (id, beats) in Self.timing {
            let step = try Self.bundled(id)
            #expect(step.movements.map(\.beats) == beats, "\(id)")
            #expect(step.dance == .ballroom && step.embrace == .close, "\(id)")
        }
    }

    /// Ballroom tango is a walking dance: every movement but the pause changes weight, so the leader goes
    /// left, right, left from the right foot, and the follower mirrors them on the other foot.
    @Test func everyStepChangesWeightAndTheFollowerMirrors() throws {
        for id in Self.timing.keys where id != "ballroom.tango.pause" {
            let step = try Self.bundled(id)
            #expect(step.start.leader.weight == .right && step.start.follower.weight == .left, "\(id)")
            for (i, m) in step.movements.enumerated() {
                #expect(m.leader.weight == (i.isMultiple(of: 2) ? .left : .right), "\(id) movement \(i)")
                #expect(m.follower.weight == m.leader.weight.other, "\(id) movement \(i)")
            }
        }
        let pause = try Self.bundled("ballroom.tango.pause")
        #expect(pause.movements.allSatisfy { $0.leader.weight == .right && $0.follower.weight == .left })
    }

    /// Closed position: the follower stands in front and a little to the leader's right, each of their feet
    /// paired with the leader's opposite foot, 0.06 m to the right and 0.32 m ahead.
    @Test func everyFigureStartsInClosedPositionOffsetToTheRight() throws {
        for id in Self.timing.keys {
            let s = try Self.bundled(id).start
            let right = s.follower.right.pos - s.leader.left.pos, left = s.follower.left.pos - s.leader.right.pos
            for d in [right, left] {
                #expect(abs(d.x - 0.06) < 1e-9 && abs(d.y - 0.32) < 1e-9, "\(id): offset \(d)")
            }
            #expect(s.follower.left.angle == 180 && s.follower.right.angle == 180, "\(id): the follower faces the leader")
        }
    }

    /// The link turns the follower to their right into promenade position (their feet a quarter turn from facing
    /// the leader), the promenade S Q travels in it, and the last Q S closes again facing the leader.
    @Test func linkOpensIntoPromenadeAndTheFigureClosesAgain() throws {
        let step = try Self.bundled("ballroom.tango.promenade")
        let feet = step.movements.map { $0.follower.placement($0.follower.weight).angle }
        #expect(feet == [180, 135, 90, 90, 180, 180], "the follower's standing foot faces \(feet)")
        #expect(step.movements.allSatisfy { $0.leader.left.angle == 0 && $0.leader.right.angle == 0 },
                "the leader's feet stay facing the line of dance")
        let side = step.movements[2].leader.left.pos - step.movements[1].leader.left.pos
        #expect(side.x < -0.15 && side.y > 0.15, "the slow travels forward and to the leader's left, the way the promenade opens, \(side)")
    }

    /// Rock turn: a quarter turn right through the rock (S Q Q), back to facing the start through the
    /// closed finish (S Q Q S). Feet turn with the leader, and the follower stays facing them.
    @Test func rockTurnGoesAQuarterRightAndBack() throws {
        for id in ["ballroom.tango.rock.turn", "ballroom.tango.side.step"] {
            let step = try Self.bundled(id)
            let leader = step.movements.map { $0.leader.placement($0.leader.weight).angle }
            #expect(leader.min() == -90 && leader.last == 0, "\(id): the leader's standing foot faces \(leader)")
            for m in step.movements {
                let f = m.follower.placement(m.follower.weight).angle, l = m.leader.placement(m.leader.weight).angle
                #expect(f - l == 180, "\(id): follower faces \(f) against leader \(l)")
            }
        }
    }

    /// Back corte: the leader walks back left, back right, and the follower walks forward, then the closed
    /// finish. It is danced here without its corner turn.
    @Test func backCorteTravelsBackForTheLeader() throws {
        let step = try Self.bundled("ballroom.tango.back.corte")
        let m = step.movements
        #expect(m[0].leader.left.pos.y < step.start.leader.left.pos.y - 0.2)
        #expect(m[1].leader.right.pos.y < m[0].leader.left.pos.y - 0.2)
        #expect(m[0].follower.right.pos.y < step.start.follower.right.pos.y - 0.2)
        #expect(step.level == .intermediate)
        #expect(m.allSatisfy { $0.leader.left.angle == 0 && $0.leader.right.angle == 0 })
    }

    /// Only the back corte is intermediate; nothing is advanced. The pause is the only filler.
    @Test func levelsMatchTheSyllabus() throws {
        for id in Self.timing.keys {
            let step = try Self.bundled(id)
            #expect(step.level == (id == "ballroom.tango.back.corte" ? .intermediate : .beginner), "\(id)")
            #expect(!step.isLesson && !step.reviewed, "\(id)")
        }
    }
}
