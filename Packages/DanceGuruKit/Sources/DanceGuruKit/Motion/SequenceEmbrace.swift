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
}

extension HumanRetarget {
    /// Hand targets for `sequence` at `beat`: the playing step's own embrace, blended across a change of
    /// embrace between steps.
    public static func embrace(sequence: PracticeSequence, atBeat beat: Double, leader: BodyPose,
                               follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower) -> EmbraceTargets {
        let e = sequence.embrace(atBeat: beat)
        let current = embrace(e.current, leader: leader, follower: follower, leaderRig: leaderRig,
                              followerRig: followerRig)
        guard let next = e.next else { return current }
        let other = embrace(next, leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        return EmbraceTargets.blend(current, other, e.t)
    }
}
