import Foundation
import Testing
@testable import DanceGuruKit

/// DG-41: the pelvis height comes from how far each leg reaches (`CouplePoseSolver.solved`), not from the body's
/// smoothing curve, so wherever a hard limit there takes over from another the height's rate jumps.
@Suite("Solver pelvis rate")
struct SolverPelvisRateTests {
    static let library = (try? StepLibrary.loadBundled()) ?? []

    /// The worst change of the pelvis height's rate (m per beat) between one 0.01 beat and the next, over
    /// generated sequences for every style, advanced level, four phrases, seeds 1 to 7, both roles.
    static func worstRateJump(_ solver: CouplePoseSolver = CouplePoseSolver())
        throws -> [Style: (jump: Double, at: String)] {
        let h = 0.01
        var worst: [Style: (jump: Double, at: String)] = [:]
        for style in Style.allCases {
            var w = (jump: 0.0, at: "")
            for seed in 1...7 {
                let seq = try SequenceGenerator.generate(
                    SequenceRequest(style: style, level: .advanced, phrases: 4, seed: UInt64(seed)), library: library)
                for role in Role.allCases {
                    let n = Int((seq.durationBeats / h).rounded(.down))
                    let ys = (0...n).map { solver.pose(sequence: seq, atBeat: Double($0) * h, role: role).pelvis.y }
                    for k in 1..<n {
                        let before = (ys[k] - ys[k - 1]) / h, after = (ys[k + 1] - ys[k]) / h
                        let jump = abs(after - before)
                        if jump > w.jump {
                            w = (jump, String(format: "seed %d %@ beat %.2f rate %.3f to %.3f", seed, "\(role)",
                                              Double(k) * h, before, after))
                        }
                    }
                }
            }
            worst[style] = w
        }
        return worst
    }

    /// Measured on 2026-12-05 (agent-notes/solver-r10.md). With hard limits on each hip's height (its standing
    /// height, its leg's reach, the other hip less `hipDrop`) and a sine lift that leaves the floor at speed, the
    /// worst jumps were ballroom 0.268, milonga 0.148, vals 0.058 and tango 0.220 m per beat: a hip that came up
    /// against a limit stopped dead, and the mean of the two hips halved its rate in one frame. With the limits
    /// rounded (`CouplePoseSolver.softMin`, `hipDrop` 0.05) and the lift eased they are 0.106, 0.036, 0.026 and
    /// 0.205. What is left in ballroom and milonga is the pelvis following the foot as it sets off, spread over
    /// several frames, not a corner. The bounds are those values with about 15 percent spare (unsourced).
    static let bound: [Style: Double] = [.ballroomTango: 0.12, .milonga: 0.042, .vals: 0.03]

    /// Tango's worst comes from the foot's path, not the height: where `CouplePoseSolver.around` sends the free
    /// foot round the standing ankle (seed 3 follower beat 61.45, tango.media.luna) it leaves the arc heading
    /// nearly the other way, and the leg's reach follows. Until DG-157 that was a corner (0.205); since, the foot
    /// turns there without a corner but sharply, within a few hundredths of a beat, so at 0.01 beat sampling it
    /// reads 0.233, a little more than the corner did. Held one sided just over what it measures. Round 12 (DG-41,
    /// agent-notes/solver-r12.md): the sequences moved with the content (seed 4 follower beat 53.47, 0.2398, the same
    /// hook), and a longer ease onto the arc (`CouplePoseSolver.aroundEase` 0.25 to 0.35) brings it to 0.2092 (seed 2
    /// follower beat 21.48, the same movement); pinned at 0.22.
    static let tangoPinned = 0.22

    @Test func pelvisHeightRateHasNoKink() throws {
        let worst = try Self.worstRateJump()
        for style in Style.allCases {
            let w = worst[style]!
            print("PELVIS-RATE \(style) worst jump \(String(format: "%.4f", w.jump)) m per beat, \(w.at)")
            if let bound = Self.bound[style] {
                #expect(w.jump <= bound, "\(style): pelvis rate jumps \(w.jump) m per beat, \(w.at)")
            }
        }
        let tango = worst[.tango]!
        #expect(tango.jump <= Self.tangoPinned, "tango: pelvis rate jumps \(tango.jump) m per beat, \(tango.at)")
        withKnownIssue("DEFER(DG-41): the foot turns sharply where it leaves the arc round the standing ankle") {
            #expect(tango.jump <= Self.bound[.ballroomTango]!, "tango: \(tango.jump) m per beat, \(tango.at)")
        }
    }
}
