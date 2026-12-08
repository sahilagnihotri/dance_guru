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
                for (i, m) in placed.step.movements.enumerated() {
                    for role in Role.allCases {
                        // A traspie touch takes only part of the weight (DG-81, TraspieWeightTests).
                        if CouplePoseSolver.isTraspieTouch(placed.step, i, role: role) { continue }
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
        let step = Fixture.step()
        let seq = Self.single(step)
        let lift = StyleAction.of(step.style).footLift ?? dims.footLift
        let leader = solver.pose(sequence: seq, atBeat: 0.5, role: .leader)
        #expect(abs(leader.rightFoot.y - (dims.ankleHeight + lift)) < 1e-9)
        #expect(abs(leader.leftFoot.y - dims.ankleHeight) < 1e-9)
        let follower = solver.pose(sequence: seq, atBeat: 0.5, role: .follower)
        #expect(abs(follower.leftFoot.y - (dims.ankleHeight + lift)) < 1e-9)
        #expect(abs(follower.rightFoot.y - dims.ankleHeight) < 1e-9)
    }

    /// The free foot comes in beside the standing foot on its way: somewhere in the movement the two feet
    /// are closer than 0.15 m, however far the foot travels.
    @Test func freeFootComesInBesideTheStandingFoot() {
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
                    let closest = (0...100).map { k -> Double in
                        let body = solver.pose(sequence: seq, atBeat: m.startBeat + Double(k) / 100 * m.beats, role: role)
                        return moving == .left ? length(body.leftFoot - body.rightFoot)
                                               : length(body.rightFoot - body.leftFoot)
                    }.min()!
                    #expect(closest < 0.15, "\(step.id) \(role) travel \(travel), closest \(closest)")
                    checked += 1
                }
                before = m.end
            }
        }
        #expect(checked > 20)
    }

    /// A free foot swinging straight past its standing foot 3 cm to the side would pass its middle line inside
    /// the standing foot; the solver moves it aside just enough while it passes and puts it back by both marks,
    /// so no mark moves (DG-138). Taken through `solve`, so it fails if the solver stops moving the foot aside,
    /// not only if `besidePlan` does (DG-145).
    @Test func freeFootMovesAsideOnlyBetweenItsMarks() {
        // Her left stands at the origin facing +y; her right swings from 0.3 m behind it to 0.3 m ahead, on a
        // straight track 3 cm to its right, with no collect point.
        let standing = FootPlacement(pos: SIMD2(0, 0), angle: 0)
        let from = DancerPose(left: standing, right: FootPlacement(pos: SIMD2(0.03, -0.3), angle: 0),
                              weight: .left, torso: 0, pivot: 0)
        let to = DancerPose(left: standing, right: FootPlacement(pos: SIMD2(0.03, 0.3), angle: 0),
                            weight: .right, torso: 0, pivot: 0)
        func floor(_ v: SIMD3<Double>) -> SIMD2<Double> { SIMD2(v.x, -v.z) }
        func at(_ t: Double) -> BodyPose { solver.solve(from: from, to: to, t: t, offset: .zero, collect: false) }
        #expect(StepValidator.distance(floor(at(0).rightFoot), SIMD2(0.03, -0.3)) < 1e-9)
        #expect(StepValidator.distance(floor(at(1).rightFoot), SIMD2(0.03, 0.3)) < 1e-9)
        var widest = 0.0, narrowest = Double.infinity
        for k in 0...100 {
            let p = at(Double(k) / 100), right = floor(p.rightFoot), left = floor(p.leftFoot)
            widest = max(widest, right.x - 0.03)
            if abs(right.y - left.y) < 0.2 {
                narrowest = min(narrowest, CouplePoseSolver.footGapBetween(right, p.rightFootYaw, left, p.leftFootYaw))
            }
        }
        print("MOVE-ASIDE fixture: widest \(widest) m beyond its track, narrowest centreline gap \(narrowest) m")
        // Taking the ankle round the standing ankle alone puts it 3 cm beyond its track (`ankleGap`), and the
        // heel and toe still pass 3 cm apart; moved aside, it goes more than a centimetre further, and never
        // through the standing foot.
        #expect(widest > 0.04, "moved \(widest) m aside")
        #expect(narrowest >= 0.045, "free foot \(narrowest) m from the standing foot")
    }

    /// The most the move aside may add to the free foot's floor plane acceleration, metres per (0.01 beat)^2.
    /// Measured on 2026-12-04 (agent-notes/solver-r7.md): the eased profile peaks at 3.96 mm (rock turn
    /// leader, movement 1, whose foot must be 3 cm aside within its first 5 cm of travel), and under 2.3 mm in
    /// every other movement; the 06da62d profile, a rate limited tent over an unlimited floor, reached 5.97 mm
    /// with a 0 to 6 mm sideways jump in one 0.01 beat. 4.5 mm is unsourced: above the eased peak, under the
    /// old profile's.
    static let asideAccelerationMost = 0.0045

    /// The fastest the move aside may set off from nothing, or come back to nothing, as a share of its own
    /// fastest speed in that movement (DG-152). An eased move starts and ends at rest, so just after it sets
    /// off its speed is near zero; a move that ramps aside at a steady rate is already at full speed there,
    /// a share of about 1. Measured on 2026-12-04 (agent-notes/solver-r8.md): eased worst 0.0001, a linear
    /// ramp 1.03, the 06da62d profile 1.87. 0.1 is unsourced, well apart from both.
    static let asideOnsetSpeedMost = 0.1

    /// DG-144: the free foot eases aside and back while it passes its standing foot, with no jump in its
    /// speed. Over every movement of every bundled step, both roles, every 0.01 beat, the move aside is
    /// nothing on both marks and its second difference stays under `asideAccelerationMost`. DG-152: a steady
    /// ramp keeps its second difference low too, so the speed where the move sets off and where it comes
    /// back is also looked at, every 0.0001 beat across the 0.01 beat frame where it starts or stops, and
    /// held under `asideOnsetSpeedMost` of the move's fastest speed.
    /// How far a move aside counts as nothing: a plan whose ease back ends on the mark itself leaves 1e-26 m a
    /// billionth of a beat before it (DG-171), which is not a move.
    static let asideNothing = 1e-9

    /// One movement's move aside, sampled every 0.01 beat (`moveAsideEasesInAndOut`): the largest move on either
    /// mark, whether it moves aside at all, its worst second difference and where, and the worst speed share where
    /// the move sets off or comes back and where.
    struct AsideProfile {
        var onMark = 0.0, moved = false, acc = 0.0, accAt = "", onset = 0.0, onsetAt = ""
    }

    static func asideProfile(_ solver: CouplePoseSolver, _ seq: PracticeSequence, _ m: Movement, _ role: Role,
                             key: String) -> AsideProfile? {
        let n = Int((m.beats / 0.01).rounded())
        guard n >= 2 else { return nil }
        func aside(_ beat: Double) -> SIMD2<Double> {
            solver.posed(sequence: seq, atBeat: m.startBeat + min(beat, m.beats * (1 - 1e-9)), role: role).aside
        }
        func moves(_ a: SIMD2<Double>) -> Bool { (a * a).sum().squareRoot() > asideNothing }
        var out = AsideProfile()
        let asides = (0...n).map { aside(Double($0) * 0.01) }
        out.onMark = max((asides[0] * asides[0]).sum(), (asides[n] * asides[n]).sum()).squareRoot()
        for k in 1..<n {
            let a = asides[k + 1] - 2 * asides[k] + asides[k - 1]
            let acc = (a * a).sum().squareRoot()
            if acc > out.acc { out.acc = acc; out.accAt = "\(key) beat \(String(format: "%.2f", m.startBeat + Double(k) * 0.01))" }
        }
        guard let first = asides.firstIndex(where: moves), let last = asides.lastIndex(where: moves) else { return out }
        out.moved = true
        // Metres per beat.
        let fastest = zip(asides, asides.dropFirst()).map { StepValidator.distance($0, $1) / 0.01 }.max()!
        // Across the frame where the move sets off, and the frame where it comes back (read backwards), the speed
        // over the first few 0.0001 beat slices after it leaves nothing. A move already under way on the frame's
        // first slice has no onset inside it to measure (DG-171: reading the slice before it crashed the run).
        let fine = 100
        for (from, sign, end) in [(Double(first - 1) * 0.01, 1.0, "sets off"), (Double(last + 1) * 0.01, -1.0, "comes back")] {
            let slices = (0...fine).map { aside(from + sign * Double($0) * 0.01 / Double(fine)) }
            guard let j = slices.firstIndex(where: moves), j > 0 else { continue }
            let speed = (j..<min(j + 3, fine + 1)).map { StepValidator.distance(slices[$0], slices[$0 - 1]) / (0.01 / Double(fine)) }.max()!
            let share = speed / fastest
            if share > out.onset {
                out.onset = share
                out.onsetAt = "\(key) \(end) near beat \(String(format: "%.4f", m.startBeat + from + sign * Double(j) * 0.01 / Double(fine)))"
            }
        }
        return out
    }

    @Test func moveAsideEasesInAndOut() {
        var moved = Set<String>(), routed = Set<String>(), worst = (acc: 0.0, at: ""), worstOnset = (share: 0.0, at: "")
        for step in Self.library.sorted(by: { $0.id < $1.id }) {
            let seq = Self.single(step)
            for role in Role.allCases {
                for (i, m) in step.movements.enumerated() {
                    let key = "\(step.id) \(role) \(i)"
                    guard let p = Self.asideProfile(solver, seq, m, role, key: key) else { continue }
                    if solver.posed(sequence: seq, atBeat: m.startBeat + m.beats / 2, role: role).routed { routed.insert(key) }
                    #expect(p.onMark <= Self.asideNothing, "\(key) is moved aside \(p.onMark) m on a mark")
                    if p.acc > worst.acc { worst = (p.acc, p.accAt) }
                    if p.moved { moved.insert(key) }
                    if p.onset > worstOnset.share { worstOnset = (p.onset, p.onsetAt) }
                }
            }
        }
        let beside = moved.union(routed)
        print("ASIDE-BESIDE \(beside.count) movements pass beside: \(moved.count) moved aside, \(routed.count) routed, \(moved.intersection(routed).count) both")
        print("ASIDE-ACCELERATION \(moved.count) movements moved aside, worst \(String(format: "%.3f", worst.acc * 1000)) mm at \(worst.at)")
        print("ASIDE-ONSET worst speed share \(String(format: "%.4f", worstOnset.share)) at \(worstOnset.at)")
        // DG-164: a movement near the line between the two may pass beside by the move aside at one
        // `FootPath.restFloor` and by its `BesideRoute` at another (tango.media.luna leader 0 to 2 at 0.25,
        // ballroom.tango.rock.turn leader 2 at 0.35), so the two are counted together. 59 on 2026-12-05 at every
        // floor tried (0.15, 0.25, 0.35; agent-notes/solver-r12.md). 58 (59 until round 14: ochos.forward follower 0
        // now routes, sanguchito leader 8 no longer passes near).
        #expect(beside.count >= 58, "\(beside.count) movements pass beside the standing foot, by a move aside or a route")
        #expect(worst.acc <= Self.asideAccelerationMost,
                "the move aside adds \(String(format: "%.2f", worst.acc * 1000)) mm per (0.01 beat)^2 at \(worst.at)")
        #expect(worstOnset.share <= Self.asideOnsetSpeedMost,
                "the move aside \(worstOnset.at) at \(String(format: "%.3f", worstOnset.share)) of its fastest speed")
    }

    /// DG-171: content-r12's probe of tango.sanguchito with the follower's left mark at (0.011, 0.421) (its first
    /// two movements, the rest of the figure as bundled then) moves her right foot aside with an ease that ends on
    /// its mark. The aside a hair before the mark was 1e-26 m, not zero, so the "comes back" frame found the move
    /// already under way on its first slice and read the slice before it: the run died with "Index out of range".
    /// The profile must read it as no move on the mark and measure no onset there.
    @Test func moveAsideEndingOnItsMarkIsNotACrash() throws {
        var step = try #require(Self.library.first { $0.id == "tango.sanguchito" })
        step.movements = Array(step.movements.prefix(2))
        step.movements[0].follower.left.pos = SIMD2(0.011, 0.421)
        step.movements[1].follower.left.pos = SIMD2(0.011, 0.421)
        step.movements[1].follower.right.pos = SIMD2(-0.289, 0.421)
        // Her feet at the angles they had then, 270 (round 14's T5 turned the bundled ones to 248.8). Her standing right
        // on movement 0 is pinned to 225, the pre-T10 probe's angle (T10 stands the bundled feet apart at 180).
        step.movements[0].follower.left.angle = 270
        step.movements[0].follower.right.angle = 225
        step.movements[1].follower.left.angle = 270
        step.movements[1].follower.right.angle = 270
        let seq = Self.single(step)
        let p = try #require(Self.asideProfile(solver, seq, step.movements[1], .follower, key: "probe follower 1"))
        print("ASIDE-PROBE moved \(p.moved), on a mark \(p.onMark) m, onset \(p.onset) \(p.onsetAt)")
        #expect(p.moved, "the probe's follower 1 is moved aside")
        #expect(p.onMark <= Self.asideNothing)
        #expect(p.onset <= Self.asideOnsetSpeedMost)
    }

    /// DG-149: the leader's first rock turn step must move aside within its first centimetre of travel (his
    /// free toe starts 5 cm behind his standing heel on the same track). Eased on the foot's travel, that move
    /// jerked the whole foot at 3.90 mm per (0.01 beat)^2; eased on its clock it is 0.94
    /// (agent-notes/solver-r9.md). The bound 1.5 mm is unsourced, between the two. The ruling that lets this
    /// movement take the clock ease is in agent-notes/research-ballroom.md.
    @Test func rockTurnFirstStepMovesAsideSmoothly() throws {
        let step = try #require(Self.library.first { $0.id == "ballroom.tango.rock.turn" })
        let m = step.movements[1]
        let seq = Self.single(step)
        let n = Int((m.beats / 0.01).rounded())
        let points = (0...n).map { k -> [SIMD2<Double>] in
            let p = solver.posed(sequence: seq, atBeat: m.startBeat + min(Double(k) * 0.01, m.beats * (1 - 1e-6)), role: .leader)
            return [SIMD2(p.pose.leftFoot.x, p.pose.leftFoot.z), SIMD2(p.pose.rightFoot.x, p.pose.rightFoot.z)]
        }
        var worst = 0.0, aside = 0.0
        for k in 1..<n {
            for f in 0..<2 {
                let a = points[k + 1][f] - 2 * points[k][f] + points[k - 1][f]
                worst = max(worst, (a * a).sum().squareRoot())
            }
        }
        for k in 0...n {
            let p = solver.posed(sequence: seq, atBeat: m.startBeat + min(Double(k) * 0.01, m.beats * (1 - 1e-6)), role: .leader)
            aside = max(aside, (p.aside * p.aside).sum().squareRoot())
        }
        print("ROCK-TURN-1 leader foot acceleration \(String(format: "%.3f", worst * 1000)) mm, aside \(String(format: "%.1f", aside * 1000)) mm")
        #expect(aside > 0.02, "the step still moves aside to pass his standing foot")
        #expect(worst <= 0.0015, "his free foot jerks aside at \(String(format: "%.2f", worst * 1000)) mm per (0.01 beat)^2")
    }

    /// DG-156: the solver skips the move aside when the free foot goes round the standing ankle the way the
    /// standing foot's side chooses (`aroundUsingSide` reports `usesSide`), and so leaves the standing foot's
    /// turn out of the kept plan's key. That is only no loss if `besidePlan` would find no plan there anyway:
    /// the way round crosses the ankle ring nearly through its middle and passes within about 1 cm of the
    /// standing foot's line, more than `besideMost` can clear. The swings here are the case that matters: a step
    /// along the standing foot's line (within 30 degrees), from 0.30 to 0.45 m behind its ankle to as far ahead,
    /// up to 5 cm to one side, both feet nearly parallel, so both marks are clear of the standing foot and only
    /// the pass is not. Every one that goes round by the side gets no plan from `besidePlan`.
    @Test func goingRoundTheAnkleTakesNoMoveAside() {
        var rng = SplitMix64(seed: 156)
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        var round = 0, planned = 0
        for _ in 0..<4000 {
            let centre = SIMD2(r(-0.02, 0.02), r(-0.02, 0.02)), standYaw = r(-180, 180)
            // Forward on the floor plan for a yaw is (-sin, cos); `right` is (cos, sin).
            let heading = (standYaw + r(-30, 30)) * .pi / 180
            let dir = SIMD2(-sin(heading), cos(heading)), across = SIMD2(cos(heading), sin(heading))
            let off = r(-0.05, 0.05)
            let a = centre - dir * r(0.30, 0.45) + across * off, b = centre + dir * r(0.30, 0.45) + across * off
            let fromYaw = standYaw + r(-15, 15), toYaw = standYaw + r(-15, 15)
            let side: Double = r(0, 1) < 0.5 ? 1 : -1
            let path = FootPath(start: a, collect: nil, via: [], end: b)
            let (passing, usesSide) = CouplePoseSolver.aroundUsingSide(centre, side: CouplePoseSolver.right(standYaw) * side,
                                                                       path: path.position)
            guard usesSide else { continue }
            round += 1
            let plan = CouplePoseSolver.besidePlan(natural: side, stand: { _ in (centre, standYaw) },
                                                   free: { u in (passing(u), CouplePoseSolver.lerp(fromYaw, toYaw, CouplePoseSolver.smoothstep(u))) })
            if plan != .none { planned += 1 }
        }
        print("ROUND-THE-ANKLE \(round) swings go round by the side, \(planned) with a move aside plan")
        #expect(round > 100)
        #expect(planned == 0, "\(planned) swings that go round the ankle would move aside, so the plan needs the standing foot's turn")
    }

    /// DG-153: the solver keeps each movement's move aside plan (DG-146), keyed by what the plan reads. A
    /// movement solved right after another that differs from it in one of those inputs alone must get its own
    /// plan, the same move aside as when it is solved with nothing kept. Each pair starts from the
    /// `freeFootMovesAsideOnlyBetweenItsMarks` swing and changes one input; the pair is only a check if the two
    /// plans differ when worked out fresh, which the test also asks.
    @Test func keptMoveAsidePlanBelongsToItsOwnMovement() {
        struct Movement {
            var standFrom = FootPlacement(pos: SIMD2(0, 0), angle: 0), standTo = FootPlacement(pos: SIMD2(0, 0), angle: 0)
            var moveFrom = FootPlacement(pos: SIMD2(0.03, -0.3), angle: 0), moveTo = FootPlacement(pos: SIMD2(0.03, 0.3), angle: 0)
            var via: [SIMD2<Double>] = [], collect = false, style: Style? = nil, collectGap = BodyDimensions.default.collectGap
            func aside(_ t: Double) -> SIMD2<Double> {
                let from = DancerPose(left: standFrom, right: moveFrom, weight: .left, torso: 0, pivot: 0)
                let to = DancerPose(left: standTo, right: moveTo, weight: .right, torso: 0, pivot: 0)
                return CouplePoseSolver(dimensions: BodyDimensions(collectGap: collectGap))
                    .solved(from: from, to: to, t: t, offset: .zero, via: via, collect: collect, style: style).aside
            }
        }
        let base = Movement()
        var turning = base
        turning.standTo.angle = 20
        func with(_ m: Movement, _ change: (inout Movement) -> Void) -> Movement { var m = m; change(&m); return m }
        let pairs: [(String, Movement, Movement)] = [
            ("via", base, with(base) { $0.via = [SIMD2(0.05, 0)] }),
            ("collect", base, with(base) { $0.collect = true }),
            ("collect gap", with(base) { $0.collect = true }, with(base) { $0.collect = true; $0.collectGap = 0.04 }),
            ("start mark", base, with(base) { $0.moveFrom.pos.x = 0.02 }),
            ("start turn", base, with(base) { $0.moveFrom.angle = 10 }),
            ("start step length", base, with(base) { $0.moveFrom.pos.y = -0.36 }),
            ("end mark", base, with(base) { $0.moveTo.pos.x = 0.02 }),
            ("end step length", base, with(base) { $0.moveTo.pos.y = 0.36 }),
            ("standing foot's start place across", base, with(base) { $0.standFrom.pos.x = -0.01 }),
            ("standing foot's start place along", base, with(base) { $0.standFrom.pos.y = 0.02 }),
            ("end turn", base, with(base) { $0.moveTo.angle = -10 }),
            ("standing foot's place", base, with(base) { $0.standFrom.pos.x = -0.01; $0.standTo.pos.x = -0.01 }),
            ("standing foot's start turn", turning, with(turning) { $0.standFrom.angle = 10 }),
            ("standing foot's end turn", base, turning),
            ("pivot timing", turning, with(turning) { $0.style = .tango }),
            ("foot clock", turning, with(turning) { $0.style = .ballroomTango }),
        ]
        let ts = (1..<40).map { Double($0) / 40 }
        func forget() { CouplePoseSolver.besidePlans.withLock { $0.removeAll() } }
        for (name, a, b) in pairs {
            for (first, second) in [(a, b), (b, a)] {
                forget()
                let fresh = ts.map { second.aside($0) }
                forget()
                let freshFirst = ts.map { first.aside($0) }
                #expect(fresh != freshFirst, "\(name): the pair gives the same move aside, so it checks nothing")
                // Solved straight after the other movement, at each moment, so that movement's plan is kept.
                let after = ts.map { t -> SIMD2<Double> in _ = first.aside(t); return second.aside(t) }
                let off = zip(fresh, after).map { StepValidator.distance($0, $1) }.max()!
                #expect(off < 1e-12, "\(name): solved after a movement that differs only there, the move aside is \(off) m off")
            }
        }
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
        // Standing tall, less at most the quarter of `heightEase` the rounded height limit takes off a leg that
        // only just reaches (DG-41): over its left foot the leader's left leg reaches 4.5 mm over pelvisHeight.
        #expect(leader.pelvis.y <= dims.pelvisHeight + 1e-12)
        #expect(leader.pelvis.y >= dims.pelvisHeight - CouplePoseSolver.heightEase / 4, "\(leader.pelvis.y)")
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

    // MARK: Foot paths and via points (DG-96)

    /// The foot brushes through the collect point (DG-108 rank 1): the path starts where the foot is, ends
    /// on the mark, comes within 2 mm of the collect point, and where it turns there by less than 150 degrees
    /// it is still moving at speed. The old path drew in to the collect point, stopped, and set out again.
    ///
    /// DG-139: where the mark lies back along the way the foot came in, so the path turns through 179 degrees
    /// or more at the collect point, the foot slows right down there instead of reversing at speed, and where
    /// it turns exactly straight back it comes to rest, as a real foot does (`FootPath.turnBackFloor`). Between
    /// 150 and 179 degrees it slows with the turn, and only the pass is checked. Speed is measured along the
    /// curve in 40 pieces over 0.004 of the movement either side of the collect point, as a share of the mean
    /// speed over the whole path. Both bounds are measures with room (agent-notes/path-r10.md): with
    /// `FootPath.restFloor` 0.35 (DG-161) the slowest brush is 0.408, the fastest hairpin 0.172 (0.289 at 0.25);
    /// with the hairpin floor of its own (`FootPath.turnBackFloor`, DG-161, 0e43604) the fastest hairpin is 0.0349,
    /// so its bound is 0.05; before DG-139 hairpins passed at 0.72 to 1.5 (1.497 at most here). 150 and 179 degrees are unsourced. Sixteen seeds, so the hairpins are always among the
    /// paths checked.
    @Test func footPathBrushesThroughTheCollectPoint() {
        var checked = 0, hairpins = 0, slowestBrush = Double.infinity, fastestHairpin = 0.0
        for seed in UInt64(1)...16 {
            var rng = SplitMix64(seed: seed)
            func r() -> Double { Double.random(in: -0.5...0.5, using: &rng) }
            for _ in 0..<200 {
                let a = SIMD2(r(), r()), c = SIMD2(r(), r()), b = SIMD2(r(), r())
                guard StepValidator.distance(a, c) > 0.05, StepValidator.distance(c, b) > 0.05 else { continue }
                let path = FootPath(start: a, collect: c, via: [], end: b)
                #expect(StepValidator.distance(path.position(0), a) < 1e-9)
                #expect(StepValidator.distance(path.position(1), b) < 1e-9)
                let n = 1000
                let k = (0...n).min { StepValidator.distance(path.position(Double($0) / Double(n)), c)
                    < StepValidator.distance(path.position(Double($1) / Double(n)), c) }!
                #expect(StepValidator.distance(path.position(Double(k) / Double(n)), c) < 0.002)
                let t = Double(k) / Double(n), dt = 0.002
                let into = c - a, out = b - c
                let turn = acos(min(max((into * out).sum() / (into * into).sum().squareRoot() / (out * out).sum().squareRoot(), -1), 1))
                let pieces = 40
                let speed = (0..<pieces).map { j in
                    StepValidator.distance(path.position(t - dt + 2 * dt * Double(j + 1) / Double(pieces)),
                                           path.position(t - dt + 2 * dt * Double(j) / Double(pieces)))
                }.reduce(0, +) / (path.length * 2 * dt)
                let degrees = turn * 180 / .pi
                if degrees < 150 {
                    slowestBrush = min(slowestBrush, speed)
                    #expect(speed > 0.4, "stops at the collect point (seed \(seed), turn \(String(format: "%.1f", degrees)) degrees)")
                } else if degrees >= 179 {
                    hairpins += 1
                    fastestHairpin = max(fastestHairpin, speed)
                    #expect(speed < 0.05, "turns back at speed (seed \(seed), turn \(String(format: "%.1f", degrees)) degrees, speed \(String(format: "%.3f", speed)))")
                }
                checked += 1
            }
        }
        print("COLLECT-PATH checked \(checked), hairpins \(hairpins), slowest brush \(String(format: "%.3f", slowestBrush)), fastest hairpin \(String(format: "%.4f", fastestHairpin))")
        #expect(checked > 2000)
        #expect(hairpins > 0, "the seeds include a hairpin, so its measure is exercised")
    }

    /// Closest the sampled path comes to `p`.
    static func nearest(_ path: (Double) -> SIMD2<Double>, _ p: SIMD2<Double>) -> Double {
        (0...1000).map { StepValidator.distance(path(Double($0) / 1000), p) }.min() ?? .infinity
    }

    /// The curve passes through every via point in order, starts where the foot is and lands on the mark,
    /// with or without the collect point first; a foot that ends where it began traces its via points and
    /// comes back.
    @Test func footPathPassesItsViaPointsInOrder() {
        let a = SIMD2(0.0, 0.0), c = SIMD2(0.1, 0.05), b = SIMD2(0.0, 0.4)
        let via = [SIMD2(0.2, 0.15), SIMD2(0.15, 0.3)]
        for collect in [c, nil] as [SIMD2<Double>?] {
            let path = FootPath(start: a, collect: collect, via: via, end: b)
            #expect(StepValidator.distance(path.position(0), a) < 1e-9)
            #expect(StepValidator.distance(path.position(1), b) < 1e-9)
            // In order: the first via point is passed before the second.
            func when(_ p: SIMD2<Double>) -> Int {
                (0...1000).min { StepValidator.distance(path.position(Double($0) / 1000), p)
                    < StepValidator.distance(path.position(Double($1) / 1000), p) }!
            }
            for v in via { #expect(Self.nearest(path.position, v) < 0.002, "collect \(String(describing: collect))") }
            #expect(when(via[0]) < when(via[1]))
            if collect != nil { #expect(Self.nearest(path.position, c) < 0.002) }
        }
        let rondo = FootPath(start: a, collect: nil, via: [SIMD2(0.2, 0.2)], end: a)
        #expect(Self.nearest(rondo.position, SIMD2(0.2, 0.2)) < 0.002)
        #expect(StepValidator.distance(rondo.position(1), a) < 1e-9)
        // Without the collect point and via points the foot goes straight to its mark.
        let straight = FootPath(start: a, collect: nil, via: [], end: b)
        for k in 0...100 { #expect(abs(straight.position(Double(k) / 100).x) < 1e-12) }
    }

    /// A movement's via points reach the solver: the moving ankle passes within a centimetre of each, in
    /// the step's frame turned and offset like its marks, and still lands on its mark. Without them it
    /// never comes near.
    @Test func solverFootFollowsAuthoredViaPoints() throws {
        var step = try #require(Self.library.first { $0.id == "tango.basic8" })
        var before = step.start
        let index = try #require(step.movements.indices.first { i in
            defer { before = step.movements[i].end }
            let from = before.leader, to = step.movements[i].leader
            let moving = from.weight.other
            return StepValidator.distance(from.placement(moving).pos, to.placement(moving).pos) > 0.2
        })
        let m = step.movements[index]
        let from = index == 0 ? step.start.leader : step.movements[index - 1].leader
        let moving = from.weight.other
        let start = from.placement(moving).pos, end = m.leader.placement(moving).pos
        // A point a hand's width off the straight line, two thirds of the way.
        let along = end - start
        let side = SIMD2(-along.y, along.x) / (along * along).sum().squareRoot()
        let point = start + along * (2.0 / 3) + side * 0.1
        let placed = { (s: Step) in
            PracticeSequence(style: s.style, placed: [PlacedStep(step: s, startBeat: 0, offset: SIMD2(1, 2), rotation: 90)],
                             durationBeats: s.durationBeats)
        }
        func ankleTrack(_ seq: PracticeSequence) -> (Double) -> SIMD2<Double> {
            { t in
                let b = solver.pose(sequence: seq, atBeat: m.startBeat + min(max(t, 1e-6), 1 - 1e-6) * m.beats, role: .leader)
                return ground(moving == .left ? b.leftFoot : b.rightFoot)
            }
        }
        let target = world(PlacedStep(step: step, startBeat: 0, offset: SIMD2(1, 2), rotation: 90).world(point), .zero)
        let plain = Self.nearest(ankleTrack(placed(step)), target)
        step.movements[index].via = PerRole(leader: [point])
        let bent = Self.nearest(ankleTrack(placed(step)), target)
        print("VIA-POINT \(step.id) m\(index): nearest \(String(format: "%.4f", bent)) m, without via \(String(format: "%.4f", plain)) m")
        #expect(bent < 0.01)
        #expect(plain > 0.05)
        expectFeetOnMarks(placed(step))
        // The follower has none, so moves exactly as before.
        let f0 = solver.pose(sequence: placed(step), atBeat: m.startBeat + 0.6 * m.beats, role: .follower)
        step.movements[index].via = nil
        let f1 = solver.pose(sequence: placed(step), atBeat: m.startBeat + 0.6 * m.beats, role: .follower)
        #expect(f0 == f1)
    }

    /// `collect: false` sets the foot out from where it is: halfway through the movement it is on the
    /// straight line to its mark, not beside the standing foot.
    @Test func solverFootSkipsTheCollectPointWhenToldTo() throws {
        var step = try #require(Self.library.first { $0.id == "tango.basic8" })
        let m = step.movements[0]
        let from = step.start.leader, moving = from.weight.other
        let start = from.placement(moving).pos, end = m.leader.placement(moving).pos
        try #require(StepValidator.distance(start, end) > 0.2)
        step.movements[0].collect = PerRole(leader: false)
        let seq = Self.single(step)
        for k in 1..<20 {
            let t = Double(k) / 20
            let b = solver.pose(sequence: seq, atBeat: m.startBeat + t * m.beats, role: .leader)
            let p = ground(moving == .left ? b.leftFoot : b.rightFoot)
            let a = world(start, .zero), e = world(end, .zero)
            // Distance from the straight line through start and mark.
            let d = e - a, n = SIMD2(-d.y, d.x) / (d * d).sum().squareRoot()
            #expect(abs(((p - a) * n).sum()) < 1e-6, "t \(t)")
        }
    }

    /// DG-138, round 14 ruling T6 (agent-notes/research-r14.md): a mark in line with the standing foot beyond its toe
    /// or heel is not across it, so the free foot collects on its own side. Her right stands at the origin; her left
    /// goes from 0.32 m behind it, in line, to 0.32 m ahead of it, in line, its way today straight through the standing
    /// foot. Neither mark has a side by its own x, so before the rule `besideRoute` refused the movement. It now
    /// takes it on her left, her left foot's own side, and the route keeps `footGap` and `ankleGap`; without the
    /// moving foot's side (`natural` nil) it is still refused, as before.
    @Test func inLineMarksCollectOnTheMovingFootsOwnSide() throws {
        let a = SIMD2(0.0, -0.32), b = SIMD2(0.0, 0.32)
        let stand = { (_: Double) -> (pos: SIMD2<Double>, yaw: Double) in (SIMD2<Double>.zero, 0) }
        let through = { (u: Double) -> (pos: SIMD2<Double>, yaw: Double) in (a + (b - a) * u, 0) }
        let action = StyleAction.of(.tango)
        func route(_ natural: Double?) -> CouplePoseSolver.BesideRoute? {
            CouplePoseSolver.besideRoute(moveFrom: FootPlacement(pos: a, angle: 0), moveTo: FootPlacement(pos: b, angle: 0),
                                         collectGap: dims.collectGap, action: action, natural: natural,
                                         stand: stand, today: through)
        }
        #expect(route(nil) == nil, "without the moving foot's side the in line marks have no side")
        let r = try #require(route(-1), "the free left collects on its own side")
        var gap = Double.infinity, ankles = Double.infinity, leftOf = true
        for k in 0...100 {
            let p = r.at(Double(k) / 100, stand: stand)
            gap = min(gap, CouplePoseSolver.footGapBetween(p.pos, p.yaw, .zero, 0))
            ankles = min(ankles, StepValidator.distance(p.pos, .zero))
            if p.pos.x > 1e-9 { leftOf = false }
        }
        print("BESIDE-ROUTE T6 in line: centreline gap \(gap) m, ankles \(ankles) m")
        #expect(gap >= CouplePoseSolver.footGap, "free foot \(gap) m from the standing foot")
        #expect(ankles >= CouplePoseSolver.ankleGap - 1e-9, "ankles \(ankles) m apart")
        #expect(leftOf, "the free left passes on the standing foot's left, its own side")
        #expect(StepValidator.distance(r.at(0, stand: stand).pos, a) < 1e-9 && StepValidator.distance(r.at(1, stand: stand).pos, b) < 1e-9)
    }

    /// DG-138, round 14 ruling T7 (agent-notes/research-r14.md): a back cross with no pivot, as in
    /// tango.ocho.milonguero follower 2. Her left stands at the origin; her right goes from 0.42 m to its right to
    /// 0.25 m behind it and 0.12 m to its left, the marks on two sides of the standing foot. It now collects beside the
    /// standing ankle, passes behind the standing heel with its toe at least `footGap` from it, and slides on the floor
    /// (lift 0, Solis "behind the heel of your standing/pivoting foot"). Before the rule the marks were refused as a
    /// cross and her right went through her left.
    @Test func backCrossGoesBehindTheStandingHeelOnTheFloor() throws {
        let a = SIMD2(0.42, 0.0), b = SIMD2(-0.12, -0.25)
        let stand = FootPlacement(pos: .zero, angle: 0)
        let from = DancerPose(left: stand, right: FootPlacement(pos: a, angle: 0), weight: .left, torso: 0, pivot: 0)
        let to = DancerPose(left: stand, right: FootPlacement(pos: b, angle: 0), weight: .right, torso: 0, pivot: 0)
        let still = { (_: Double) -> (pos: SIMD2<Double>, yaw: Double) in (SIMD2<Double>.zero, 0) }
        let through = { (u: Double) -> (pos: SIMD2<Double>, yaw: Double) in (a + (b - a) * u, 0) }
        let r = try #require(CouplePoseSolver.besideRoute(moveFrom: from.right, moveTo: to.right, collectGap: dims.collectGap,
                                                          action: StyleAction.of(.tango), natural: 1, stand: still,
                                                          today: through), "the back cross takes the heel route")
        #expect(r.onFloor)
        var gap = Double.infinity, ankles = Double.infinity, lift = 0.0
        for k in 0...100 {
            let p = solver.solve(from: from, to: to, t: Double(k) / 100, offset: .zero, style: .tango)
            let l = SIMD2(p.leftFoot.x, -p.leftFoot.z), rf = SIMD2(p.rightFoot.x, -p.rightFoot.z)
            gap = min(gap, CouplePoseSolver.footGapBetween(rf, p.rightFootYaw, l, p.leftFootYaw))
            ankles = min(ankles, StepValidator.distance(rf, l))
            lift = max(lift, p.rightFoot.y - dims.ankleHeight)
        }
        print("BESIDE-ROUTE T7 back cross: centreline gap \(gap) m, ankles \(ankles) m, lift \(lift) m")
        #expect(gap >= CouplePoseSolver.footGap, "free foot \(gap) m from the standing foot")
        #expect(ankles >= CouplePoseSolver.ankleGap - 1e-9, "ankles \(ankles) m apart")
        #expect(lift < 1e-9, "the crossing foot slides on the floor, lift \(lift) m")
    }
}
