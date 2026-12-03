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

    /// Where the body's weight is over the floor: the pelvis, plus the distance a forward lean moved it
    /// back (`Embrace.hipsBack`, DG-44). With no lean it is the pelvis itself.
    func overFeet(_ b: BodyPose) -> SIMD2<Double> {
        ground(b.pelvis + HumanRetarget.forward(yaw: b.torsoYaw) * Embrace.hipsBack(lean: b.torsoLean))
    }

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
                        let foot = world(placed.world(end.placement(end.weight).pos), .zero)
                        #expect(StepValidator.distance(overFeet(body), foot) < 0.001,
                                "\(placed.step.id) \(role) at beat \(placed.startBeat + m.endBeat)")
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 500)
    }

    @Test func feetStayOnTheirMarksAtMovementEnd() throws {
        for seq in try Self.sequences() { expectFeetOnMarks(seq) }
    }

    /// Every foot of both dancers on its authored mark, placed by the step's offset and rotation, at the
    /// end of every movement.
    func expectFeetOnMarks(_ seq: PracticeSequence) {
        for placed in seq.placed {
            for m in placed.step.movements {
                for role in Role.allCases {
                    let end = m.end.pose(for: role)
                    let body = solver.pose(sequence: seq, atBeat: placed.startBeat + m.endBeat, role: role)
                    for (foot, ankle, yaw) in [(Foot.left, body.leftFoot, body.leftFootYaw),
                                               (Foot.right, body.rightFoot, body.rightFootYaw)] {
                        let mark = end.placement(foot)
                        #expect(StepValidator.distance(ground(ankle), world(placed.world(mark.pos), .zero)) < 0.001,
                                "\(placed.step.id) \(role) \(foot)")
                        #expect(abs(ankle.y - dims.ankleHeight) < 1e-9)
                        #expect(angleGap(yaw, mark.angle + placed.rotation) < 0.01)
                    }
                }
            }
        }
    }

    /// A figure that ends a quarter turn to the left, a walk, the turn again and the walk again.
    static func turningSequence() -> PracticeSequence {
        let turn = Fixture.quarterTurnLeft(), walk = Fixture.step()
        let placed = SequenceGenerator.chain([turn, walk, turn, walk])
        return PracticeSequence(style: .tango, placed: placed,
                                durationBeats: placed.last!.startBeat + placed.last!.step.durationBeats)
    }

    @Test func turnedFiguresDanceInTheTurnedFrame() {
        let seq = Self.turningSequence()
        expectFeetOnMarks(seq)
        expectContinuous(seq)
        // The walk after the first turn starts with both dancers turned a quarter to the left: the leader
        // faces 90, and the walk forward carries the body along -x on the floor plan, which is -x in 3D too.
        let walk = seq.placed[1]
        let start = solver.pose(sequence: seq, atBeat: walk.startBeat, role: .leader)
        let end = solver.pose(sequence: seq, atBeat: walk.startBeat + walk.step.durationBeats - 1e-9, role: .leader)
        #expect(angleGap(start.torsoYaw, 90) < 0.01, "\(start.torsoYaw)")
        #expect(angleGap(solver.pose(sequence: seq, atBeat: walk.startBeat, role: .follower).torsoYaw, -90) < 0.01)
        let travel = overFeet(end) - overFeet(start)
        #expect(abs(travel.x + 0.30) < 0.001 && abs(travel.y) < 0.001, "\(travel)")
        // After two quarter turns the second walk faces the other way from the first: 180.
        let back = solver.pose(sequence: seq, atBeat: seq.placed[3].startBeat, role: .leader)
        #expect(angleGap(back.torsoYaw, 180) < 0.01, "\(back.torsoYaw)")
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
            expectContinuous(seq)
        }
        #expect(boundaries > 100)
    }

    /// No joint jumps more than 5 cm and no yaw more than 10 degrees in a hundredth of a beat.
    func expectContinuous(_ seq: PracticeSequence) {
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

    /// The body's floor point at `beat` (`overFeet`), in the solver's 3D frame (x, z).
    func floor(_ seq: PracticeSequence, _ beat: Double, _ role: Role) -> SIMD2<Double> {
        overFeet(solver.pose(sequence: seq, atBeat: beat, role: role))
    }

    /// The weighted foot at the start of a step and at the end of each movement: where the body sits.
    static func weightKeys(_ step: Step, _ role: Role) -> [SIMD2<Double>] {
        ([step.start] + step.movements.map(\.end)).map { p in
            let d = p.pose(for: role)
            return d.placement(d.weight).pos
        }
    }

    /// Where a figure walks on (two weight changes in a row, each over 10 cm, heading within 60 degrees
    /// of each other) the body keeps going through the moment the foot lands. Its speed there is at
    /// least 40 percent of the mean speed of the two steps either side. Body that stops at every
    /// movement boundary scores 0; the curve measures 0.61 at worst and 0.93 typically.
    @Test func bodyKeepsTravellingThroughAWalk() {
        let h = 0.001
        var checked = 0
        for step in Self.library {
            let seq = Self.single(step)
            for role in Role.allCases {
                let keys = Self.weightKeys(step, role)
                for i in step.movements.indices.dropLast() {
                    let a = keys[i + 1] - keys[i], c = keys[i + 2] - keys[i + 1]
                    let la = StepValidator.distance(keys[i + 1], keys[i])
                    let lc = StepValidator.distance(keys[i + 2], keys[i + 1])
                    guard la > 0.1, lc > 0.1, (a * c).sum() / (la * lc) > 0.5 else { continue }
                    let beat = step.movements[i].endBeat
                    let v = (floor(seq, beat + h, role) - floor(seq, beat - h, role)) / (2 * h)
                    let mean = 0.5 * (la / step.movements[i].beats + lc / step.movements[i + 1].beats)
                    #expect((v * v).sum().squareRoot() > 0.4 * mean, "\(step.id) \(role) stalls at beat \(beat)")
                    checked += 1
                }
            }
        }
        #expect(checked > 20, "the library needs walking figures, or a stalled walk goes unseen")
    }

    /// The body never changes speed or turn rate abruptly. At every movement boundary, and at points
    /// inside movements, the velocity just before and just after (1 ms of beat each side) differ by
    /// under 0.05 metres per beat and the torso turn rate by under 5 degrees per beat. A smooth curve
    /// differs there by about the step size times the acceleration, under 0.01 here; a corner in a
    /// typical 0.3 metre one beat step is a jump of 0.3 or more.
    @Test func bodyVelocityIsContinuous() {
        let h = 0.001
        var checked = 0
        for step in Self.library {
            let seq = Self.single(step)
            var beats = step.movements.dropLast().map(\.endBeat)
            beats += step.movements.map { $0.startBeat + 0.37 * $0.beats }
            for role in Role.allCases {
                func yaw(_ b: Double) -> Double { solver.pose(sequence: seq, atBeat: b, role: role).torsoYaw }
                for beat in beats {
                    let before = (floor(seq, beat, role) - floor(seq, beat - h, role)) / h
                    let after = (floor(seq, beat + h, role) - floor(seq, beat, role)) / h
                    let jump = after - before
                    #expect((jump * jump).sum().squareRoot() < 0.05, "\(step.id) \(role) lurches at beat \(beat)")
                    let turnBefore = CouplePoseSolver.wrap(yaw(beat) - yaw(beat - h)) / h
                    let turnAfter = CouplePoseSolver.wrap(yaw(beat + h) - yaw(beat)) / h
                    #expect(abs(turnAfter - turnBefore) < 5, "\(step.id) \(role) torso jerks at beat \(beat)")
                    checked += 1
                }
            }
        }
        #expect(checked > 100)
    }

    /// The body never swings past the foot it is stepping onto: within a movement it stays inside the
    /// box spanned by the weighted foot before and after (1 mm slack), so a smooth curve cannot buy its
    /// smoothness by overshooting.
    @Test func bodyNeverOvershootsTheWeightedFoot() {
        for step in Self.library {
            let seq = Self.single(step)
            for role in Role.allCases {
                let keys = Self.weightKeys(step, role).map { world($0, .zero) }
                for (i, m) in step.movements.enumerated() {
                    let lo = pointwiseMin(keys[i], keys[i + 1]) - 0.001, hi = pointwiseMax(keys[i], keys[i + 1]) + 0.001
                    for k in 0...20 {
                        let p = floor(seq, m.startBeat + Double(k) / 20 * m.beats, role)
                        #expect(all(p .>= lo) && all(p .<= hi), "\(step.id) \(role) overshoots in movement \(i)")
                    }
                }
            }
        }
    }

    /// The standing foot is planted: throughout a movement whose standing foot keeps its mark, that
    /// ankle stays on the mark, however the body travels over it.
    @Test func standingFootDoesNotSlide() {
        var checked = 0
        for step in Self.library {
            let seq = Self.single(step)
            for role in Role.allCases {
                var before = step.start
                for m in step.movements {
                    let from = before.pose(for: role), to = m.end.pose(for: role)
                    let foot = from.weight
                    let mark = from.placement(foot).pos
                    before = m.end
                    guard StepValidator.distance(mark, to.placement(foot).pos) < 1e-6 else { continue }
                    for k in 0...20 {
                        let body = solver.pose(sequence: seq, atBeat: m.startBeat + Double(k) / 20 * m.beats, role: role)
                        let ankle = foot == .left ? body.leftFoot : body.rightFoot
                        #expect(StepValidator.distance(ground(ankle), world(mark, .zero)) < 0.001,
                                "\(step.id) \(role) standing \(foot) slides")
                        #expect(abs(ankle.y - dims.ankleHeight) < 1e-9)
                    }
                    checked += 1
                }
            }
        }
        #expect(checked > 50)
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
    /// Lessons never reach the generated sequences the tests above use, so check the same invariants on each
    /// lesson played alone: the pelvis over the weighted foot and both feet on their marks at movement end.
    @Test func lessonsPelvisAndFeet() throws {
        let lessons = Self.library.filter(\.isLesson)
        #expect(lessons.count >= 3)
        for step in lessons {
            let seq = Self.single(step)
            for m in step.movements {
                for role in Role.allCases {
                    let end = m.end.pose(for: role)
                    let body = solver.pose(sequence: seq, atBeat: m.endBeat, role: role)
                    #expect(StepValidator.distance(overFeet(body), world(end.placement(end.weight).pos, .zero)) < 0.001,
                            "\(step.id) \(role) pelvis at beat \(m.endBeat)")
                    for (foot, ankle) in [(Foot.left, body.leftFoot), (Foot.right, body.rightFoot)] {
                        #expect(StepValidator.distance(ground(ankle), world(end.placement(foot).pos, .zero)) < 0.001,
                                "\(step.id) \(role) \(foot) foot at beat \(m.endBeat)")
                    }
                }
            }
        }
    }
}
