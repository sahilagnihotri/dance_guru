import Testing
import simd
@testable import DanceGuruKit

/// Round 14 ruling T5 (DG-138): after the pivot the follower's step runs straight back or forward in her hip frame,
/// from the collect point beside the standing ankle (`BodyDimensions.collectGap` on the free foot's own side) to
/// the mark; "stepping back across the line from the pivoting foot" is a named fault (Fredosaurus ?p=28, malevos
/// lesson 3, FWF p.150). The rows listed are the ones re-authored to it; the rest of the ocho family keeps its
/// authored headings (main's ruling, agent-notes/content-r14.md). tango.sanguchito follower 6, her pasada, left the
/// rows in round 15 (DG-187, main's ruling): it starts from her own sandwich of his foot, her right closed on its far
/// side ("make sure you sandwich his foot too, before going over", tanguito.co.uk/?p=19881), not from a collect
/// point beside her left, and steps forward from there over his toes, round him. tango.parada follower 4, her pasada,
/// and tango.sacada follower 1, her step across him, joined in round 15 (DG-185): her chest keeps as near him as T4
/// allows, "as much as possible" (fredosaurus.com/?p=28). tango.parada followers 0 and 1, her back step and her
/// forward step across him into the parada, joined in round 15 (DG-185, main's ruling): "Pivot (eg in a front ocho)
/// is a common place to Parada" (fredosaurus.com parada page).
@Suite("Straight steps after the pivot")
struct StraightStepTests {
    /// Figure, follower movement, and whether the step runs back (true) or forward.
    static let rows: [(id: String, k: Int, back: Bool)] = [
        ("tango.sanguchito", 1, true),
        ("tango.sacada", 5, false),
        ("tango.parada", 4, false),
        ("tango.sacada", 1, false),
        ("tango.parada", 0, true),
        ("tango.parada", 1, false),
    ]

    /// Degrees a step may run off straight. The headings are written to 0.1 deg.
    static let within = 0.5

    static func forward(_ a: Double) -> SIMD2<Double> {
        let r = a * .pi / 180
        return SIMD2(-sin(r), cos(r))
    }

    @Test(arguments: rows.indices)
    func stepRunsStraightFromTheCollectPoint(_ i: Int) throws {
        let row = Self.rows[i]
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == row.id }, "\(row.id) is not bundled")
        let p = step.movements[row.k].follower
        let free = p.weight, standing: Foot = free == .left ? .right : .left
        let s = p.placement(standing)
        // The free foot's own side of the standing foot: left of it for a left foot.
        let side = Self.forward(s.angle + (free == .left ? 90 : -90))
        let collect = s.pos + side * BodyDimensions.default.collectGap
        let v = p.placement(free).pos - collect
        let heading = atan2(-v.x, v.y) * 180 / .pi
        var off = (heading - s.angle - (row.back ? 180 : 0)).truncatingRemainder(dividingBy: 360)
        if off > 180 { off -= 360 }
        if off < -180 { off += 360 }
        print("STRAIGHT-STEP \(row.id) follower \(row.k): \(String(format: "%.2f", off)) deg off straight \(row.back ? "back" : "forward")")
        #expect(abs(off) <= Self.within, "\(row.id) follower \(row.k) steps \(off) deg off straight")
        #expect(abs(p.placement(free).angle - s.angle) <= Self.within || !row.back,
                "\(row.id) follower \(row.k): after a straight back step the landing foot points along her hips")
    }
}
