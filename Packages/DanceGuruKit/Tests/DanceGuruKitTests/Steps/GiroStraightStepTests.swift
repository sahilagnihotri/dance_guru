import Foundation
import Testing
@testable import DanceGuruKit

/// DG-138, rulings T2 and T3 (agent-notes/research-r14.md): in the giros, the media luna and the vals turn her free foot
/// collects beside her standing ankle, she pivots, and the foot steps straight out from there (R1; "free foot
/// immediately brought next to the working leg", https://fredosaurus.com/?p=28; "move the free foot forward aligned
/// with your lower sagittal plane", https://escuelatangoba.com/marcelosolis/argentine-tango-followers-technique-12-forward-ocho/).
/// So after each travelling step both her feet point along that step's line, measured from the collect point (the
/// standing ankle plus `BodyDimensions.collectGap` on the free foot's side) to the landing mark: in the step's own frame
/// the mark lies one collect gap to the free foot's side and ahead (forward) or behind (back), or square to that side
/// (side). Before round 14 both feet pointed at him (180 + phi), which made every step a cross in her own frame.
/// The pivot each pose records is the turn of her feet since the last pose, so its sign follows the turn (T3).
/// The giros to the right and to the left, the vals turn and the media luna are re-authored. In the media luna her
/// forward left takes an authored route through the collect point (DG-181, agent-notes/luna-r15.md).
@Suite("Giro straight steps")
struct GiroStraightStepTests {
    static let figures = ["tango.giro.right", "tango.giro.left", "vals.turn", "tango.media.luna"]
    static let gap = BodyDimensions.default.collectGap

    static func forward(_ a: Double) -> SIMD2<Double> { SIMD2(-sin(a * .pi / 180), cos(a * .pi / 180)) }
    static func wrap(_ d: Double) -> Double {
        var r = (d + 180).truncatingRemainder(dividingBy: 360)
        if r < 0 { r += 360 }
        return r - 180
    }
    static func right(_ a: Double) -> SIMD2<Double> { SIMD2(cos(a * .pi / 180), sin(a * .pi / 180)) }

    @Test(arguments: figures)
    func herFeetFollowTheStepLineFromTheCollectPoint(id: String) throws {
        let step = try #require(try StepLibrary.loadBundled().first { $0.id == id }, "missing step \(id)")
        var before = step.start.follower
        var checked = 0
        for (i, m) in step.movements.enumerated() {
            let after = m.follower
            let moving = after.weight, standing: Foot = moving == .left ? .right : .left
            let from = before.placement(moving).pos, mark = after.placement(moving).pos
            let travel = ((mark - from) * (mark - from)).sum().squareRoot()
            let cue = m.cue.follower.lowercased()
            let kind = ["forward", "back", "side"].first { cue.contains($0) }
            defer { before = after }
            guard travel > 0.01, let kind, i < step.movements.count - 1 else { continue }
            checked += 1
            let heading = after.placement(moving).angle
            #expect(abs(after.placement(standing).angle - heading) < 0.01,
                    "\(id) follower \(i): her feet are not parallel after the step")
            #expect(abs(after.pivot - (heading - before.placement(standing).angle)) < 0.01,
                    "\(id) follower \(i): pivot \(after.pivot) is not the turn of her standing foot")
            let v = mark - before.placement(standing).pos
            let x = (v * Self.right(heading)).sum(), y = (v * Self.forward(heading)).sum()
            let side = moving == .right ? 1.0 : -1.0
            print("GIRO-STRAIGHT \(id) follower \(i) \(kind) \(moving): heading \(heading), pivot \(after.pivot), "
                  + "mark in the step frame (\(x), \(y))")
            switch kind {
            case "side":
                #expect(abs(y) < 0.005 && x * side > 0,
                        "\(id) follower \(i): side step lands (\(x), \(y)), not square to her \(moving) side")
            default:
                #expect(abs(x - side * Self.gap) < 0.005,
                        "\(id) follower \(i): \(kind) step lands \(x) m across, not one collect gap to her \(moving) side")
                #expect(kind == "forward" ? y > 0 : y < 0, "\(id) follower \(i): \(kind) step lands \(y) m along")
            }
        }
        #expect(checked >= 4, "\(id): only \(checked) travelling steps checked")
    }

    /// DG-181: in the media luna her forward left (movement 2) goes through the collect point beside her standing
    /// right (R1), as her feet stand before the pivot and then after it, and steps out from there along the step line
    /// (T2). The route is authored on the floor, because the solver's own route held the free foot in the turning
    /// standing foot's frame and swung it through his feet (legs 0.006 m; agent-notes/luna-r15.md). Her forward right
    /// coming back (movement 5) takes the same route beside her standing left: the solver's own passed 0.004 m into her
    /// standing foot in her sandal (DG-69).
    @Test(arguments: [(2, Foot.left), (5, Foot.right)])
    func mediaLunaForwardStepPassesTheCollectPoint(index: Int, free: Foot) throws {
        let step = try #require(try StepLibrary.loadBundled().first { $0.id == "tango.media.luna" })
        let standing: Foot = free == .left ? .right : .left
        let before = step.movements[index - 1].follower, m = step.movements[index]
        #expect(m.follower.weight == free && before.weight == standing)
        let via = try #require(m.via?.follower, "tango.media.luna follower \(index) has no authored route")
        #expect(m.collect?.follower == false)
        let stand = before.placement(standing).pos, side = free == .left ? -1.0 : 1.0
        let expected = [before.placement(standing).angle, m.follower.placement(standing).angle]
            .map { stand + Self.right($0) * Self.gap * side }
        #expect(via.count == 2)
        for (v, e) in zip(via, expected) {
            #expect(((v - e) * (v - e)).sum().squareRoot() < 0.002, "via \(v) is not the collect point \(e)")
        }
    }

    /// DG-69 (T16): in the giro to the left her close (the last movement) walks her left round her circle, through the
    /// point on it halfway between where the foot leaves and where it lands, 0.395 m from his axis (the hold plus the
    /// 0.04 m opening), then through the collect point beside her standing right (T2). The straight chord from her
    /// back cross to the close passed his right shin at 0.046 m in her sandal (agent-notes/luna-r15.md).
    @Test func giroLeftCloseWalksRoundHerCircle() throws {
        let step = try #require(try StepLibrary.loadBundled().first { $0.id == "tango.giro.left" })
        let before = step.movements[step.movements.count - 2].follower, m = step.movements[step.movements.count - 1]
        #expect(m.follower.weight == .right && before.weight == .right)
        let via = try #require(m.via?.follower, "tango.giro.left close has no authored route")
        #expect(m.collect?.follower == false)
        #expect(via.count == 2)
        let axis = step.start.leader.left.pos
        let r = { (v: SIMD2<Double>) in ((v - axis) * (v - axis)).sum().squareRoot() }
        let mid = (atan2((before.left.pos - axis).y, (before.left.pos - axis).x)
                   + atan2((m.follower.left.pos - axis).y, (m.follower.left.pos - axis).x)) / 2
        let round = via[0] - axis
        #expect(abs(r(via[0]) - 0.395) < 0.002, "via \(via[0]) is \(r(via[0])) m from his axis")
        #expect(abs(atan2(round.y, round.x) - mid) < 0.01, "via \(via[0]) is not halfway round")
        let collect = m.follower.right.pos - Self.right(m.follower.right.angle) * Self.gap
        #expect(((via[1] - collect) * (via[1] - collect)).sum().squareRoot() < 0.002, "via \(via[1]) is not the collect point \(collect)")
    }

    /// Round 14 ruling U1 (tangoe14 giro teaching notes, mirrored): at the giro to the left's first side-step landing
    /// her hips face him while her feet stay on the step line. Her pose asks the pelvis 45 degrees toward the chest
    /// (`DancerPose.pelvisTowardChest`), so at that landing the solved pelvis sits at least 40 degrees from where her
    /// feet put it, toward her chest, and the chest stays within the giro's 90 of it. No other giro pose asks it.
    @Test func herHipsFaceHimAtTheFirstSideLandingOfTheGiroToTheLeft() throws {
        let library = try StepLibrary.loadBundled()
        let step = try #require(library.first { $0.id == "tango.giro.left" })
        for s in library where s.id.contains("giro") || s.id == "vals.turn" || s.id == "tango.media.luna" {
            for (i, m) in s.movements.enumerated() where !(s.id == step.id && i == 1) {
                #expect(m.follower.pelvisTowardChest == nil, "\(s.id) follower \(i) asks her pelvis toward the chest")
            }
        }
        let m = step.movements[1]
        #expect(m.follower.pelvisTowardChest == 45)
        let solver = CouplePoseSolver(), seq = CouplePoseSolverTests.single(step)
        // The pelvis yaw from the hip line: right is (cos a, sin a) on the floor plan, which is (x, -z) in the scene.
        func pelvisYaw(_ b: BodyPose) -> Double {
            let across = b.rightHip - b.leftHip
            return atan2(-across.z, across.x) * 180 / .pi
        }
        let hold = solver.pose(sequence: seq, atBeat: 0, role: .follower)
        #expect(abs(Self.wrap(pelvisYaw(hold) - step.start.follower.right.angle)) < 1, "pelvis yaw read wrongly in the hold")
        let p = solver.pose(sequence: seq, atBeat: m.startBeat + m.beats, role: .follower)
        let feet = m.follower.left.angle  // both feet on the step line at the landing
        let turned = Self.wrap(pelvisYaw(p) - feet) * (Self.wrap(m.follower.torso - feet) < 0 ? -1 : 1)
        let chest = Self.wrap(p.torsoYaw - pelvisYaw(p))
        print("GIRO-HIPS tango.giro.left follower 1: pelvis \(pelvisYaw(p)) feet \(feet) chest \(p.torsoYaw)")
        #expect(turned >= 40, "her pelvis turns only \(turned) from her feet toward him")
        #expect(abs(chest) <= 90.001, "her chest is \(chest) from her pelvis")
    }
}
