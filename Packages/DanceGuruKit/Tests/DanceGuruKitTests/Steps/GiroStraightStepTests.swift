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
/// Only the giro to the right is re-authored so far. tango.giro.left, tango.media.luna and vals.turn keep their feet
/// pointed at him: with straight steps their partner legs come to 0.010, 0.006 and 0.052 m, under the 0.06 m rule,
/// at marks the rulings keep (agent-notes/giro-r14.md, design note). DEFER(DG-181)
@Suite("Giro straight steps")
struct GiroStraightStepTests {
    static let figures = ["tango.giro.right"]
    static let gap = BodyDimensions.default.collectGap

    static func forward(_ a: Double) -> SIMD2<Double> { SIMD2(-sin(a * .pi / 180), cos(a * .pi / 180)) }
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
}
