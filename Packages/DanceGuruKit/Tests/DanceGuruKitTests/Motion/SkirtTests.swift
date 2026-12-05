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
    func legs(_ seq: PracticeSequence, _ beat: Double) -> Skirt.Legs {
        let d = solver.dimensions
        var pose: [Role: BodyPose] = [:]
        for role in Role.allCases {
            pose[role] = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: role), to: HumanRig.for(role),
                                             solverAnkleHeight: d.ankleHeight)
        }
        func legs(_ role: Role) -> PoseDetail.Legs {
            let r = HumanRig.for(role)
            return PoseDetail.Legs(foot: FootShape(ankleHeight: r.ankleHeight), thigh: r.thigh, shin: r.shin)
        }
        let g = PoseDetail.grounded(leader: pose[.leader]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                                    legs: legs(.leader), follower: pose[.follower]!,
                                    PoseDetail.at(sequence: seq, atBeat: beat, role: .follower), legs: legs(.follower),
                                    style: seq.style)
        return Skirt.Legs(g.follower.pose)
    }

    @Test func meshHasItsRingsAndFaces() {
        let seq = PracticeSequence.single(try! #require(Self.library.first { $0.id == "tango.pause" }))
        let skirt = Skirt(legs(seq, 0), length: Skirt.length(thigh: rig.thigh))
        #expect(skirt.positions.count == Skirt.rings * Skirt.segments)
        #expect(skirt.normals.count == skirt.positions.count)
        let whole = Skirt.indices(slit: false), slit = Skirt.indices(slit: true)
        #expect(whole.count == 2 * 6 * (Skirt.rings - 1) * Skirt.segments)
        #expect(whole.allSatisfy { Int($0) < skirt.positions.count })
        // The slit leaves out a run of faces on her right, from the third ring down.
        let open = (whole.count - slit.count) / 12
        print("SKIRT slit leaves out \(open) faces")
        #expect(open > 0 && open % (Skirt.rings - 1 - Skirt.slitFromRing) == 0)
    }

    /// Standing still the hem is a level ring of `hemRadius` about the point between her feet, just below her
    /// knees, and the waist ring sits over the pelvis.
    @Test func hemHangsLevelBelowTheKnees() throws {
        let seq = PracticeSequence.single(try #require(Self.library.first { $0.id == "tango.pause" }))
        let l = legs(seq, 0)
        let skirt = Skirt(l, length: Skirt.length(thigh: rig.thigh))
        let hem = Array(skirt.positions.suffix(Skirt.segments))
        let centre = hem.reduce(SIMD3<Double>(), +) / Double(hem.count)
        let radii = hem.map { simd_length(SIMD2($0.x - centre.x, $0.z - centre.z)) }
        print("SKIRT hem radius \(radii.min()!) to \(radii.max()!), height \(centre.y), knees \(l.knees.left.y)")
        #expect(abs(radii.min()! - Skirt.hemRadius) < 0.01 && abs(radii.max()! - Skirt.hemRadius) < 0.01)
        #expect(hem.allSatisfy { abs($0.y - centre.y) < 1e-9 })
        #expect(centre.y < min(l.knees.left.y, l.knees.right.y) - 0.03)
        let waist = Array(skirt.positions.prefix(Skirt.segments))
        let w = waist.reduce(SIMD3<Double>(), +) / Double(waist.count)
        #expect(simd_length(SIMD2(w.x - l.pelvis.x, w.z - l.pelvis.z)) < 0.01)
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
}
