// Coordinates are the couple frame, in metres. At the start of a figure the leader
// faces +y and the follower faces -y. Angles are degrees, absolute in that frame:
// 0 points along +y and positive turns counterclockwise, so the follower stands at 180.

/// One foot on the floor.
public struct FootPlacement: Codable, Equatable, Sendable {
    /// Metres, encoded in JSON as [x, y].
    public var pos: SIMD2<Double>
    /// Direction the toes point, degrees.
    public var angle: Double

    public init(pos: SIMD2<Double>, angle: Double) {
        self.pos = pos
        self.angle = angle
    }
}

/// One dancer at a moment: both feet, which foot holds the weight, and the upper body.
public struct DancerPose: Codable, Equatable, Sendable {
    public var left: FootPlacement
    public var right: FootPlacement
    public var weight: Foot
    /// Direction the chest faces, degrees. Differs from the feet during dissociation.
    public var torso: Double
    /// Degrees the standing foot turned to reach this pose. 0 when there is no pivot.
    public var pivot: Double

    public init(left: FootPlacement, right: FootPlacement, weight: Foot, torso: Double, pivot: Double) {
        self.left = left
        self.right = right
        self.weight = weight
        self.torso = torso
        self.pivot = pivot
    }

    public func placement(_ foot: Foot) -> FootPlacement {
        foot == .left ? left : right
    }
}

public struct CouplePose: Codable, Equatable, Sendable {
    public var leader: DancerPose
    public var follower: DancerPose

    public init(leader: DancerPose, follower: DancerPose) {
        self.leader = leader
        self.follower = follower
    }

    public func pose(for role: Role) -> DancerPose {
        role == .leader ? leader : follower
    }
}

/// What the instructor says during a movement, per role.
public struct Cue: Codable, Equatable, Sendable {
    public var leader: String
    public var follower: String

    public init(leader: String, follower: String) {
        self.leader = leader
        self.follower = follower
    }

    public func text(for role: Role) -> String {
        role == .leader ? leader : follower
    }
}

/// One weight change or held moment. The poses are where the dancers are at the END of it.
public struct Movement: Codable, Equatable, Sendable {
    public var startBeat: Double
    public var beats: Double
    public var leader: DancerPose
    public var follower: DancerPose
    public var cue: Cue

    public init(startBeat: Double, beats: Double, leader: DancerPose, follower: DancerPose, cue: Cue) {
        self.startBeat = startBeat
        self.beats = beats
        self.leader = leader
        self.follower = follower
        self.cue = cue
    }

    public var end: CouplePose { CouplePose(leader: leader, follower: follower) }
    public var endBeat: Double { startBeat + beats }
}

public enum Embrace: String, Codable, Sendable {
    case open, close
    /// Closer on the leader's right and the follower's left, open on the joined hands side.
    case v
}

public enum StepKind: String, Codable, Sendable {
    /// A figure to dance, chained into practice sequences.
    case figure
    /// A technique lesson, shown in Learn only and never placed in a practice sequence.
    case lesson
}

public struct Step: Codable, Identifiable, Equatable, Sendable {
    public var schemaVersion: Int
    public var id: String
    public var dance: Dance
    public var style: Style
    public var level: Level
    public var name: String
    public var embrace: Embrace
    /// False until a tango teacher has checked the figure.
    public var reviewed: Bool
    public var start: CouplePose
    public var movements: [Movement]
    public var teachingNotes: [String]
    /// Absent in JSON for figures.
    public var kind: StepKind? = nil

    public var isLesson: Bool { kind == .lesson }
    public var durationBeats: Double { movements.last?.endBeat ?? 0 }
    public var durationCounts: Double { durationBeats / style.meter.beatsPerCount }
    public var end: CouplePose { movements.last?.end ?? start }
}
