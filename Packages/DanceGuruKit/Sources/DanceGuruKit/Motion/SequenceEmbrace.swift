import simd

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
}

extension HumanRetarget {
    /// Hand targets for `sequence` at `beat`: the playing step's own embrace, blended across a change of
    /// embrace between steps.
    public static func embrace(sequence: PracticeSequence, atBeat beat: Double, leader: BodyPose,
                               follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower) -> EmbraceTargets {
        let e = sequence.embrace(atBeat: beat)
        var hold = embrace(e.current, leader: leader, follower: follower, leaderRig: leaderRig,
                           followerRig: followerRig)
        if let next = e.next {
            let other = embrace(next, leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
            hold = EmbraceTargets.blend(hold, other, e.t)
        }
        let raised = sequence.armsRaised(atBeat: beat)
        guard raised < 1 else { return hold }
        let down = hanging(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        return EmbraceTargets.blend(down, hold, raised)
    }

    /// Both partners' arms hanging relaxed at their sides: each hand a little out from the thigh, the elbow
    /// pointing back, the palm toward the leg and the fingers down.
    public static func hanging(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower) -> EmbraceTargets {
        func arms(_ b: BodyPose, _ rig: HumanRig) -> (left: EmbraceTargets.Arm, right: EmbraceTargets.Arm) {
            let up = SIMD3<Double>(0, 1, 0), f = forward(yaw: b.torsoYaw), right = simd_cross(f, up)
            let s = shoulders(b, rig: rig), length = 0.97 * (rig.upperArm + rig.forearm)
            func arm(_ shoulder: SIMD3<Double>, _ out: SIMD3<Double>) -> EmbraceTargets.Arm {
                // A slight angle out from the body so the hand clears the hip.
                let along = simd_normalize(-up + out * 0.12)
                return .init(hand: shoulder + along * length, pole: -f, fingers: -up, palm: -out)
            }
            return (arm(s.left, -right), arm(s.right, right))
        }
        let l = arms(leader, leaderRig), f = arms(follower, followerRig)
        return EmbraceTargets(leaderLeft: l.left, leaderRight: l.right, followerLeft: f.left, followerRight: f.right)
    }
}
