import Foundation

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

    /// The placement turned `degrees` counterclockwise about the origin of the couple frame.
    public func rotated(by degrees: Double) -> FootPlacement {
        FootPlacement(pos: Self.rotate(pos, by: degrees), angle: angle + degrees)
    }

    /// `p` turned `degrees` counterclockwise about the origin, matching the angle convention: a point
    /// straight ahead at (0, 1) turned 90 degrees lands at (-1, 0), the way a dancer facing 90 looks.
    public static func rotate(_ p: SIMD2<Double>, by degrees: Double) -> SIMD2<Double> {
        guard degrees != 0 else { return p }
        let a = degrees * .pi / 180
        let c = cos(a), s = sin(a)
        return SIMD2(c * p.x - s * p.y, s * p.x + c * p.y)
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
    /// Degrees the pelvis turns from where the feet put it toward the chest at this pose, whatever the twist, at most
    /// `Dissociation.pelvisTowardChest`; nil is none (`Dissociation.limited`, `toward`). Eased in and out with the
    /// weight shift of the movements into and out of the pose. tango.giro.left sets 45 at its first side-step landing,
    /// where her hips face him (round 14 ruling U1, tangoe14 giro teaching notes, DG-181).
    public var pelvisTowardChest: Double?

    public init(left: FootPlacement, right: FootPlacement, weight: Foot, torso: Double, pivot: Double,
                pelvisTowardChest: Double? = nil) {
        self.left = left
        self.right = right
        self.weight = weight
        self.torso = torso
        self.pivot = pivot
        self.pelvisTowardChest = pelvisTowardChest
    }

    public func placement(_ foot: Foot) -> FootPlacement {
        foot == .left ? left : right
    }

    /// The same pose turned `degrees` counterclockwise about the origin of the couple frame: both feet
    /// move round the origin and every angle grows by `degrees`. Weight and pivot are unchanged.
    public func rotated(by degrees: Double) -> DancerPose {
        guard degrees != 0 else { return self }
        var p = self
        p.left = left.rotated(by: degrees)
        p.right = right.rotated(by: degrees)
        p.torso += degrees
        return p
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

    /// Both dancers turned `degrees` counterclockwise about the origin of the couple frame.
    public func rotated(by degrees: Double) -> CouplePose {
        CouplePose(leader: leader.rotated(by: degrees), follower: follower.rotated(by: degrees))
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

/// A value for either dancer, each optional. In JSON `{"leader": ..., "follower": ...}`, either key may
/// be left out.
public struct PerRole<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    public var leader: Value?
    public var follower: Value?

    public init(leader: Value? = nil, follower: Value? = nil) {
        self.leader = leader
        self.follower = follower
    }

    public func value(for role: Role) -> Value? {
        role == .leader ? leader : follower
    }
}

/// How a dancer's free leg is carried through a movement, where it leaves the floor more than a step does
/// (DG-70): the gancho's hooked leg, a lifted leg. Both are what the leg reaches at the middle of the free foot's
/// travel; the leg eases into them from the floor and back down as the foot lifts and lands.
public struct FreeLeg: Codable, Equatable, Sendable {
    /// The free ankle joint's height off the floor, metres. Absent keeps the style's lift.
    public var ankleHeight: Double?
    /// How far the free knee bends, degrees from a straight leg. The ankle comes in toward the hip, and up as
    /// far as it must, for the knee to bend this much. Absent leaves the knee to the foot's position.
    public var kneeBend: Double?

    public init(ankleHeight: Double? = nil, kneeBend: Double? = nil) {
        self.ankleHeight = ankleHeight
        self.kneeBend = kneeBend
    }
}

/// One weight change or held moment. The poses are where the dancers are at the END of it.
public struct Movement: Codable, Equatable, Sendable {
    public var startBeat: Double
    public var beats: Double
    public var leader: DancerPose
    public var follower: DancerPose
    public var cue: Cue
    /// Floor points the dancer's moving foot (the one without weight at the start of the movement) passes
    /// through on its way to its mark, in order, per role. Couple frame metres, each `[x, y]` in JSON,
    /// written before the step's rotation and turned with it like the marks. The foot runs one smooth
    /// curve from the collect point (or its start, see `collect`) through them to the mark. Absent
    /// (nil, or no list for the role) means a straight stroke. A foot that ends where it began, with via
    /// points, traces them and comes back, as in a rondo.
    public var via: PerRole<[SIMD2<Double>]>? = nil
    /// False for a role whose moving foot skips the collect point beside the standing foot and sets out
    /// from where it is. Absent (nil) or true means it draws in to the collect point first, at 40 percent
    /// of the movement.
    public var collect: PerRole<Bool>? = nil
    /// The moving foot's leg, per role, where it lifts and bends more than a step (`FreeLeg`, DG-70). Absent
    /// (nil, or no value for the role) is an ordinary step.
    public var freeLeg: PerRole<FreeLeg>? = nil

    public init(startBeat: Double, beats: Double, leader: DancerPose, follower: DancerPose, cue: Cue,
                via: PerRole<[SIMD2<Double>]>? = nil, collect: PerRole<Bool>? = nil, freeLeg: PerRole<FreeLeg>? = nil) {
        self.startBeat = startBeat
        self.beats = beats
        self.leader = leader
        self.follower = follower
        self.cue = cue
        self.via = via
        self.collect = collect
        self.freeLeg = freeLeg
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
    /// How far the couple has turned by the end of the figure, in degrees about the vertical, positive
    /// counterclockwise seen from above (the same convention as every angle in the couple frame). The
    /// figure must end in its start shape turned by this much about the leader's centre: same relative
    /// partner geometry, both bodies rotated, weights unchanged. Travel needs no declaring, only turn.
    /// Absent in JSON (nil) means no turn, which is every figure that ends facing the way it began.
    /// Ballroom examples: 45 or -45 for an alignment change, 135 for the back corte's three eighths to
    /// the left, 270 for the open reverse turn's three quarters to the left, -90 for a quarter turn to
    /// the right.
    public var endsTurnedBy: Double? = nil
    /// The most the chest may turn from the pelvis in this figure, degrees (`Dissociation`). Absent in JSON (nil)
    /// means `Dissociation.chestFromPelvis` (60). tango.giro.right sets 90 (round 14 ruling U2, DG-183).
    public var chestFromPelvis: Double? = nil

    public var isLesson: Bool { kind == .lesson }
    public var durationBeats: Double { movements.last?.endBeat ?? 0 }
    public var durationCounts: Double { durationBeats / style.meter.beatsPerCount }
    public var end: CouplePose { movements.last?.end ?? start }
    /// The declared net turn in degrees, zero when the figure does not declare one.
    public var netTurn: Double { endsTurnedBy ?? 0 }
}
