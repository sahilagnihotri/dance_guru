import Foundation
import simd

/// The follower's skirt as a cloth tube from her waist to just below her knees, rebuilt from her posed legs every
/// frame (DG-38, DG-68). The dress on the model is painted onto the body texture, so on its own it reads as
/// trousers; this tube hangs from the waist, follows the legs as they part, and is pushed out of every leg so it
/// never cuts through them.
///
/// Each ring hangs level (cloth falls under gravity) at its own height. Its centre runs from over the pelvis at
/// the waist to between her two legs lower down, and its radius widens from the waist to the hem; where a leg
/// would come within its capsule plus `clearance` of a vertex, the vertex moves out from the ring's centre
/// until it clears every leg, as cloth drapes over a limb. Each leg is a thigh and a shin, each round its bone
/// with a radius that changes along it (`thighProfile`, `shinProfile`).
///
/// The leg radii are measured from the bundled follower's mesh in its bind pose (HumanFigureTests
/// skirtCapsulesHoldHerLegs, 2026-12-05: the farthest body vertex from each bone in tenths along it). The
/// hem's length and the waist are sourced (R8 in agent-notes/research-r13.md, below); the hem radius and the
/// clearance are NOT FROM A SOURCE: no source gives a hanging hem radius, so they are drawing values for a
/// flared tango skirt. How it looks is Sahil's check on screen (DG-154).
public struct Skirt: Sendable {
    /// Rings from the waist to the hem, and vertices round each ring.
    public static let rings = 12, segments = 36
    /// Waist height over the pelvis joint, metres.
    public static let waistAbovePelvis = 0.10
    /// The hem's drop below the knee joints in the bind pose, metres: a tango skirt is 70 cm from the waist
    /// (Parla Tango Wear, two midi skirts) to 75 cm (Korfiati's tango skirt pattern), which on the ANSUR II
    /// female means (waist height at the navel 980 mm, knee at mid patella 449 mm; the public CSV,
    /// https://tools.openlab.psu.edu/publicData/ANSUR_II_FEMALE_Public.csv) puts the hem 0.12 to 0.22 m below
    /// the knee across the sources; the 70 cm skirt's 0.169 m, scaled by 1.118 to the follower rig, is 0.19 m.
    /// The knee joint is taken at mid patella height, which no source gives the ratio for.
    public static let hemBelowKnee = 0.19
    /// Radius at the waist and at the hem, metres. The waist: the ANSUR II female mean waist circumference,
    /// 861 mm (same CSV), as a circle is 0.137 m, 0.153 m scaled to the rig. The hem's is a drawing value.
    public static let waistRadius = 0.15, hemRadius = 0.30
    /// Leg radii along each bone, (fraction from its top joint, metres), straight lines between: the measured
    /// farthest vertex in each tenth was thigh 0.132, 0.133, 0.129, 0.123, 0.115, 0.105, 0.088, 0.075 from
    /// 0.1 to 0.9.
    public static let thighProfile: [(t: Double, r: Double)] = [(0, 0.136), (0.4, 0.134), (0.7, 0.108), (1, 0.08)]
    /// The shin is not round about its bone: the calf is behind it and the shin bone is just under the skin in
    /// front (DG-180). Measured on the bundled follower's mesh in its bind pose (HumanFigureTests
    /// shinCapsulesFollowTheCalf, 2026-12-08), the farthest vertex in each tenth from 0.05 to 0.95 lies in
    /// front of the bone 0.039, 0.026, 0.021, 0.022, 0.023, 0.017, 0.016, 0.018, 0.023, 0.054, behind it 0.081,
    /// 0.088, 0.109, 0.112, 0.110, 0.098, 0.082, 0.069, 0.058, 0.048, and to the side 0.058, 0.056, 0.066,
    /// 0.070, 0.070, 0.056, 0.045, 0.034, 0.037, 0.042. So each shin is a circle of `shinProfile`'s radius
    /// about a centre `shinBack` behind the bone, away from the toes. The round 0.115 it replaces stood
    /// 0.09 m proud of her shin bone and pushed the cloth out in a ridge down her front.
    public static let shinProfile: [(t: Double, r: Double)] = [(0, 0.064), (0.2, 0.073), (0.5, 0.077), (1, 0.062)]
    public static let shinBack: [(t: Double, r: Double)] = [(0, 0.02), (0.2, 0.04), (0.5, 0.045), (1, 0)]
    /// The leader's legs, measured the same way (HumanFigureTests.skirtCapsulesHoldHerLegs for the leader,
    /// 2026-12-05): thigh 0.127, 0.128, 0.125, 0.118, 0.106, 0.099, 0.094, 0.091 from 0.1 to 0.9. His shin
    /// (2026-12-08) in front 0.062, 0.049, 0.046, 0.046, 0.043, 0.039, 0.036, 0.036, 0.041, 0.055, behind
    /// 0.086, 0.091, 0.103, 0.106, 0.095, 0.081, 0.072, 0.065, 0.056, 0.043, to the side 0.060, 0.064, 0.077,
    /// 0.076, 0.072, 0.065, 0.058, 0.050, 0.044, 0.038.
    public static let leaderThighProfile: [(t: Double, r: Double)] = [(0, 0.132), (0.4, 0.13), (0.7, 0.108), (1, 0.092)]
    public static let leaderShinProfile: [(t: Double, r: Double)] = [(0, 0.078), (0.2, 0.087), (0.4, 0.088), (1, 0.062)]
    public static let leaderShinBack: [(t: Double, r: Double)] = [(0, 0.012), (0.2, 0.028), (0.4, 0.034), (1, 0)]
    /// How far the march out from the ring's centre moves a vertex each try, metres; the last step is then
    /// halved six times, keeping the clear end, so a vertex settles within 0.3 mm of the nearest clear point.
    static let marchStep = 0.02

    /// The radius of a profile at `t`.
    public static func radius(_ profile: [(t: Double, r: Double)], _ t: Double) -> Double {
        guard let i = profile.indices.dropFirst().first(where: { profile[$0].t >= t }) else { return profile.last!.r }
        let a = profile[i - 1], b = profile[i]
        return a.r + (b.r - a.r) * (t - a.t) / max(b.t - a.t, 1e-9)
    }
    /// How far outside a leg's capsule the cloth stays, metres.
    public static let clearance = 0.012

    /// The posed joints the skirt reads, in the frame the figure is drawn in (y up).
    public struct Legs: Sendable {
        public var pelvis: SIMD3<Double>
        public var hips: (left: SIMD3<Double>, right: SIMD3<Double>)
        public var knees: (left: SIMD3<Double>, right: SIMD3<Double>)
        public var ankles: (left: SIMD3<Double>, right: SIMD3<Double>)
        /// Whose legs these are: the radii differ (`thighProfile`, `leaderThighProfile`).
        public var role: Role
        /// Where each foot's toes point, which sets the calf behind each shin (`shinBack`). Without it each
        /// shin is taken round, as wide as the calf reaches behind the bone.
        public var toes: (left: SIMD3<Double>, right: SIMD3<Double>)?

        public init(pelvis: SIMD3<Double>, hips: (left: SIMD3<Double>, right: SIMD3<Double>),
                    knees: (left: SIMD3<Double>, right: SIMD3<Double>),
                    ankles: (left: SIMD3<Double>, right: SIMD3<Double>), role: Role = .follower,
                    toes: (left: SIMD3<Double>, right: SIMD3<Double>)? = nil) {
            self.pelvis = pelvis
            self.hips = hips
            self.knees = knees
            self.ankles = ankles
            self.role = role
            self.toes = toes
        }

        /// The legs of a solved or refitted pose.
        public init(_ pose: BodyPose, role: Role = .follower) {
            self.init(pelvis: pose.pelvis, hips: (pose.leftHip, pose.rightHip), knees: (pose.leftKnee, pose.rightKnee),
                      ankles: (pose.leftFoot, pose.rightFoot), role: role,
                      toes: (HumanRetarget.forward(yaw: pose.leftFootYaw), HumanRetarget.forward(yaw: pose.rightFootYaw)))
        }

        /// Each leg's bones with their radius profiles: left thigh, left shin, right thigh, right shin. A shin's
        /// circles sit `back` times its `offset` profile behind the bone; a thigh's are round it.
        var capsules: [(a: SIMD3<Double>, b: SIMD3<Double>, profile: [(t: Double, r: Double)],
                        back: SIMD3<Double>, offset: [(t: Double, r: Double)])] {
            let thigh = role == .leader ? Skirt.leaderThighProfile : Skirt.thighProfile
            var shin = role == .leader ? Skirt.leaderShinProfile : Skirt.shinProfile
            var offset = role == .leader ? Skirt.leaderShinBack : Skirt.shinBack
            let none: [(t: Double, r: Double)] = [(0, 0)]
            func back(_ knee: SIMD3<Double>, _ ankle: SIMD3<Double>, _ toes: SIMD3<Double>?) -> SIMD3<Double> {
                guard let toes else { return .zero }
                let axis = simd_normalize(ankle - knee)
                let across = toes - axis * simd_dot(toes, axis)
                return simd_length(across) > 1e-6 ? -simd_normalize(across) : .zero
            }
            let backs = (back(knees.left, ankles.left, toes?.left), back(knees.right, ankles.right, toes?.right))
            if toes == nil {
                shin = shin.map { ($0.t, $0.r + Skirt.radius(offset, $0.t)) }
                offset = none
            }
            return [(hips.left, knees.left, thigh, .zero, none), (knees.left, ankles.left, shin, backs.0, offset),
                    (hips.right, knees.right, thigh, .zero, none), (knees.right, ankles.right, shin, backs.1, offset)]
        }
    }

    /// Vertex positions, ring by ring from the waist, `segments` per ring; and outward normals.
    public var positions: [SIMD3<Double>]
    public var normals: [SIMD3<Double>]
    /// Each ring's centre, waist first.
    public var centres: [SIMD3<Double>]
    /// Vertices left inside the partner's legs because no point on their line clears both dancers.
    public var pinned: Int
    /// Each ring's slit opening, as angles round it (`slitAngle`), or nil where the seam is closed.
    public var openings: [ClosedRange<Double>?]
    /// The step a vertex takes in toward her centre when his leg presses it, metres; the last is then halved
    /// six times.
    public static let pressStep = 0.01

    /// The slit, for the slit dresses (DG-63, R8 in agent-notes/research-r13.md): a seam on her right side
    /// (angle pi round the ring, which runs from her left (0) through her front (pi / 2) to her right (pi)),
    /// "Side slit 14 in on the right side" (Tango With Love), open from the hem up `slitLength`. It is sewn
    /// as a closed seam; where her right leg pushes out through the cloth inside it, its edges part round the
    /// leg, so her right thigh shows as she steps and stays covered as she stands.
    public static let slitAngle = Double.pi
    /// The slit's length from the hem, metres: 35 to 40 cm (Korfiati's tango skirt pattern: the slit's top 35 to
    /// 40 cm below the waist on a 75 cm skirt; Tango With Love: 14 in, 0.356 m). The middle of that range.
    public static let slitLength = 0.375

    /// Triangles, outside faces then the same faces wound the other way so the inside shows from below. Each
    /// ring's last vertex and its first both sit on the seam at `slitAngle`, so the column of faces between
    /// them is the seam: it has no width while the seam is closed and is the opening where the slit parts, so
    /// it is never drawn.
    public static func indices() -> [UInt32] {
        var out: [UInt32] = []
        for r in 0..<(rings - 1) {
            for s in 0..<(segments - 1) {
                let a = UInt32(r * segments + s), b = UInt32(r * segments + s + 1)
                let c = a + UInt32(segments), d = b + UInt32(segments)
                out += [a, c, b, b, c, d]
            }
        }
        let outside = out
        for t in stride(from: 0, to: outside.count, by: 3) { out += [outside[t], outside[t + 2], outside[t + 1]] }
        return out
    }

    /// The skirt over `legs`. `length` is the waist to hem distance: fixed per dancer, so the hem rises as the
    /// knees bend instead of the cloth stretching.
    ///
    /// With `partner` (DG-169) his legs press the cloth too: a vertex that would sit inside one of his legs
    /// moves back in toward her centre until it clears him by `clearance`, but never into her own legs. Where
    /// his leg comes so close to hers that no point on the vertex's line clears both, it stays against her
    /// (`pinned`): the two bodies meet there and the cloth is caught between them.
    ///
    /// With `slit` the seam may part (`slitAngle`, `slitLength`); without it the skirt is whole. `openings`
    /// holds each ring's opening, from the front edge round to the back edge, or nil where it is closed.
    ///
    /// The cloth does not stretch (DG-154): the skirt is cut to hang level from her standing body, so no column
    /// of vertices, waist to hem, is longer than the longest column over her legs standing straight below her
    /// hips (`cloth`). Where a leg pushes the cloth out further than that, the column runs out before the hem
    /// ring and the hem rides up there, as a skirt's hem lifts over a knee stepped forward; the rest of the
    /// column's vertices gather at that point.
    public init(_ legs: Legs, partner: Legs? = nil, length: Double, slit: Bool = false) {
        self.init(legs, partner: partner, length: length, slit: slit, cloth: Self.cloth(legs, length: length))
    }

    /// The cloth's length waist to hem: the longest column over `legs` straightened, each knee and ankle moved
    /// to straight below its hip at the posed thigh and shin lengths, the pelvis and hips where they are.
    public static func cloth(_ legs: Legs, length: Double) -> Double {
        let down = SIMD3<Double>(0, -1, 0)
        func straight(_ hip: SIMD3<Double>, _ knee: SIMD3<Double>, _ ankle: SIMD3<Double>) -> (SIMD3<Double>, SIMD3<Double>) {
            let k = hip + down * simd_distance(hip, knee)
            return (k, k + down * simd_distance(knee, ankle))
        }
        var standing = legs
        (standing.knees.left, standing.ankles.left) = straight(legs.hips.left, legs.knees.left, legs.ankles.left)
        (standing.knees.right, standing.ankles.right) = straight(legs.hips.right, legs.knees.right, legs.ankles.right)
        return Skirt(standing, partner: nil, length: length, slit: false, cloth: nil).columnLengths.max() ?? length
    }

    /// Each column's length from its waist vertex down through every ring to its hem vertex, metres.
    public var columnLengths: [Double] {
        (0..<Self.segments).map { k in
            (1..<Self.rings).reduce(0.0) { sum, r in
                sum + simd_distance(positions[r * Self.segments + k], positions[(r - 1) * Self.segments + k])
            }
        }
    }

    init(_ legs: Legs, partner: Legs?, length: Double, slit: Bool, cloth: Double?) {
        let up = SIMD3<Double>(0, 1, 0)
        let waist = legs.pelvis + up * Self.waistAbovePelvis
        // The ring's zero angle points along her left, so the seam turns with her hips, not with the world.
        var across = legs.hips.left - legs.hips.right
        across.y = 0
        let side = simd_length(across) > 1e-9 ? simd_normalize(across) : SIMD3<Double>(1, 0, 0)
        let front = simd_cross(side, up)
        var positions: [SIMD3<Double>] = [], normals: [SIMD3<Double>] = [], centres: [SIMD3<Double>] = []
        var pinned = 0, caught: [Bool] = []
        var openings: [ClosedRange<Double>?] = []
        for r in 0..<Self.rings {
            let f = Double(r) / Double(Self.rings - 1)
            let y = waist.y - f * length
            // Where each leg's axis crosses this height, on its hip, knee, ankle line; above the hip, the hip.
            func leg(_ hip: SIMD3<Double>, _ knee: SIMD3<Double>, _ ankle: SIMD3<Double>) -> SIMD3<Double> {
                func cut(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double>? {
                    guard (a.y - y) * (b.y - y) <= 0, abs(a.y - b.y) > 1e-9 else { return nil }
                    return a + (b - a) * ((a.y - y) / (a.y - b.y))
                }
                if y >= hip.y { return SIMD3(hip.x, y, hip.z) }
                if let p = cut(hip, knee) ?? cut(knee, ankle) { return p }
                return SIMD3(ankle.x, y, ankle.z)
            }
            let l = leg(legs.hips.left, legs.knees.left, legs.ankles.left)
            let rr = leg(legs.hips.right, legs.knees.right, legs.ankles.right)
            let between = (l + rr) / 2
            // The centre eases from over the pelvis to between the legs, and the ring holds both legs inside it.
            let s = f * f * (3 - 2 * f)
            var centre = waist + (between - waist) * s
            centre.y = y
            let radius = Self.waistRadius + (Self.hemRadius - Self.waistRadius) * f
            centres.append(centre)
            // The slit parts where her right leg would push the cloth inside it out: the run of directions round
            // her right half whose point at the ring's radius sits within `clearance` of her right thigh or shin.
            var opening: ClosedRange<Double>? = nil
            if slit, (1 - f) * length <= Self.slitLength + 1e-9 {
                var pushed: [Double] = []
                for i in 0...180 {
                    let a = Self.slitAngle - Double.pi / 2 + Double.pi * Double(i) / 180
                    let o = Self.outside(centre + (side * cos(a) + front * sin(a)) * radius, legs)
                    if o.gap < Self.clearance, o.segment >= 2 { pushed.append(a) }
                }
                if let lo = pushed.min(), let hi = pushed.max() {
                    opening = min(lo, Self.slitAngle)...max(hi, Self.slitAngle)
                }
                // A slit opens from its top down, so it is never narrower than the ring above it.
                if let above = openings.last ?? nil {
                    opening = min(opening?.lowerBound ?? above.lowerBound, above.lowerBound)...max(opening?.upperBound ?? above.upperBound, above.upperBound)
                }
            }
            openings.append(opening)
            for k in 0..<Self.segments {
                // Round from the seam; where the seam has parted, the cloth that lay over the opening gathers at
                // its edges, the front panel's at the opening's front edge and the back panel's at its back.
                var a = Self.slitAngle + 2 * Double.pi * Double(k) / Double(Self.segments - 1)
                if let o = opening {
                    if a - Self.slitAngle > 2 * Double.pi - (Self.slitAngle - o.lowerBound) {
                        a = o.lowerBound + 2 * Double.pi
                    } else if a - Self.slitAngle < o.upperBound - Self.slitAngle {
                        a = o.upperBound
                    }
                }
                let out = side * cos(a) + front * sin(a)
                func clear(_ reach: Double) -> Bool { Self.outside(centre + out * reach, legs).gap >= Self.clearance }
                // Out from the centre until clear of every leg (at most 1 m, far past any leg), then back in.
                var reach = radius
                if !clear(reach) {
                    var inside = reach
                    while !clear(reach), reach < radius + 1 { inside = reach; reach += Self.marchStep }
                    for _ in 0..<6 {
                        let mid = (inside + reach) / 2
                        if clear(mid) { reach = mid } else { inside = mid }
                    }
                }
                var caughtHere = false
                if let partner {
                    func clearOfHim(_ reach: Double) -> Bool {
                        Self.outside(centre + out * reach, partner).gap >= Self.clearance
                    }
                    if !clearOfHim(reach) {
                        // In toward her centre, a step at a time, while the cloth stays clear of her.
                        var at = reach, found = false
                        while at - Self.pressStep >= 0, clear(at - Self.pressStep) {
                            at -= Self.pressStep
                            if clearOfHim(at) { found = true; break }
                        }
                        if found {
                            var inside = at + Self.pressStep
                            for _ in 0..<6 {
                                let mid = (at + inside) / 2
                                if clearOfHim(mid) && clear(mid) { at = mid } else { inside = mid }
                            }
                        } else {
                            pinned += 1
                        }
                        caughtHere = !found
                        reach = at
                    }
                }
                let p = centre + out * reach
                positions.append(p)
                caught.append(caughtHere)
                var n = p - centre
                n.y = 0
                normals.append(simd_length(n) > 1e-9 ? simd_normalize(n) : out)
            }
        }
        // No column longer than the cloth: where one runs out, its point sits that far along the segment it
        // runs out in, or, where that point would be inside a leg, back at the vertex above; the column's lower
        // vertices gather there.
        if let cloth {
            for k in 0..<Self.segments {
                var used = 0.0
                for r in 1..<Self.rings {
                    let i = r * Self.segments + k, above = i - Self.segments
                    let d = simd_distance(positions[i], positions[above])
                    guard used + d > cloth + 1e-9 else {
                        used += d
                        continue
                    }
                    let p = positions[above] + (positions[i] - positions[above]) * (max(cloth - used, 0) / max(d, 1e-12))
                    let clear = Self.outside(p, legs).gap >= Self.clearance
                        && (partner.map { Self.outside(p, $0).gap >= Self.clearance } ?? true)
                    pinned += (clear ? 0 : caught[above] ? 1 : 0) - (caught[i] ? 1 : 0)
                    caught[i] = clear ? false : caught[above]
                    positions[i] = clear ? p : positions[above]
                    used = cloth
                }
            }
        }
        self.positions = positions
        self.normals = normals
        self.centres = centres
        self.pinned = pinned
        self.openings = openings
    }

    /// The waist to hem length for a dancer whose legs stand in the bind pose with `thigh` from hip to knee.
    public static func length(thigh: Double) -> Double { waistAbovePelvis + thigh + hemBelowKnee }

    /// The closest point to `p` on segment `a` to `b`, and its fraction along it.
    public static func closest(_ p: SIMD3<Double>, _ a: SIMD3<Double>, _ b: SIMD3<Double>) -> (SIMD3<Double>, Double) {
        let ab = b - a, l2 = simd_length_squared(ab)
        guard l2 > 1e-12 else { return (a, 0) }
        let t = min(max(simd_dot(p - a, ab) / l2, 0), 1)
        return (a + ab * t, t)
    }

    /// How far `p` sits outside the leg capsules of `legs` (negative inside), and which segment is nearest.
    public static func outside(_ p: SIMD3<Double>, _ legs: Legs) -> (gap: Double, segment: Int) {
        var best = (gap: Double.infinity, segment: -1)
        for (i, c) in legs.capsules.enumerated() {
            let (q, t) = closest(p, c.a, c.b)
            let gap = simd_length(p - q - c.back * radius(c.offset, t)) - radius(c.profile, t)
            if gap < best.gap { best = (gap, i) }
        }
        return best
    }
}
