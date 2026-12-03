import Foundation
import Testing
@testable import DanceGuruKit

/// Cross system walk: changing system is the leader's job alone. Sources agree the follower does nothing to
/// adjust, so the leader makes all the room, by walking on his own outside track (three tracks).
@Suite("Cross system walk")
struct CrosswalkTests {
    static let trackOffset = 0.12
    static let stride = 0.35

    /// The follower walks her ordinary track: each foot stays on its own line, every movement before the
    /// final close either holds both feet (the leader's entry and exit beats) or walks one foot straight back
    /// one stride behind the other foot and takes weight on it. No collecting a free foot, no early close:
    /// the only move without weight is the closing step at the very end.
    @Test func followerWalksHerOrdinaryTrackWithNoAdjustments() throws {
        let step = try StepTechniqueTests.bundled("tango.crosswalk")
        var before = step.start.follower
        let last = step.movements.count - 1
        var holds = 0
        for (i, m) in step.movements.enumerated() {
            let after = m.follower
            let moved = Foot.allCases.filter { before.placement($0).pos != after.placement($0).pos }
            for foot in Foot.allCases {
                #expect(abs(after.placement(foot).pos.x - step.start.follower.placement(foot).pos.x) < 1e-9,
                        "movement \(i): follower \(foot) leaves her track")
            }
            #expect(moved.count <= 1, "movement \(i): follower moves both feet")
            if i == last {
                #expect(moved.count == 1 && after.weight == before.weight, "the end is a close without weight")
                #expect(StepValidator.isCollected(after))
            } else if let foot = moved.first {
                let other: Foot = foot == .left ? .right : .left
                #expect(after.weight == foot, "movement \(i): follower moves her \(foot) without weight")
                let back = after.placement(foot).pos.y - after.placement(other).pos.y
                #expect(abs(back - Self.stride) < 1e-9, "movement \(i): follower steps \(back) m behind her other foot")
            } else {
                #expect(after.weight == before.weight)
                holds += 1
            }
            before = after
        }
        // The leader's entry and exit beats are holds for her.
        #expect(holds == 2)
    }

    /// The leader's cross system: his entry puts both feet one track (0.12 m) to his right, the walks stay on
    /// that track, and the exit brings him back to his own track. The last cross system step may land part of
    /// the way back (the exit room, see the teaching note) but stays more than half a track out, so it never
    /// lands on the follower's trailing foot line.
    @Test func leaderWalksOneTrackToHisRightInCrossSystem() throws {
        let step = try StepTechniqueTests.bundled("tango.crosswalk")
        let home = step.start.leader
        let m = step.movements
        func offset(_ i: Int, _ foot: Foot) -> Double { m[i].leader.placement(foot).pos.x - home.placement(foot).pos.x }
        for i in 1...4 {
            for foot in Foot.allCases where !(i == 4 && foot == .right) {
                #expect(abs(offset(i, foot) - Self.trackOffset) < 1e-9,
                        "movement \(i): leader \(foot) is \(offset(i, foot)) m off his track")
            }
        }
        let last = offset(4, .right)
        #expect(last > Self.trackOffset / 2 && last <= Self.trackOffset + 1e-9,
                "the last cross system step is \(last) m off his track")
        for foot in Foot.allCases {
            #expect(abs(m[6].leader.placement(foot).pos.x - home.placement(foot).pos.x) < 1e-9)
        }
    }
}
