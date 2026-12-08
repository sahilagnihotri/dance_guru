import Foundation
import simd

extension Embrace {
    /// How far the chest leans forward over the hips in this embrace, in degrees (DG-44). The open embrace
    /// stands with a forward poise, chest toward the partner and hips back, which is what lets the arms
    /// reach across the wider space. Close and V stand upright here. A drawing value chosen from the reach
    /// measurements in agent-notes/fig.md, not a teacher's figure.
    public var torsoLean: Double {
        switch self {
        case .open: Self.openLean
        case .close, .v: 0
        }
    }

    static var openLean: Double { 10 }

    /// How much of the embrace's lean the partners have room for, from how far apart their bodies stand
    /// over the floor (metres, weighted foot to weighted foot): none up to `leanFrom`, all of it from
    /// `leanFull`, smooth between. Leaning at the close distance would bring the chests closer than the
    /// close embrace itself (measured 2026-12-02: the ochos at 0.35 m leaned 10 degrees put the shoulders
    /// 0.21 m apart against 0.31 m upright), so figures danced in open arms at the close distance stand
    /// upright, and a couple that stands as far apart as the open embrace lesson leans fully.
    ///
    /// The open figures open to the open embrace gap (DG-179) and are danced upright there: "each partner is
    /// over their own axis" in open embrace (round 14 ruling T14, agent-notes/research-r14.md, Wikipedia,
    /// Figures of Argentine tango), and his hand at her side (T15) reaches without a lean. So no lean until
    /// the bodies stand beyond the sourced band's widest gap: `leanFrom` is the close hold's 0.35 m apart
    /// plus 0.15 m ("about 4 to 6 inches", https://tangotopics.com/topics-dictionary/open-embrace/) plus the
    /// close hold's 0.003 m chest overlap, as content-r14 builds the open distance (scripts/content/
    /// open_embrace.py). Until round 14 the lean began at 0.47 m, inside the band, and switched on and off
    /// within the open figures at up to 93 degrees a beat (agent-notes/body-r14.md). `leanFull` is where the
    /// open embrace lesson stands, which keeps its unsourced drawing lean.
    public static func leanRoom(apart: Double) -> Double {
        let t = min(max((apart - leanFrom) / (leanFull - leanFrom), 0), 1)
        return t * t * (3 - 2 * t)
    }

    public static let leanFrom = 0.35 + 0.15 + 0.003, leanFull = 0.52

    /// How far the pelvis moves back, in metres, under a chest leaning `lean` degrees, so the body's weight
    /// stays over the feet. A drawing estimate: the upper body's centre of mass sits a little above the base
    /// of the spine, so only a small shift balances it.
    public static func hipsBack(lean: Double) -> Double {
        0.1 * sin(lean * .pi / 180)
    }
}

extension PracticeSequence {
    /// Beats either side of a boundary between steps with different embraces over which the arms blend.
    public static let embraceBlendHalfWidth = 0.5

    /// The embrace at `beat`. Mid step it is that step's own embrace, with `next` nil. Within half a beat of
    /// a boundary where the embrace changes, `current` is the earlier step's embrace, `next` the later one's,
    /// and `t` runs from 0 half a beat before the boundary to 1 half a beat after it, so the arms move
    /// across the change instead of snapping.
    public func embrace(atBeat beat: Double) -> (current: Embrace, next: Embrace?, t: Double) {
        guard let first = placed.first else { return (.close, nil, 0) }
        let h = Self.embraceBlendHalfWidth
        for i in placed.indices.dropFirst() {
            let before = placed[i - 1].step.embrace, after = placed[i].step.embrace
            let boundary = placed[i].startBeat
            if before != after, abs(beat - boundary) < h {
                return (before, after, (beat - (boundary - h)) / (2 * h))
            }
        }
        let playing = placed.last { $0.startBeat <= beat } ?? first
        return (playing.step.embrace, nil, 0)
    }

    /// How far the arms have risen into the embrace at `beat`: 0 hanging at the sides, 1 in the hold. An
    /// embrace lesson (a lesson whose id names the embrace) starts with the arms down and takes the hold
    /// over its first movement, as a couple does when the lesson begins (DG-46). Everything else dances in
    /// the hold from the first beat.
    public func armsRaised(atBeat beat: Double) -> Double {
        guard let first = placed.first, first.step.isLesson, first.step.id.contains(".lesson.embrace."),
              let movement = first.step.movements.first, movement.endBeat > 0 else { return 1 }
        let t = min(max((beat - first.startBeat) / movement.endBeat, 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// The chest's forward lean at `beat`, in degrees: the playing embrace's `torsoLean`, blended across a
    /// change of embrace the way the arms are. It does not wait for the arms to rise: the couple stands in
    /// the embrace's poise from the start, so the hold is within reach in every frame.
    public func torsoLean(atBeat beat: Double) -> Double {
        let e = embrace(atBeat: beat)
        var lean = e.current.torsoLean
        if let next = e.next { lean += (next.torsoLean - lean) * min(max(e.t, 0), 1) }
        return lean
    }
}

extension HumanRetarget {
    /// Hand targets for `sequence` at `beat`: the playing step's own embrace, blended across a change of
    /// embrace between steps. `leaderShoulders` and `followerShoulders` are the posed model's own shoulder
    /// joints where the app has them (DG-28); nil estimates them.
    public static func embrace(sequence: PracticeSequence, atBeat beat: Double, leader: BodyPose,
                               follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower, leaderShoulders: Shoulders? = nil,
                               followerShoulders: Shoulders? = nil) -> EmbraceTargets {
        let e = sequence.embrace(atBeat: beat)
        // Ballroom steps hold the ballroom frame (DG-72); a sequence keeps one style.
        let style = (sequence.placed.last { $0.startBeat <= beat } ?? sequence.placed.first)?.step.style
        var hold = embrace(e.current, leader: leader, follower: follower, leaderRig: leaderRig,
                           followerRig: followerRig, leaderShoulders: leaderShoulders,
                           followerShoulders: followerShoulders, style: style)
        if let next = e.next {
            let other = embrace(next, leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                                leaderShoulders: leaderShoulders, followerShoulders: followerShoulders, style: style)
            hold = EmbraceTargets.blend(hold, other, e.t)
        }
        let raised = sequence.armsRaised(atBeat: beat)
        guard raised < 1 else { return hold }
        let down = hanging(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                           leaderShoulders: leaderShoulders, followerShoulders: followerShoulders)
        return EmbraceTargets.blend(down, hold, raised)
    }

    /// Her pose with the upper body kept in closed position (`closedPositionUpperBody`, R5 and DG-96) for the
    /// embrace held at `beat`: the turn follows the hold as it changes, full in the closed embrace and none in
    /// the open one, blended across a change between them as the arms are.
    public static func closedPositionUpperBody(sequence: PracticeSequence, atBeat beat: Double, leader: BodyPose,
                                               follower: BodyPose) -> BodyPose {
        let e = sequence.embrace(atBeat: beat)
        let style = (sequence.placed.last { $0.startBeat <= beat } ?? sequence.placed.first)?.step.style
        func weight(_ x: Embrace) -> Double { x == .open ? 0 : 1 }
        let w = e.next.map { weight(e.current) * (1 - e.t) + weight($0) * e.t } ?? weight(e.current)
        let turned = closedPositionUpperBody(leader: leader, follower: follower, style: style, embrace: .close)
        var out = follower
        out.torsoYaw += (turned.torsoYaw - follower.torsoYaw) * w
        return out
    }

    /// Both partners' arms hanging relaxed at their sides: each hand a little out from the thigh, the elbow
    /// pointing back, the palm toward the leg and the fingers down.
    public static func hanging(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower, leaderShoulders: Shoulders? = nil,
                               followerShoulders: Shoulders? = nil) -> EmbraceTargets {
        func arms(_ b: BodyPose, _ rig: HumanRig, _ given: Shoulders?) -> (left: EmbraceTargets.Arm, right: EmbraceTargets.Arm) {
            let up = SIMD3<Double>(0, 1, 0), f = forward(yaw: b.torsoYaw), right = simd_cross(f, up)
            let s = given ?? shoulders(b, rig: rig), length = 0.97 * (rig.upperArm + rig.forearm)
            func arm(_ shoulder: SIMD3<Double>, _ out: SIMD3<Double>) -> EmbraceTargets.Arm {
                // A slight angle out from the body so the hand clears the hip.
                let along = simd_normalize(-up + out * 0.12)
                return .init(hand: shoulder + along * length, pole: -f, fingers: -up, palm: -out)
            }
            return (arm(s.left, -right), arm(s.right, right))
        }
        let l = arms(leader, leaderRig, leaderShoulders), f = arms(follower, followerRig, followerShoulders)
        return EmbraceTargets(leaderLeft: l.left, leaderRight: l.right, followerLeft: f.left, followerRight: f.right)
    }
}
