import simd
import DanceGuruKit

/// Footprints for one role on the couple's floor plan (x right, y forward, metres; angle 0 faces +y,
/// counterclockwise positive). The footprint map draws these.
enum FootprintLayout {
    struct Print: Equatable {
        /// 0 for where the feet start, then the movement that put the foot here, from 1.
        var number: Int
        var foot: Foot
        var pos: SIMD2<Double>
        var angle: Double
    }

    /// Where both feet are at a moment, and which one holds the weight.
    struct Live: Equatable {
        var left: SIMD2<Double>
        var right: SIMD2<Double>
        var leftAngle: Double
        var rightAngle: Double
        var weighted: Foot
    }

    /// Below this a foot counts as not moved, so a pivot or a pause adds no print.
    static let movedMetres = 0.001

    static func prints(step: Step, role: Role, mirrored: Bool = false) -> [Print] {
        var before = step.start.pose(for: role)
        var out = Foot.allCases.map { foot in
            Print(number: 0, foot: foot, pos: before.placement(foot).pos, angle: before.placement(foot).angle)
        }
        for (i, m) in step.movements.enumerated() {
            let after = m.end.pose(for: role)
            for foot in Foot.allCases {
                let from = before.placement(foot).pos, to = after.placement(foot)
                let d = from - to.pos
                if (d * d).sum().squareRoot() > movedMetres {
                    out.append(Print(number: i + 1, foot: foot, pos: to.pos, angle: to.angle))
                }
            }
            before = after
        }
        guard mirrored else { return out }
        return out.map { Print(number: $0.number, foot: $0.foot, pos: mirror($0.pos), angle: -$0.angle) }
    }

    /// The solver's 3D pose back on the floor plan. The weighted foot is the one under the pelvis.
    static func live(_ body: BodyPose, mirrored: Bool = false) -> Live {
        func floor(_ p: SIMD3<Double>) -> SIMD2<Double> { SIMD2(p.x, -p.z) }
        let pelvis = floor(body.pelvis), left = floor(body.leftFoot), right = floor(body.rightFoot)
        func gap(_ a: SIMD2<Double>) -> Double { ((a - pelvis) * (a - pelvis)).sum() }
        let weighted: Foot = gap(left) <= gap(right) ? .left : .right
        guard mirrored else {
            return Live(left: left, right: right, leftAngle: body.leftFootYaw, rightAngle: body.rightFootYaw,
                        weighted: weighted)
        }
        return Live(left: mirror(left), right: mirror(right), leftAngle: -body.leftFootYaw,
                    rightAngle: -body.rightFootYaw, weighted: weighted)
    }

    /// The area the map must show: every print plus a margin, in floor plan metres.
    static func bounds(_ prints: [Print], margin: Double = 0.25) -> (min: SIMD2<Double>, max: SIMD2<Double>) {
        guard let first = prints.first?.pos else { return (SIMD2(-0.5, -0.5), SIMD2(0.5, 0.5)) }
        var lo = first, hi = first
        for p in prints {
            lo = simd_min(lo, p.pos)
            hi = simd_max(hi, p.pos)
        }
        return (lo - margin, hi + margin)
    }

    static func mirror(_ p: SIMD2<Double>) -> SIMD2<Double> { SIMD2(-p.x, p.y) }
}
