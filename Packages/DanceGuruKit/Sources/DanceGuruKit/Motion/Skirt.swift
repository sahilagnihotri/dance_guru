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
/// other sizes are NOT FROM A SOURCE: drawing values for a knee length flared tango skirt. How it looks is
/// Sahil's check on screen (DG-154).
public struct Skirt: Sendable {
    /// Rings from the waist to the hem, and vertices round each ring.
    public static let rings = 12, segments = 36
    /// Waist height over the pelvis joint, metres.
    public static let waistAbovePelvis = 0.10
    /// The hem's drop below the knee joints in the bind pose, metres.
    public static let hemBelowKnee = 0.08
    /// Radius at the waist and at the hem, metres.
    public static let waistRadius = 0.15, hemRadius = 0.30
    /// Leg radii along each bone, (fraction from its top joint, metres), straight lines between: the measured
    /// farthest vertex in each tenth was thigh 0.132, 0.133, 0.129, 0.123, 0.115, 0.105, 0.088, 0.075 from
    /// 0.1 to 0.9, shin 0.089, 0.110, 0.113, 0.111 from 0.1 to 0.5 (the calf behind the bone).
    public static let thighProfile: [(t: Double, r: Double)] = [(0, 0.136), (0.4, 0.134), (0.7, 0.108), (1, 0.08)]
    public static let shinProfile: [(t: Double, r: Double)] = [(0, 0.092), (0.2, 0.115), (1, 0.115)]
    /// The leader's legs, measured the same way (HumanFigureTests.skirtCapsulesHoldHerLegs for the leader,
    /// 2026-12-05): thigh 0.127, 0.128, 0.125, 0.118, 0.106, 0.099, 0.094, 0.091 from 0.1 to 0.9, shin 0.091,
    /// 0.108, 0.113, 0.102 from 0.1 to 0.5.
    public static let leaderThighProfile: [(t: Double, r: Double)] = [(0, 0.132), (0.4, 0.13), (0.7, 0.108), (1, 0.092)]
    public static let leaderShinProfile: [(t: Double, r: Double)] = [(0, 0.095), (0.2, 0.115), (1, 0.115)]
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

        public init(pelvis: SIMD3<Double>, hips: (left: SIMD3<Double>, right: SIMD3<Double>),
                    knees: (left: SIMD3<Double>, right: SIMD3<Double>),
                    ankles: (left: SIMD3<Double>, right: SIMD3<Double>), role: Role = .follower) {
            self.pelvis = pelvis
            self.hips = hips
            self.knees = knees
            self.ankles = ankles
            self.role = role
        }

        /// The legs of a solved or refitted pose.
        public init(_ pose: BodyPose, role: Role = .follower) {
            self.init(pelvis: pose.pelvis, hips: (pose.leftHip, pose.rightHip), knees: (pose.leftKnee, pose.rightKnee),
                      ankles: (pose.leftFoot, pose.rightFoot), role: role)
        }

        /// Each leg's bones with their radius profiles: left thigh, left shin, right thigh, right shin.
        var capsules: [(a: SIMD3<Double>, b: SIMD3<Double>, profile: [(t: Double, r: Double)])] {
            let thigh = role == .leader ? Skirt.leaderThighProfile : Skirt.thighProfile
            let shin = role == .leader ? Skirt.leaderShinProfile : Skirt.shinProfile
            return [(hips.left, knees.left, thigh), (knees.left, ankles.left, shin),
                    (hips.right, knees.right, thigh), (knees.right, ankles.right, shin)]
        }
    }

    /// Vertex positions, ring by ring from the waist, `segments` per ring; and outward normals.
    public var positions: [SIMD3<Double>]
    public var normals: [SIMD3<Double>]
    /// Each ring's centre, waist first.
    public var centres: [SIMD3<Double>]
    /// Vertices left inside the partner's legs because no point on their line clears both dancers.
    public var pinned: Int
    /// The step a vertex takes in toward her centre when his leg presses it, metres; the last is then halved
    /// six times.
    public static let pressStep = 0.01

    /// The slit, for the dresses cut away on her right leg (DG-63): no cloth from `slitFromRing` down to the hem
    /// between these angles round the ring, which run from her left (0) through her front (pi / 2) to her right
    /// (pi). Drawing values, unsourced: wide enough that her right thigh shows from in front.
    public static let slitAngles = 0.25 * Double.pi...1.10 * Double.pi
    public static let slitFromRing = 2

    /// Triangles, outside faces then the same faces wound the other way so the inside shows from below. With
    /// `slit` the faces in the slit are left out.
    public static func indices(slit: Bool) -> [UInt32] {
        var out: [UInt32] = []
        for r in 0..<(rings - 1) {
            for s in 0..<segments {
                let mid = 2 * Double.pi * (Double(s) + 0.5) / Double(segments)
                if slit, r >= slitFromRing, slitAngles.contains(mid) { continue }
                let a = UInt32(r * segments + s), b = UInt32(r * segments + (s + 1) % segments)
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
    public init(_ legs: Legs, partner: Legs? = nil, length: Double) {
        let up = SIMD3<Double>(0, 1, 0)
        let waist = legs.pelvis + up * Self.waistAbovePelvis
        // The ring's zero angle points along her left, so the seam turns with her hips, not with the world.
        var across = legs.hips.left - legs.hips.right
        across.y = 0
        let side = simd_length(across) > 1e-9 ? simd_normalize(across) : SIMD3<Double>(1, 0, 0)
        let front = simd_cross(side, up)
        var positions: [SIMD3<Double>] = [], normals: [SIMD3<Double>] = [], centres: [SIMD3<Double>] = []
        var pinned = 0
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
            for k in 0..<Self.segments {
                let a = 2 * Double.pi * Double(k) / Double(Self.segments)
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
                        reach = at
                    }
                }
                let p = centre + out * reach
                positions.append(p)
                var n = p - centre
                n.y = 0
                normals.append(simd_length(n) > 1e-9 ? simd_normalize(n) : out)
            }
        }
        self.positions = positions
        self.normals = normals
        self.centres = centres
        self.pinned = pinned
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
            let gap = simd_length(p - q) - radius(c.profile, t)
            if gap < best.gap { best = (gap, i) }
        }
        return best
    }
}
