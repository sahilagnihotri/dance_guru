import Foundation
import Testing
@testable import DanceGuruKit

/// The body across the boundary between two figures in a sequence (DG-108 rank 6). A walk that runs
/// into another walk keeps going; a figure that ends at rest, or a next figure that starts with a
/// pause, still settles there.
@Suite("Body path across figure boundaries")
struct BodyPathBoundaryTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []
    let solver = CouplePoseSolver()
    static let h = 0.001

    /// Generated sequences covering every style, both levels and several seeds.
    static func sequences() throws -> [PracticeSequence] {
        var out: [PracticeSequence] = []
        for style in Style.allCases {
            for level in [Level.beginner, .intermediate] {
                for seed in UInt64(0)..<8 {
                    out.append(try SequenceGenerator.generate(
                        SequenceRequest(style: style, level: level, phrases: 2, seed: seed), library: library))
                }
            }
        }
        return out
    }

    /// The body's floor point (pelvis plus the lean's hips back distance) in the couple frame.
    func floor(_ seq: PracticeSequence, _ beat: Double, _ role: Role) -> SIMD2<Double> {
        let b = solver.pose(sequence: seq, atBeat: beat, role: role)
        let p = b.pelvis + HumanRetarget.forward(yaw: b.torsoYaw) * Embrace.hipsBack(lean: b.torsoLean)
        return SIMD2(p.x, -p.z)
    }

    /// The body's speed just before and just after `beat`, each from two samples on its own side, so a
    /// sub millimetre seam between two figures' poses does not read as speed.
    func speeds(_ seq: PracticeSequence, _ beat: Double, _ role: Role) -> (before: Double, after: Double) {
        let h = Self.h
        let vb = (floor(seq, beat - h, role) - floor(seq, beat - 3 * h, role)) / (2 * h)
        let va = (floor(seq, beat + 3 * h, role) - floor(seq, beat + h, role)) / (2 * h)
        return (Self.length(vb), Self.length(va))
    }

    /// The body keys of a placed step on the sequence floor.
    static func keys(_ p: PlacedStep, _ role: Role) -> [(beat: Double, floor: SIMD2<Double>)] {
        CouplePoseSolver.bodyKeys(p.step, role: role).map { (p.startBeat + $0.beat, p.world($0.floor)) }
    }

    struct Boundary {
        let seq: PracticeSequence
        let beat: Double
        let role: Role
        /// The last chord of the figure before and the first chord of the one after, metres.
        let before: SIMD2<Double>, after: SIMD2<Double>
        let beforeBeats: Double, afterBeats: Double
        let id: String
    }

    static func boundaries() throws -> [Boundary] {
        try sequences().flatMap { boundaries(of: $0) }
    }

    static func boundaries(of seq: PracticeSequence) -> [Boundary] {
        var out: [Boundary] = []
        for i in seq.placed.indices.dropFirst() {
            let a = seq.placed[i - 1], b = seq.placed[i]
            for role in Role.allCases {
                let ka = keys(a, role), kb = keys(b, role)
                guard ka.count > 1, kb.count > 1 else { continue }
                let n = ka.count
                out.append(Boundary(seq: seq, beat: b.startBeat, role: role,
                                    before: ka[n - 1].floor - ka[n - 2].floor, after: kb[1].floor - kb[0].floor,
                                    beforeBeats: ka[n - 1].beat - ka[n - 2].beat, afterBeats: kb[1].beat - kb[0].beat,
                                    id: "\(a.step.id) > \(b.step.id) \(role)"))
            }
        }
        return out
    }

    static func length(_ v: SIMD2<Double>) -> Double { (v * v).sum().squareRoot() }

    /// A walk that does not close: the leader walks forward and the follower back, `steps` steps of
    /// 0.35 m, `beats` each. With `inStride` it starts where such a walk ended (left foot ahead and
    /// weighted), so walks chain into each other; otherwise it starts with the feet together. With
    /// `close` the last step closes the feet instead, so the figure ends at rest.
    static func walk(_ id: String, steps: Int, beats: Double = 2, inStride: Bool, close: Bool = false) throws -> Step {
        func pose(leftY: Double, rightY: Double, weight: String) -> String {
            let fw = weight == "left" ? "right" : "left"
            return """
            {"leader": {"left": {"pos": [-0.06, \(leftY)], "angle": 0}, "right": {"pos": [0.06, \(rightY)], "angle": 0},
                        "weight": "\(weight)", "torso": 0, "pivot": 0},
             "follower": {"left": {"pos": [0.06, \(rightY + 0.35)], "angle": 180},
                          "right": {"pos": [-0.06, \(leftY + 0.35)], "angle": 180},
                          "weight": "\(fw)", "torso": 180, "pivot": 0}}
            """
        }
        var left = inStride ? 0.35 : 0.0, right = 0.0
        let start = pose(leftY: left, rightY: right, weight: "left")
        var movements: [String] = []
        for i in 0..<steps {
            let movingRight = i % 2 == 0
            let last = close && i == steps - 1
            let ahead = max(left, right)
            if movingRight { right = last ? left : ahead + 0.35 } else { left = last ? right : ahead + 0.35 }
            let end = pose(leftY: left, rightY: right, weight: movingRight ? "right" : "left")
            var m = end
            m.removeLast()
            m += #", "start_beat": \#(Double(i) * beats), "beats": \#(beats), "cue": {"leader": "Walk", "follower": "Walk"}}"#
            movements.append(m)
        }
        let json = """
        {"schema_version": 1, "id": "\(id)", "dance": "tango", "style": "tango", "level": "beginner",
         "name": "\(id)", "embrace": "close", "reviewed": false, "teaching_notes": [],
         "start": \(start), "movements": [\(movements.joined(separator: ", "))]}
        """
        return try StepLibrary.decode(Data(json.utf8))
    }

    /// Three walking figures that do not close, then one that does: walk into walk into walk, then rest.
    static func walkChain() throws -> PracticeSequence {
        let first = try walk("test.walk.first", steps: 2, inStride: false)
        let more = try walk("test.walk.more", steps: 2, inStride: true)
        let closing = try walk("test.walk.close", steps: 3, inStride: true, close: true)
        let placed = SequenceGenerator.chain([first, more, more, closing])
        return PracticeSequence(style: .tango, placed: placed,
                                durationBeats: placed.last.map { $0.startBeat + $0.step.durationBeats } ?? 0)
    }

    /// The walk chain with the second walk placed turned 20 degrees to the left of the first (and the rest
    /// following on), so the two figures' frames disagree at the boundary between them.
    static func turnedWalkChain() throws -> PracticeSequence {
        let base = try walkChain()
        var placed = [base.placed[0]]
        for p in base.placed.dropFirst() {
            let prev = placed[placed.count - 1]
            let turn = placed.count == 1 ? 20.0 : prev.rotation
            let ended = prev.world(SequenceGenerator.centre(prev.step.end))
            let offset = ended - FootPlacement.rotate(SequenceGenerator.centre(p.step.start), by: turn)
            placed.append(PlacedStep(step: p.step, startBeat: p.startBeat, offset: offset, rotation: turn))
        }
        return PracticeSequence(style: .tango, placed: placed, durationBeats: base.durationBeats)
    }

    /// Where one walking figure runs into the next (each chord over 5 cm, headings within 60 degrees),
    /// the body passes the boundary at least half the mean speed of the two movements either side, on
    /// both sides of it. A body that stops at every boundary scores about 0.
    @Test func bodyCarriesFromAWalkIntoAWalk() throws {
        let seq = try Self.walkChain()
        var checked = 0, worst = Double.infinity
        for b in Self.boundaries(of: seq) {
            let la = Self.length(b.before), lc = Self.length(b.after)
            guard la > 0.05, lc > 0.05, (b.before * b.after).sum() / (la * lc) > 0.5 else { continue }
            let mean = 0.5 * (la / b.beforeBeats + lc / b.afterBeats)
            let s = speeds(seq, b.beat, b.role)
            let ratio = min(s.before, s.after) / mean
            worst = min(worst, ratio)
            #expect(ratio >= 0.5, "\(b.id) at beat \(b.beat): speed \(ratio) of the mean")
            checked += 1
        }
        #expect(checked == 6, "three walk into walk boundaries for each role, found \(checked)")
        print("BodyPathBoundary carry: \(checked) boundaries, worst ratio \(worst)")
    }

    /// The walk chain still comes to rest where its last figure closes, at the end of the sequence.
    @Test func walkChainSettlesAtItsClose() throws {
        let seq = try Self.walkChain()
        for role in Role.allCases {
            let s = speeds(seq, seq.durationBeats - 3 * Self.h, role)
            #expect(s.before < 0.02, "\(role) still moving at the close: \(s.before)")
        }
    }

    /// Where the next figure starts with a pause, or with a movement whose weight stays put, or where the
    /// sequence ends, the body settles: under 0.02 m per beat at that moment.
    @Test func bodySettlesWhereAFigureEndsAtRest() throws {
        var checked = 0
        for b in try Self.boundaries() where Self.length(b.after) < 0.001 {
            let s = speeds(b.seq, b.beat, b.role)
            #expect(max(s.before, s.after) < 0.02, "\(b.id) at beat \(b.beat) does not settle: \(s)")
            checked += 1
        }
        for seq in try Self.sequences() {
            for role in Role.allCases {
                let s = speeds(seq, seq.durationBeats - 3 * Self.h, role)
                #expect(s.before < 0.02, "sequence end, \(role)")
                checked += 1
            }
        }
        #expect(checked > 30)
    }

    /// The body's velocity and the torso's turn rate are continuous across every figure boundary, in the
    /// generated sequences and in the walk chain: the velocity just before and just after (each from two
    /// samples on its own side) differ by under 0.05 m per beat, the turn rate by under 5 degrees per beat.
    @Test func bodyVelocityIsContinuousAcrossBoundaries() throws {
        var checked = 0
        for b in try Self.boundaries() + Self.boundaries(of: Self.walkChain()) + Self.boundaries(of: Self.turnedWalkChain()) {
            let h = Self.h
            let before = (floor(b.seq, b.beat - h, b.role) - floor(b.seq, b.beat - 2 * h, b.role)) / h
            let after = (floor(b.seq, b.beat + 2 * h, b.role) - floor(b.seq, b.beat + h, b.role)) / h
            #expect(Self.length(after - before) < 0.05, "\(b.id) lurches at beat \(b.beat)")
            func yaw(_ t: Double) -> Double { solver.pose(sequence: b.seq, atBeat: t, role: b.role).torsoYaw }
            let tb = CouplePoseSolver.wrap(yaw(b.beat - h) - yaw(b.beat - 2 * h)) / h
            let ta = CouplePoseSolver.wrap(yaw(b.beat + 2 * h) - yaw(b.beat + h)) / h
            #expect(abs(ta - tb) < 5, "\(b.id) torso jerks at beat \(b.beat)")
            checked += 1
        }
        #expect(checked > 100)
    }

    /// Carrying through a boundary never buys its speed by overshooting: in every movement of every
    /// generated sequence and of the walk chain the body stays inside the box its keys either side span
    /// in the figure's own frame (1 mm slack), the box the single figure test uses
    /// (`bodyNeverOvershootsTheWeightedFoot`), so a figure placed at an angle moves as it does unturned.
    @Test func bodyNeverOvershootsInASequence() throws {
        var checked = 0
        for seq in try Self.sequences() + [Self.walkChain(), Self.turnedWalkChain()] {
            for p in seq.placed {
                for role in Role.allCases {
                    let k = CouplePoseSolver.bodyKeys(p.step, role: role)
                    for i in k.indices.dropLast() where k[i + 1].beat - k[i].beat > 1e-6 {
                        let lo = pointwiseMin(k[i].floor, k[i + 1].floor) - 0.001
                        let hi = pointwiseMax(k[i].floor, k[i + 1].floor) + 0.001
                        for s in 0...20 {
                            // Inside the movement, so a sub millimetre seam at a boundary does not count.
                            let t = k[i].beat + (0.001 + 0.998 * Double(s) / 20) * (k[i + 1].beat - k[i].beat)
                            let f = FootPlacement.rotate(floor(seq, p.startBeat + t, role) - p.offset, by: -p.rotation)
                            #expect(all(f .>= lo) && all(f .<= hi), "\(p.step.id) \(role) overshoots at beat \(p.startBeat + t)")
                        }
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 100)
    }
}
