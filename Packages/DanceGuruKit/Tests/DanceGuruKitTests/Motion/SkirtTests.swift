import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// DG-38, DG-68: the follower's skirt mesh.
@Suite("Skirt")
struct SkirtTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []
    let solver = CouplePoseSolver()
    let rig = HumanRig.for(.follower)

    /// The follower's drawn legs at `beat`: refitted to her rig and grounded with her partner, as the app draws them.
    func legs(_ seq: PracticeSequence, _ beat: Double) -> Skirt.Legs { both(seq, beat).her }

    /// Both dancers' drawn legs at `beat`.
    func both(_ seq: PracticeSequence, _ beat: Double) -> (her: Skirt.Legs, his: Skirt.Legs) {
        let d = solver.dimensions
        var pose: [Role: BodyPose] = [:]
        for role in Role.allCases {
            pose[role] = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: role), to: HumanRig.for(role),
                                             solverAnkleHeight: d.ankleHeight)
        }
        func legs(_ role: Role) -> PoseDetail.Legs {
            let r = HumanRig.for(role)
            return r.legs
        }
        let g = PoseDetail.grounded(leader: pose[.leader]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                                    legs: legs(.leader), follower: pose[.follower]!,
                                    PoseDetail.at(sequence: seq, atBeat: beat, role: .follower), legs: legs(.follower),
                                    style: seq.style)
        return (Skirt.Legs(g.follower.pose), Skirt.Legs(g.leader.pose, role: .leader))
    }

    @Test func meshHasItsRingsAndFaces() {
        let seq = PracticeSequence.single(try! #require(Self.library.first { $0.id == "tango.pause" }))
        let skirt = Skirt(legs(seq, 0), length: Skirt.length(thigh: rig.thigh))
        #expect(skirt.positions.count == Skirt.rings * Skirt.segments)
        #expect(skirt.normals.count == skirt.positions.count)
        let faces = Skirt.indices()
        // Every column but the seam, each face both ways round.
        #expect(faces.count == 2 * 6 * (Skirt.rings - 1) * (Skirt.segments - 1))
        #expect(faces.allSatisfy { Int($0) < skirt.positions.count })
    }

    /// The share of her right and left thighs, from the slit's top down to the knee, that lies in the slit's
    /// opening: sample points all round each thigh's surface, each taken at the nearest ring and bare if its
    /// direction from that ring's centre falls inside the ring's opening.
    static func bare(_ skirt: Skirt, _ l: Skirt.Legs, length: Double) -> (right: Double, left: Double) {
        let up = SIMD3<Double>(0, 1, 0)
        var across = l.hips.left - l.hips.right
        across.y = 0
        let side = simd_normalize(across), front = simd_cross(side, up)
        let waist = skirt.centres[0].y, top = waist - length + Skirt.slitLength
        func share(_ hip: SIMD3<Double>, _ knee: SIMD3<Double>) -> Double {
            let axis = simd_normalize(knee - hip)
            var a = simd_cross(axis, up)
            if simd_length(a) < 1e-6 { a = side }
            a = simd_normalize(a)
            let b = simd_cross(axis, a)
            var n = 0, open = 0
            for i in 0...40 {
                let t = Double(i) / 40, c = hip + (knee - hip) * t
                for k in 0..<36 {
                    let th = 2 * Double.pi * Double(k) / 36
                    let p = c + (a * cos(th) + b * sin(th)) * Skirt.radius(Skirt.thighProfile, t)
                    guard p.y <= top else { continue }
                    n += 1
                    let r = (0..<Skirt.rings).min { abs(skirt.centres[$0].y - p.y) < abs(skirt.centres[$1].y - p.y) }!
                    guard let o = skirt.openings[r] else { continue }
                    let d = p - skirt.centres[r]
                    var ang = atan2(simd_dot(d, front), simd_dot(d, side))
                    if ang < 0 { ang += 2 * Double.pi }
                    if o.contains(ang) { open += 1 }
                }
            }
            return n == 0 ? 0 : Double(open) / Double(n)
        }
        return (share(l.hips.right, l.knees.right), share(l.hips.left, l.knees.left))
    }

    /// The stride (R8, DG-63): at tango.parada beat 4, her right leg stepped forward round his foot (the right
    /// ankle 0.37 m ahead of the left, measured), her right thigh shows through the slit's parted edges. The
    /// gate, a quarter of the thigh's surface below the slit's top bare, is set from that pose: measured
    /// 2026-12-07 at 0.486; the most in the library, every 0.25 beat, was 0.541 (tango.giro.right beat 6). Sewn
    /// shut (`slit: false`, the edges held together) the same pose shows nothing and fails the gate.
    @Test func slitShowsHerRightThighInAStride() throws {
        let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == "tango.parada" }))
        let l = legs(seq, 4), length = Skirt.length(thigh: rig.thigh)
        let open = Self.bare(Skirt(l, length: length, slit: true), l, length: length)
        let shut = Self.bare(Skirt(l, length: length, slit: false), l, length: length)
        print("SLIT stride tango.parada beat 4: right thigh \(open.right) bare, left \(open.left); sewn shut \(shut.right)")
        #expect(open.right > Self.strideShows, "her right thigh does not show in the stride")
        #expect(shut.right <= Self.strideShows, "the sewn shut slit shows her thigh")
    }

    /// The share of her right thigh below the slit's top that must be bare in the stride.
    static let strideShows = 0.25

    /// Standing (tango.pause beat 0) the seam stays closed: neither thigh shows.
    @Test func slitStaysShutStanding() throws {
        let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == "tango.pause" }))
        let l = legs(seq, 0), length = Skirt.length(thigh: rig.thigh)
        let skirt = Skirt(l, length: length, slit: true)
        let b = Self.bare(skirt, l, length: length)
        print("SLIT standing: right \(b.right), left \(b.left), open rings \(skirt.openings.compactMap { $0 }.count)")
        #expect(b.right == 0 && b.left == 0)
    }

    /// Standing still the hem is a ring of `hemRadius` about the point between her feet, level but where her knees
    /// push the cloth out (`clothNeverStretches`), and the waist ring
    /// sits over the pelvis. The hem falls where tango skirts do (R8): 0.12 to 0.22 m below the knee on the
    /// ANSUR II female means, 0.13 to 0.25 m scaled to her rig.
    @Test func hemHangsLevelBelowTheKnees() throws {
        let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == "tango.pause" }))
        let l = legs(seq, 0)
        let skirt = Skirt(l, length: Skirt.length(thigh: rig.thigh))
        let hem = Array(skirt.positions.suffix(Skirt.segments))
        let centre = hem.reduce(SIMD3<Double>(), +) / Double(hem.count)
        let radii = hem.map { simd_length(SIMD2($0.x - centre.x, $0.z - centre.z)) }
        let below = min(l.knees.left.y, l.knees.right.y) - hem.map(\.y).min()!
        print("SKIRT hem radius \(radii.min()!) to \(radii.max()!), height \(hem.map(\.y).min()!), knees \(l.knees.left.y), \(below) m below the lower knee")
        #expect(abs(radii.min()! - Skirt.hemRadius) < 0.01 && abs(radii.max()! - Skirt.hemRadius) < 0.01)
        // Her knees, a little bent standing, push the front of the skirt out, so the cloth there runs out up to
        // 14 mm above the ring (DG-154, measured 2026-12-08); the rest hangs level at the ring.
        let ring = hem.map(\.y).min()!, rise = hem.map(\.y).max()! - ring
        print("SKIRT standing hem rises \(rise) m over the ring at most, \(hem.filter { $0.y - ring < 1e-9 }.count) of \(hem.count) on it")
        #expect(rise < 0.02, "the hem rises \(rise) m standing")
        #expect(hem.filter { $0.y - ring < 1e-9 }.count >= Skirt.segments / 3, "most of the hem hangs at the ring")
        #expect(below >= 0.13 && below <= 0.25, "hem \(below) m below the knee")
        let waist = Array(skirt.positions.prefix(Skirt.segments))
        let w = waist.reduce(SIMD3<Double>(), +) / Double(waist.count)
        #expect(simd_length(SIMD2(w.x - l.pelvis.x, w.z - l.pelvis.z)) < 0.01)
    }

    /// DG-154: the cloth does not stretch. In the deepest stride of the library (tango.parada beat 4, her hem
    /// lowest of every half beat, measured on screen 2026-12-08) the level hem ring made the cloth 1.069 m long
    /// down the column over her back leg, against a 0.700 m skirt. Every column is now no longer than the same
    /// column over her legs straightened (`Skirt.cloth`), so the hem rides up where her legs push the cloth out; standing the
    /// skirt hangs as before.
    @Test func clothNeverStretches() throws {
        let length = Skirt.length(thigh: rig.thigh)
        for (id, beat) in [("tango.parada", 4.0), ("tango.walk", 5.95), ("tango.giro.right", 6.0), ("tango.pause", 0.0)] {
            let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == id }))
            let (l, his) = both(seq, beat)
            let cloth = Skirt.cloth(l, length: length)
            for slit in [false, true] {
                let columns = Skirt(l, partner: his, length: length, slit: slit).columnLengths
                let free = Skirt(l, partner: his, length: length, slit: slit, cloth: nil).columnLengths
                let worst = columns.max()! - cloth
                print("SKIRT-CLOTH \(id) beat \(beat) slit \(slit): columns \(columns.min()!) to \(columns.max()!), cloth \(cloth), worst over \(worst); stretched it was \(free.max()!)")
                #expect(worst <= 1e-9, "\(id) beat \(beat): a column \(worst) m longer than its cloth")
            }
        }
    }

    /// Through a walk and a giro (and the ballroom walks and a traspie), every 0.05 beat, no vertex of the skirt
    /// is inside either of her legs: each sits at least `clearance` outside every thigh and shin.
    @Test func neverCutsTheLegs() throws {
        var worst = (gap: Double.infinity, at: ""), frames = 0
        for id in ["tango.walk", "tango.giro.left", "ballroom.tango.walks", "milonga.traspie"] {
            let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == id }))
            var beat = 0.0
            while beat <= seq.durationBeats {
                let l = legs(seq, beat)
                let skirt = Skirt(l, length: Skirt.length(thigh: rig.thigh))
                for (i, p) in skirt.positions.enumerated() {
                    let o = Skirt.outside(p, l)
                    if o.gap < worst.gap { worst = (o.gap, "\(id) beat \(beat) vertex \(i) segment \(o.segment)") }
                }
                frames += 1
                beat += 0.05
            }
        }
        print("SKIRT \(frames) frames, closest to a leg \(worst.gap) m at \(worst.at)")
        #expect(frames > 200)
        #expect(worst.gap >= Skirt.clearance - 1e-9, "\(worst.gap) m at \(worst.at)")
    }

    /// DG-169: with his legs passed in, through close, ballroom and giro frames every 0.05 beat, no vertex is
    /// inside her legs, and every vertex is clear of his legs unless no point further in on its line clears her
    /// (the two bodies meet there and the cloth is caught between them, `pinned`).
    @Test func clearsHisLegsWhereThereIsRoom() throws {
        var frames = 0, vertices = 0, pinned = 0, caught = 0
        var worstHer = Double.infinity, worstHim = (gap: Double.infinity, at: "")
        for id in ["tango.lesson.embrace.close", "tango.walk", "tango.giro.left", "ballroom.tango.walks",
                   "ballroom.tango.promenade", "ballroom.tango.open.reverse.turn"] {
            let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == id }))
            var beat = 0.0
            while beat <= seq.durationBeats {
                let (her, his) = both(seq, beat)
                let skirt = Skirt(her, partner: his, length: Skirt.length(thigh: rig.thigh))
                pinned += skirt.pinned
                for (i, p) in skirt.positions.enumerated() {
                    worstHer = min(worstHer, Skirt.outside(p, her).gap)
                    let him = Skirt.outside(p, his).gap
                    vertices += 1
                    guard him < Skirt.clearance - 1e-9 else { continue }
                    // A vertex gathered where its column ran out of cloth (DG-154) is the vertex it gathered to.
                    var at = i
                    while at >= Skirt.segments, skirt.positions[at - Skirt.segments] == p { at -= Skirt.segments }
                    let centre = skirt.centres[at / Skirt.segments]
                    var ray = p - centre
                    ray.y = 0
                    let inward = p - simd_normalize(ray) * Skirt.pressStep
                    if Skirt.outside(inward, her).gap >= Skirt.clearance && simd_length(ray) >= Skirt.pressStep {
                        if him < worstHim.gap { worstHim = (him, "\(id) beat \(beat) vertex \(i)") }
                    } else {
                        caught += 1
                    }
                }
                frames += 1
                beat += 0.05
            }
        }
        print("SKIRT-PARTNER \(frames) frames, \(vertices) vertices, \(caught) caught between the bodies (pinned \(pinned)), closest to her \(worstHer), worst inside him with room \(worstHim)")
        #expect(frames > 500)
        #expect(worstHer >= Skirt.clearance - 1e-9)
        #expect(worstHim.gap == .infinity, "a vertex \(worstHim.gap) m from his leg with room to move in: \(worstHim.at)")
        #expect(caught == pinned)
    }
}
