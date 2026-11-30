import Foundation
import Testing
@testable import DanceGuruKit

@Suite("Couple pose solver")
struct CouplePoseSolverTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []
    let solver = CouplePoseSolver()
    var dims: BodyDimensions { solver.dimensions }

    /// A sequence holding one step at the origin.
    static func single(_ step: Step) -> PracticeSequence {
        PracticeSequence(style: step.style, placed: [PlacedStep(step: step, startBeat: 0, offset: .zero)],
                         durationBeats: step.durationBeats)
    }

    /// Generated sequences covering every style, both levels and several seeds.
    static func sequences() throws -> [PracticeSequence] {
        var out: [PracticeSequence] = []
        for style in Style.allCases {
            for level in [Level.beginner, .intermediate] {
                for seed in UInt64(0)..<6 {
                    out.append(try SequenceGenerator.generate(
                        SequenceRequest(style: style, level: level, phrases: 2, seed: seed), library: library))
                }
            }
        }
        return out
    }

    /// Floor point in the couple frame to the 3D frame the solver uses (y up, floor y maps to -z).
    func world(_ p: SIMD2<Double>, _ offset: SIMD2<Double>) -> SIMD2<Double> {
        SIMD2(p.x + offset.x, -(p.y + offset.y))
    }

    func ground(_ v: SIMD3<Double>) -> SIMD2<Double> { SIMD2(v.x, v.z) }

    func length(_ v: SIMD3<Double>) -> Double { (v * v).sum().squareRoot() }

    func angleGap(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    @Test func pelvisOverWeightedFootAtMovementEnd() throws {
        var checked = 0
        for seq in try Self.sequences() {
            for placed in seq.placed {
                for m in placed.step.movements {
                    for role in Role.allCases {
                        let end = m.end.pose(for: role)
                        let body = solver.pose(sequence: seq, atBeat: placed.startBeat + m.endBeat, role: role)
                        let foot = world(end.placement(end.weight).pos, placed.offset)
                        #expect(StepValidator.distance(ground(body.pelvis), foot) < 0.001,
                                "\(placed.step.id) \(role) at beat \(placed.startBeat + m.endBeat)")
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 500)
    }

    @Test func feetStayOnTheirMarksAtMovementEnd() throws {
        for seq in try Self.sequences() {
            for placed in seq.placed {
                for m in placed.step.movements {
                    for role in Role.allCases {
                        let end = m.end.pose(for: role)
                        let body = solver.pose(sequence: seq, atBeat: placed.startBeat + m.endBeat, role: role)
                        for (foot, ankle, yaw) in [(Foot.left, body.leftFoot, body.leftFootYaw),
                                                   (Foot.right, body.rightFoot, body.rightFootYaw)] {
                            let mark = end.placement(foot)
                            #expect(StepValidator.distance(ground(ankle), world(mark.pos, placed.offset)) < 0.001,
                                    "\(placed.step.id) \(role) \(foot)")
                            #expect(abs(ankle.y - dims.ankleHeight) < 1e-9)
                            #expect(angleGap(yaw, mark.angle) < 0.01)
                        }
                    }
                }
            }
        }
    }

    @Test func movingFootLiftsMidway() {
        // Fixture: in the first beat the leader steps the right foot forward and the follower the left back.
        let seq = Self.single(Fixture.step())
        let leader = solver.pose(sequence: seq, atBeat: 0.5, role: .leader)
        #expect(abs(leader.rightFoot.y - (dims.ankleHeight + dims.footLift)) < 1e-9)
        #expect(abs(leader.leftFoot.y - dims.ankleHeight) < 1e-9)
        let follower = solver.pose(sequence: seq, atBeat: 0.5, role: .follower)
        #expect(abs(follower.leftFoot.y - (dims.ankleHeight + dims.footLift)) < 1e-9)
        #expect(abs(follower.rightFoot.y - dims.ankleHeight) < 1e-9)
    }

    @Test func collectsAtFortyPercent() {
        var checked = 0
        for step in Self.library {
            let seq = Self.single(step)
            var before = step.start
            for m in step.movements {
                for role in Role.allCases {
                    let from = before.pose(for: role), to = m.end.pose(for: role)
                    let moving = from.weight.other
                    let travel = StepValidator.distance(from.placement(moving).pos, to.placement(moving).pos)
                    guard travel > 0.2 else { continue }
                    let body = solver.pose(sequence: seq, atBeat: m.startBeat + 0.4 * m.beats, role: role)
                    let (free, standing) = moving == .left ? (body.leftFoot, body.rightFoot) : (body.rightFoot, body.leftFoot)
                    #expect(length(free - standing) < 0.15, "\(step.id) \(role) travel \(travel)")
                    checked += 1
                }
                before = m.end
            }
        }
        #expect(checked > 20)
    }

    @Test func kneeLengthsPreserved() throws {
        for seq in try Self.sequences().prefix(12) {
            var beat = 0.0
            while beat <= seq.durationBeats {
                for role in Role.allCases {
                    let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                    for (hip, knee, ankle, yaw) in [(b.leftHip, b.leftKnee, b.leftFoot, b.leftFootYaw),
                                                    (b.rightHip, b.rightKnee, b.rightFoot, b.rightFootYaw)] {
                        #expect(abs(length(knee - hip) - dims.thigh) < 0.001)
                        #expect(abs(length(ankle - knee) - dims.shin) < 0.001)
                        // Knees bend forward, the way the foot points: measured off the hip to ankle line.
                        let toes = SIMD3(-sin(yaw * .pi / 180), 0, -cos(yaw * .pi / 180))
                        let axis = (ankle - hip) / length(ankle - hip)
                        let bend = knee - (hip + axis * ((knee - hip) * axis).sum())
                        #expect((bend * toes).sum() > 0.001, "knee bends backward at beat \(beat)")
                    }
                    #expect(b.pelvis.y <= dims.pelvisHeight + 1e-9 && b.pelvis.y > 0.6)
                }
                beat += 0.05
            }
        }
    }

    @Test func continuousAcrossStepBoundaries() throws {
        var boundaries = 0
        for seq in try Self.sequences() {
            boundaries += seq.placed.count - 1
            for role in Role.allCases {
                var prev = solver.pose(sequence: seq, atBeat: 0, role: role)
                var beat = 0.01
                while beat <= seq.durationBeats {
                    let next = solver.pose(sequence: seq, atBeat: beat, role: role)
                    let pairs = [(prev.pelvis, next.pelvis), (prev.leftFoot, next.leftFoot),
                                 (prev.rightFoot, next.rightFoot), (prev.leftKnee, next.leftKnee),
                                 (prev.rightKnee, next.rightKnee)]
                    for (a, b) in pairs {
                        #expect(length(b - a) < 0.05, "\(role) jumps at beat \(beat)")
                    }
                    #expect(angleGap(prev.torsoYaw, next.torsoYaw) < 10, "\(role) torso jumps at beat \(beat)")
                    #expect(angleGap(prev.leftFootYaw, next.leftFootYaw) < 10)
                    #expect(angleGap(prev.rightFootYaw, next.rightFootYaw) < 10)
                    prev = next
                    beat += 0.01
                }
            }
        }
        #expect(boundaries > 100)
    }

    @Test func beatOutsideSequenceIsClamped() {
        // The fixture moves a foot in its first and last movement, so running past either end would show.
        let seq = Self.single(Fixture.step())
        for role in Role.allCases {
            #expect(solver.pose(sequence: seq, atBeat: -0.3, role: role) == solver.pose(sequence: seq, atBeat: 0, role: role))
            #expect(solver.pose(sequence: seq, atBeat: seq.durationBeats + 0.3, role: role)
                    == solver.pose(sequence: seq, atBeat: seq.durationBeats, role: role))
        }
    }

    @Test func emptySequenceStandsFacingPartner() {
        let empty = PracticeSequence(style: .tango, placed: [], durationBeats: 0)
        let leader = solver.pose(sequence: empty, atBeat: 1, role: .leader)
        let follower = solver.pose(sequence: empty, atBeat: 1, role: .follower)
        #expect(abs(leader.pelvis.y - dims.pelvisHeight) < 1e-9)
        #expect(angleGap(leader.torsoYaw, 0) < 1e-9 && angleGap(follower.torsoYaw, 180) < 1e-9)
        #expect(follower.pelvis.z < leader.pelvis.z, "follower should stand in front of the leader")
    }
}
