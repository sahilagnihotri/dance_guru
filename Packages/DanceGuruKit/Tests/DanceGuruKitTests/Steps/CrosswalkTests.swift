import Foundation
import Testing
@testable import DanceGuruKit

/// Cross system walk on the closed side: changing system is the leader's job alone. Sources agree the
/// follower does nothing to adjust, so the leader makes all the room, by walking on his own outside track
/// (three tracks), and he leaves cross system with the taught walking exit.
@Suite("Cross system walk")
struct CrosswalkTests {
    static let trackOffset = 0.12
    static let stride = 0.35

    /// Movements where both partners step onto the same foot: the cross system steps.
    static func crossSystemSteps(_ step: Step) -> [Int] {
        var before = step.start
        var found: [Int] = []
        for (i, m) in step.movements.enumerated() {
            let moved = Role.allCases.allSatisfy { role in
                let foot = m.end.pose(for: role).weight
                return before.pose(for: role).placement(foot).pos != m.end.pose(for: role).placement(foot).pos
            }
            if moved && m.leader.weight == m.follower.weight { found.append(i) }
            before = m.end
        }
        return found
    }

    /// How far the follower's side step carries her line to her left (the leader's right, +x).
    static func sideShift(_ step: Step) -> Double {
        step.movements[0].follower.left.pos.x - step.start.follower.left.pos.x
    }

    /// The follower walks her ordinary track: one side step to her left with the leader, then every movement
    /// before the final close either holds both feet (the leader's entry and exit beats) or walks one foot
    /// straight back one stride behind the other foot and takes weight on it. No collecting a free foot, no
    /// early close: the only move without weight is the closing step at the very end.
    @Test func followerWalksHerOrdinaryTrackWithNoAdjustments() throws {
        let step = try StepTechniqueTests.bundled("tango.crosswalk")
        let shift = Self.sideShift(step)
        var before = step.start.follower
        let last = step.movements.count - 1
        var holds = 0
        for (i, m) in step.movements.enumerated() {
            let after = m.follower
            let moved = Foot.allCases.filter { before.placement($0).pos != after.placement($0).pos }
            #expect(moved.count <= 1, "movement \(i): follower moves both feet")
            // A foot that has not stepped yet is still on its start line; once it steps it is on that line
            // carried over by the side step, and it never leaves it again.
            for foot in Foot.allCases {
                let home = step.start.follower.placement(foot).pos
                let off = after.placement(foot).pos.x - home.x
                let stepped = after.placement(foot).pos != home
                #expect(abs(off - (stepped ? shift : 0)) < 1e-9, "movement \(i): follower \(foot) is \(off) m off her line")
            }
            if i == 0 {
                #expect(moved == [.left] && after.weight == .left, "the entry is her side step to her left")
                #expect(shift > 0.2 && abs(after.left.pos.y - before.left.pos.y) < 1e-9, "her side step goes \(shift) m sideways")
            } else if i == last {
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

    /// The leader gets onto the closed side with a side step to his right, one track (0.12 m) longer than
    /// hers, closes his left beside it with weight, and from then until the exit weight change both of his
    /// feet stay on that outside track.
    @Test func leaderEntersWithASideStepAndWalksOneTrackToHisRight() throws {
        let step = try StepTechniqueTests.bundled("tango.crosswalk")
        let home = step.start.leader, m = step.movements
        let track = Self.sideShift(step) + Self.trackOffset
        func offset(_ i: Int, _ foot: Foot) -> Double { m[i].leader.placement(foot).pos.x - home.placement(foot).pos.x }
        #expect(m[0].leader.weight == .right && abs(offset(0, .right) - track) < 1e-9,
                "his side step goes \(offset(0, .right)) m, hers \(Self.sideShift(step)) m")
        #expect(abs(m[0].leader.right.pos.y - home.right.pos.y) < 1e-9, "the entry is a side step, not a forward step")
        #expect(m[1].leader.weight == .left && m[1].leader.left.pos.y == m[1].leader.right.pos.y)
        let cross = Self.crossSystemSteps(step)
        let exit = try #require(cross.last) + 1
        for i in 1...exit {
            for foot in Foot.allCases {
                #expect(abs(offset(i, foot) - track) < 1e-9, "movement \(i): leader \(foot) is \(offset(i, foot)) m off his line")
            }
        }
    }

    /// The taught walking exit. His last cross system step is full length (two strides of travel, landing one
    /// stride ahead of his standing foot) and on his outside track, with no shortening and no drift back.
    /// Then feet together with a weight change, still on that track, while she holds. Then a normal step that
    /// lands back in front of her, on the line of the foot she walks back with. Only after that is he home.
    @Test func lastCrossSystemStepIsFullLengthOnHisTrackThenAWalkingExit() throws {
        let step = try StepTechniqueTests.bundled("tango.crosswalk")
        let home = step.start.leader, m = step.movements
        let track = Self.sideShift(step) + Self.trackOffset
        let cross = Self.crossSystemSteps(step)
        let lastCross = try #require(cross.last)
        try #require(lastCross >= 1)

        let foot = m[lastCross].leader.weight
        let other: Foot = foot == .left ? .right : .left
        let landing = m[lastCross].leader.placement(foot).pos
        let from = m[lastCross - 1].leader.placement(foot).pos
        let travel = StepValidator.distance(from, landing)
        #expect(abs(travel - 2 * Self.stride) < 1e-9, "the last cross system step travels \(travel) m, full length is \(2 * Self.stride) m")
        let ahead = landing.y - m[lastCross].leader.placement(other).pos.y
        #expect(abs(ahead - Self.stride) < 1e-9, "the last cross system step lands \(ahead) m ahead of his other foot")
        #expect(abs(landing.x - from.x) < 1e-9, "the last cross system step drifts \(landing.x - from.x) m sideways")
        #expect(abs(landing.x - home.placement(foot).pos.x - track) < 1e-9,
                "the last cross system step lands \(landing.x - home.placement(foot).pos.x) m off his start line, his track is \(track) m")

        try #require(lastCross + 4 == m.count, "after the last cross system step come a weight change, a step and a close")

        // Feet together with a weight change, on his outside track; she holds.
        let change = m[lastCross + 1]
        #expect(change.leader.weight == other, "the exit beat changes his weight")
        #expect(change.leader.placement(foot).pos == landing)
        let closed = change.leader.placement(other).pos
        #expect(abs(closed.y - landing.y) < 1e-9 && StepValidator.isCollected(change.leader), "the weight change is done feet together")
        #expect(abs(closed.x - home.placement(other).pos.x - track) < 1e-9,
                "the weight change is \(closed.x - home.placement(other).pos.x) m off his start line, his track is \(track) m")
        #expect(change.follower == m[lastCross].follower, "she holds while he changes weight")

        // A normal step back in front of her: parallel system, one stride on, on the line of her moving foot.
        let walk = m[lastCross + 2]
        #expect(walk.leader.weight == foot && walk.follower.weight == other, "the next step is in parallel system")
        let his = walk.leader.placement(foot).pos
        #expect(abs(his.y - landing.y - Self.stride) < 1e-9, "the first parallel step lands \(his.y - landing.y) m on")
        #expect(abs(his.x - walk.follower.placement(other).pos.x) < 1e-9, "the first parallel step is not back in front of her")
        #expect(abs(his.x - home.placement(foot).pos.x - Self.sideShift(step)) < 1e-9, "he is not back on his own line")
    }
}
