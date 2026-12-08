import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// The open embrace figures keep the open embrace's space between the chests (DG-179): "about 4 to 6 inches"
/// (tangotopics.com/topics-dictionary/open-embrace/, research R9 in agent-notes/research-r13.md), 0.1016 to
/// 0.1524 m. Every figure starts and ends in the shared close hold, so each opens on its first steps and closes
/// on a late one (scripts/content/open_embrace.py); the band holds where a movement settles in between.
@Suite("Open embrace distance")
struct OpenEmbraceDistanceTests {
    let solver = CouplePoseSolver()

    /// 4 to 6 inches.
    static let band = 0.1016...0.1524

    /// The sanguchito stands nearer, in the lower sourced reading: "one to two inches" (Keith on Tango-L, research T12),
    /// taken from 0.025 m up to where tangotopics' "about 4 to 6 inches" begins (main's ruling, 2026-12-08). Her chest
    /// stays turned from him there, so at the full distance his right hand rides round the front of her back; the
    /// distance is the one where his hand reaches (SAND_APART in author_steps_sacada.py,
    /// HumanRigTests.handsRestOnThePartnersBack).
    static let bands: [String: ClosedRange<Double>] = ["tango.sanguchito": 0.025...0.1016]

    /// The movements of each open figure that settle in the open embrace, by index: the generator's open
    /// movements (open_embrace.apply in author_steps.py and author_steps_sacada.py) and every movement of the open
    /// embrace lesson (author_lesson_open.py).
    static let settled: [String: [Int]] = [
        "tango.ochos.back": [0, 1],
        "vals.ochos.back": [0, 1],
        "tango.ochos.forward": [0, 1],
        "tango.parada": [0, 1, 2, 3],
        "tango.sacada": [0, 1, 2, 3, 4],
        "tango.sanguchito": [1, 2, 3, 4, 5],
        "tango.lesson.embrace.open": [0, 1, 2, 3, 4],
    ]

    /// Settled poses where his weight stands against her foot, so his body comes into her space and the model,
    /// which puts the pelvis over the weighted foot, brings the chests together: the sacada step and the
    /// sanguchito's sandwich, his weight on the outside and then the inside of her left foot. Measured upright
    /// (2026-12-08, agent-notes/content-r14.md, with body-r14's lean): sacada movement 2, chests overlapping 0.020 m;
    /// sanguchito movement 3, overlapping 0.015 m. Sanguchito movement 2 (his weight outside her foot) reads 0.045 m,
    /// inside its band. Her back step on movement 1
    /// sets both sandwich distances, and moving it out far enough for movement 2 puts movement 1 over the band. DEFER(DG-179), main's ruling Q2.
    static let contact: Set<String> = ["tango.sacada 2", "tango.sanguchito 3"]

    /// The chest ellipse (`HumanRig.chest`) at seven heights from 0.30 m below the shoulders to the shoulders, each
    /// ring turned by the pose's lean as the upper body is (`HumanRetarget.leaned`), flattened onto the floor.
    static func chest(_ b: BodyPose, _ rig: HumanRig) -> [[SIMD2<Double>]] {
        let fwd = HumanRetarget.forward(yaw: b.torsoYaw), right = simd_cross(fwd, SIMD3(0, 1, 0))
        let hips = (b.leftHip + b.rightHip) / 2
        return (0...6).map { k in
            let c = hips + SIMD3(0, rig.shoulderHeight - 0.30 + 0.05 * Double(k), 0) + fwd * rig.chest.forward
            return (0..<120).map { i in
                let t = Double(i) * 2 * .pi / 120
                let p = c + right * (rig.chest.halfWidth * cos(t)) + fwd * (rig.chest.halfDepth * sin(t))
                let q = HumanRetarget.leaned(p, b, rig: rig)
                return SIMD2(q.x, q.z)
            }
        }
    }

    static func inside(_ p: SIMD2<Double>, _ ring: [SIMD2<Double>]) -> Bool {
        var odd = false
        var j = ring.count - 1
        for i in ring.indices {
            let a = ring[i], b = ring[j]
            if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { odd.toggle() }
            j = i
        }
        return odd
    }

    /// The space between the two chests: the least distance between rings at the same height below each
    /// partner's shoulders, or, where one ring reaches inside the other (the chests overlap), minus the deepest
    /// such point's distance to the other ring.
    static func gap(leader: BodyPose, follower: BodyPose) -> Double {
        let a = chest(leader, .leader), b = chest(follower, .follower)
        var m = Double.infinity, depth = 0.0
        for (ra, rb) in zip(a, b) {
            for (x, y) in [(ra, rb), (rb, ra)] {
                for p in x where inside(p, y) { depth = max(depth, y.map { simd_distance(p, $0) }.min()!) }
            }
            for p in ra { for q in rb { m = min(m, simd_distance(p, q)) } }
        }
        return depth > 0 ? -depth : m
    }

    func gap(_ seq: PracticeSequence, atBeat beat: Double) -> Double {
        let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .for(.leader),
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .for(.follower),
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        return Self.gap(leader: l, follower: f)
    }

    /// Every bundled open embrace figure and lesson is listed, so a new one cannot skip the check.
    @Test func everyOpenFigureIsMeasured() {
        let open = CouplePoseSolverTests.library.filter { $0.embrace == .open }.map(\.id)
        #expect(Set(open) == Set(Self.settled.keys))
    }

    /// At the end of each open movement the chests stand 4 to 6 inches apart.
    @Test(arguments: settled.keys.sorted())
    func settledPosesKeepTheOpenEmbraceGap(_ id: String) throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == id }, "\(id) is not bundled")
        let seq = PracticeSequence.single(step)
        for k in try #require(Self.settled[id]) {
            let beat = step.movements[k].endBeat
            let g = gap(seq, atBeat: beat)
            print("OPEN-GAP \(id) movement \(k) beat \(beat): \(String(format: "%.4f", g)) m")
            if Self.contact.contains("\(id) \(k)") {
                withKnownIssue("DG-179: his weight against her foot brings the chests together") {
                    #expect((Self.bands[id] ?? Self.band).contains(g), "\(id) movement \(k) beat \(beat): chests \(g) m apart")
                }
            } else {
                #expect((Self.bands[id] ?? Self.band).contains(g), "\(id) movement \(k) beat \(beat): chests \(g) m apart")
            }
        }
    }

    /// Between the first and the last settled open pose the chests never overlap; real chests cannot. Mid step the
    /// gap breathes outside the band (her step leaves before his arrives, her ocho crosses in front of him on a
    /// chord), so only its least and greatest values are printed, with their beats. The contact poses above are
    /// held through the movements either side of them.
    @Test(arguments: settled.keys.sorted())
    func chestsNeverOverlapInTheOpenPart(_ id: String) throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == id }, "\(id) is not bundled")
        let seq = PracticeSequence.single(step)
        let ks = try #require(Self.settled[id])
        let from = step.movements[ks.first!].endBeat, to = step.movements[ks.last!].endBeat
        var least = (Double.infinity, 0.0), most = (-Double.infinity, 0.0)
        var beat = from
        while beat <= to + 1e-9 {
            let g = gap(seq, atBeat: beat)
            if g < least.0 { least = (g, beat) }
            if g > most.0 { most = (g, beat) }
            let k = step.movements.firstIndex { beat <= $0.endBeat + 1e-9 } ?? 0
            let held = (k - 1...k + 1).contains { Self.contact.contains("\(id) \($0)") }
            if held {
                withKnownIssue("DG-179: his weight against her foot brings the chests together", isIntermittent: true) {
                    #expect(g >= 0, "\(id) chests overlap \(g) m at beat \(beat)")
                }
            } else {
                #expect(g >= 0, "\(id) chests overlap \(g) m at beat \(beat)")
            }
            beat += 0.05
        }
        print("OPEN-GAP-RANGE \(id) beats \(from) to \(to): least \(String(format: "%.4f", least.0)) at \(String(format: "%.2f", least.1)), most \(String(format: "%.4f", most.0)) at \(String(format: "%.2f", most.1))")
    }
}
