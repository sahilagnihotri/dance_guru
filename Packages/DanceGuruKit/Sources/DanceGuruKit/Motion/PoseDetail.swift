import Foundation

/// What a `BodyPose` leaves out: how each foot is pitched (DG-108 rank 5) and where the head looks
/// against the chest (DG-108 rank 10).
///
/// Worked out from the sequence alone (the movement under the beat, the one before it, and the style), so
/// it sits beside the solver without changing it. Pitch is in degrees about the foot's own across axis:
/// positive lifts the toes (a heel lead, or the front foot's toe releasing), negative lifts the heel (a toe
/// lead, or the back foot's heel releasing). Zero is flat.
///
/// Sources for the actions (no dance source gives the angles; see `Footwork` for the gait proxy they are
/// held to, DG-140):
/// - Ballroom tango: "Forward walks are placed with the heel first, then flat." "Backward walks are taken
///   with a toe first, with the heel lowering as the body moves over it." "At the same time, the toe of the
///   forward foot should release from the floor as the body moves away." "Side steps and chasses normally
///   use a whole foot or ball-flat action." https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA
/// - Argentine tango: walk "with the ball of the foot touching the floor before the heel"
///   (https://sites.google.com/site/stevenjoannatango/home/argentine-tango-dance-body-mechanic). Schools
///   differ on the forward walk, so forward steps land flat here and only back steps lead with the toe.
/// - The back foot releasing its heel on a forward step: no source found (agent-notes/movement-audit.md).
///
/// Head, ballroom tango: in the closed hold both partners look to their own left; in promenade the man's
/// head stays to his left and the lady turns hers to the right, and her head goes back with the close.
/// Sources (DG-120, DG-125; Finch, tangogostop and Dance Central read on 2026-12-05). The West and Caves PDFs
/// could not be opened in either round (TLS error in the sandbox); their quotes below come from search
/// snippets and are unconfirmed.
/// - Closed hold, both partners: the "frame" for the smooth dances has men "keep their head to the left,
///   looking out over joined lead hands", and ladies in closed position "heads are also turned to the
///   left, looking out over the man's right shoulder" (Sandi and Dan Finch, What, Oh What, To Do With My
///   Head?, https://www.rounddancing.net/dance/articles/guest/finch/head.html). The round dance tango
///   sheet says the same for Closed Position, "HEAD: Both look to the left" (Together Touch, tg200,
///   agent-notes/research-argentine.md [TT]). The man is told "don't look at her"
///   (https://www.rounddancing.net/dance/articles/tangogostop.html).
/// - Promenade: "In semi-closed position (SCP), ladies look to the right, over joined lead hands" (Finch,
///   above); the man's frame rule is unchanged, so his head stays left. "Both dancers look toward the
///   direction they are moving", and the follow "adds a maximum 1/8 of a rotation of the head to her right"
///   (Kaye West and Larry Caves, Harmonious Movement, Semi-Closed / Promenade,
///   https://home.csulb.edu/~kwest/wido/articles/harmony-semi.pdf, unconfirmed): her 40 degrees stays
///   inside that 45. In promenade "Her head will open and look down line of dance"
///   (https://www.rounddancing.net/dance/articles/position.html).
/// - The change is sharp: "a sharp head snap to promenade position"
///   (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA), and folding back to closed is "a
///   sharp but slight rotation of the woman's head and upper body to the left" (tangogostop, above).
/// - Conflict, ruled: West and Caves (Refining Closed Position,
///   https://home.csulb.edu/~kwest/wido/articles/harmony-cp.pdf) have the follow's head "to her left" but say
///   she "does not (1) rotate her head" against her body (unconfirmed). Two read sources lean the same way:
///   "The body should direct where the head looks" (Finch,
///   https://rounddancing.net/dance/articles/guest/finch/woman%27shead.html), and in tango she should
///   "face where her left wrist is (head does not need to pass elbow)", "Do not just turn head horizontally
///   left. Instead, shape it from sternum area"
///   (https://www.dancecentral.info/ballroom/international-style/tango/tango-technique). Finch's head.html,
///   Together Touch and tangogostop turn the head, and research-argentine.md (DG-125) rules for them, so the
///   head turns from the chest here; a chest that turned under it would be the other reading. No source
///   gives degrees.
/// Not from a source, kept as the app's choice: the size of every angle (30 degrees closed for both, 30 for
/// him in promenade, 40 for her), and the 0.25 beat snap (shorter than the "&" a tangogostop head flick
/// takes, which is half a count, one beat here).
/// Argentine tango: the head stays with the chest. For the close embrace the first choice in the one
/// source found is that she "can look straight ahead, i.e facing or touching the right side of the man's
/// head or face" (Jack Dylan, Tango-L 2008-12, agent-notes/research-argentine.md [JD]), so nothing is drawn.
public struct PoseDetail: Equatable, Sendable {
    public var leftFootPitch: Double
    public var rightFootPitch: Double
    /// Degrees the head is turned from the chest, about the chest's up axis: positive to the dancer's
    /// left, as a positive yaw turns.
    public var headYaw: Double
    /// The steepest heel release, in degrees (negative), that grounding may give each standing foot whose
    /// leg cannot otherwise reach the hip at its standing height (DG-117); 0 gives none. See `grounded`.
    public var leftHeelRoom: Double
    public var rightHeelRoom: Double
    /// The steepest toes up pitch, in degrees (positive), that grounding may give each foot already rolled
    /// onto its heel by a toe release whose leg falls short of the standing height (DG-117,
    /// agent-notes/motion-r6.md); 0 gives none. See `grounded`.
    public var leftToeRoom: Double
    public var rightToeRoom: Double

    public init(leftFootPitch: Double = 0, rightFootPitch: Double = 0, headYaw: Double = 0, leftHeelRoom: Double = 0,
                rightHeelRoom: Double = 0, leftToeRoom: Double = 0, rightToeRoom: Double = 0) {
        self.leftFootPitch = leftFootPitch
        self.rightFootPitch = rightFootPitch
        self.headYaw = headYaw
        self.leftHeelRoom = leftHeelRoom
        self.rightHeelRoom = rightHeelRoom
        self.leftToeRoom = leftToeRoom
        self.rightToeRoom = rightToeRoom
    }

    public static let neutral = PoseDetail()

    public func pitch(_ foot: Foot) -> Double { foot == .left ? leftFootPitch : rightFootPitch }

    public func heelRoom(_ foot: Foot) -> Double { foot == .left ? leftHeelRoom : rightHeelRoom }

    public func toeRoom(_ foot: Foot) -> Double { foot == .left ? leftToeRoom : rightToeRoom }

    /// For `HumanRetarget.mirrored`, which swaps left and right. A mirror turns every yaw the other way.
    public var mirroredAnatomically: PoseDetail {
        PoseDetail(leftFootPitch: rightFootPitch, rightFootPitch: leftFootPitch, headYaw: -headYaw,
                   leftHeelRoom: rightHeelRoom, rightHeelRoom: leftHeelRoom, leftToeRoom: rightToeRoom,
                   rightToeRoom: leftToeRoom)
    }

    /// For the mannequin's mirror, which keeps each foot's name and turns every yaw the other way.
    public var mirroredKeepingNames: PoseDetail {
        PoseDetail(leftFootPitch: leftFootPitch, rightFootPitch: rightFootPitch, headYaw: -headYaw,
                   leftHeelRoom: leftHeelRoom, rightHeelRoom: rightHeelRoom, leftToeRoom: leftToeRoom,
                   rightToeRoom: rightToeRoom)
    }

    /// Both feet pitched `fraction` as far, and `fraction` as much heel and toe room; the head is left as it is.
    public func scaled(_ fraction: Double) -> PoseDetail {
        var out = self
        out.leftFootPitch *= fraction
        out.rightFootPitch *= fraction
        out.leftHeelRoom *= fraction
        out.rightHeelRoom *= fraction
        out.leftToeRoom *= fraction
        out.rightToeRoom *= fraction
        return out
    }

    // MARK: Foot actions, degrees

    /// How a style's feet arrive and leave. `lead` is the arriving foot's pitch as it lands, by the way it
    /// travels; `release` is the standing foot's pitch by the end of a step that travels away from it.
    struct Footwork {
        var forwardLead: Double
        var backLead: Double
        /// The back foot as the body moves forward off it: heel up.
        var heelRelease: Double
        /// The front foot as the body moves back off it: toes up.
        var toeRelease: Double
        /// How far a standing foot may lift its heel so its leg reaches without the body sinking
        /// (`PoseDetail.heelRoom`, DG-117).
        ///
        /// The degrees (DG-140). No dance source gives an angle for a heel lead, a toe release or a heel
        /// release. The research ruling (agent-notes/research-ballroom.md, DG-140 and DG-141, confidence low)
        /// holds them to ordinary gait: a heel lead or toe release at most about 20 degrees, near the 18.7
        /// +/- 2.8 degree foot floor angle at initial contact (Foot 2018, PubMed 30326414, a study of children,
        /// read in a search summary only), so ballroom's 15 degree forward lead and toe release stay. The -25
        /// degree heel release and heel room on the trailing ball are inside ordinary push off, so they stay.
        /// The sourced rules are qualitative: forward steps are heel leads, the heel comes down gradually, the
        /// front foot releases its toe going back, and feet stay low. The back lead (-15) and every Argentine
        /// angle (-15 back lead, -20 heel release, 10 toe release) have no source and no ruling: unsourced.
        var heelRoom: Double
        /// How far a standing foot releasing its toes may lift them further so its leg reaches
        /// (`PoseDetail.toeRoom`, DG-117). Ballroom's is the toe release itself, 15 degrees, so it lifts the
        /// toes no further than asked (DG-150). The research ruling asks for 15 and accepts up to 20: a toe
        /// release only lifts the toe off the floor, and ordinary gait's heel strike is about 19 degrees
        /// (agent-notes/research-ballroom.md, DG-150, confidence low; no dance source gives degrees). It was
        /// 25, mirroring the heel room, which left the walks follower's front toes at 25 degrees. Measured on
        /// 2026-12-04, the pelvis ranges of every ballroom figure stayed within 1 mm of what they were at 25
        /// (agent-notes/motion-r9.md).
        var toeRoom: Double

        /// Ballroom tango keeps its level ("The body level should remain constant throughout",
        /// https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA), so a stretched leg rises onto
        /// the ball of its foot, as far as its own heel release, instead of the body dipping. That the back
        /// heel lifts in a stride is not from a source (see the type's note). The Argentine walk keeps its
        /// softer level and gets none, so it is drawn as before.
        static func of(_ style: Style) -> Footwork {
            switch style {
            case .ballroomTango: Footwork(forwardLead: 15, backLead: -15, heelRelease: -25, toeRelease: 15, heelRoom: -25,
                                          toeRoom: 15)
            case .tango, .milonga, .vals: Footwork(forwardLead: 0, backLead: -15, heelRelease: -20, toeRelease: 10,
                                                   heelRoom: 0, toeRoom: 0)
            }
        }
    }

    /// The arriving foot reaches its lead by this fraction of the movement and holds it to the landing.
    static let leadBy = 0.75
    /// The released foot starts to release at this fraction of the movement.
    static let releaseFrom = 0.5
    /// Beats after landing over which a led foot rolls flat as it takes the weight.
    static let flattenBeats = 0.5
    /// Beats from the start of a movement over which a standing foot that is asked for a toe release loses
    /// its heel room (DG-117), so it never rises onto its ball before rocking back onto its heel. Unsourced
    /// (DG-140): the research found no timing for it.
    static let roomFadeBeats = 0.5
    /// A step shorter than this travels too little to lead or release.
    static let strideMetres = 0.08

    /// One movement for one dancer: which foot moves, the pitch it lands with, and the pitch the standing
    /// foot ends with.
    struct Stride: Equatable {
        var moving: Foot
        var lead: Double
        var release: Double
        /// The dancer keeps the weight and the free foot stays where it is: a pause for this dancer.
        var holds = false

        func endPitch(_ foot: Foot) -> Double { foot == moving ? lead : release }
    }

    static func stride(from: DancerPose, to: DancerPose, style: Style) -> Stride {
        let moving = from.weight.other
        let start = from.placement(moving), end = to.placement(moving)
        let travel = end.pos - start.pos
        let travels = StepValidator.distance(start.pos, end.pos) >= strideMetres
        // Weight must change onto the moving foot for it to lead and for the other to release.
        guard to.weight == moving, travels else {
            return Stride(moving: moving, lead: 0, release: 0, holds: to.weight != moving && !travels)
        }
        // Along the way the foot points as it lands: toes first is forward, heel first is back.
        let a = end.angle * .pi / 180
        let along = travel.x * -sin(a) + travel.y * cos(a)
        let across = travel.x * cos(a) + travel.y * sin(a)
        let w = Footwork.of(style)
        guard abs(along) >= abs(across) else { return Stride(moving: moving, lead: 0, release: 0) }
        return along > 0 ? Stride(moving: moving, lead: w.forwardLead, release: w.heelRelease)
                         : Stride(moving: moving, lead: w.backLead, release: w.toeRelease)
    }

    // MARK: Lookup

    /// The movement under a beat, the one danced before it (across a step boundary too), and timing.
    struct Moment {
        var step: Step
        var index: Int
        /// Fraction through the movement, and beats since it started (negative inside a pause before it).
        var t: Double
        var sinceStart: Double
        var from: CouplePose
        var to: CouplePose
        /// The previous movement's poses and how many beats ago it ended.
        var previous: (from: CouplePose, to: CouplePose, style: Style, endedBeatsAgo: Double)?
    }

    static func moment(_ seq: PracticeSequence, beat: Double) -> Moment? {
        guard let first = seq.placed.first else { return nil }
        let b = min(max(beat, 0), seq.durationBeats)
        let placedIndex = seq.placed.lastIndex { $0.startBeat <= b } ?? 0
        let placed = seq.placed.indices.contains(placedIndex) ? seq.placed[placedIndex] : first
        let step = placed.step
        guard !step.movements.isEmpty else { return nil }
        let local = b - placed.startBeat
        let index = step.movements.firstIndex { local < $0.endBeat } ?? step.movements.count - 1
        let m = step.movements[index]
        let from = index == 0 ? step.start : step.movements[index - 1].end
        var previous: (CouplePose, CouplePose, Style, Double)?
        if index > 0 {
            let p = step.movements[index - 1]
            previous = (index == 1 ? step.start : step.movements[index - 2].end, p.end, step.style, local - p.endBeat)
        } else if placedIndex > 0 {
            let before = seq.placed[placedIndex - 1]
            if let p = before.step.movements.last {
                let n = before.step.movements.count
                let pFrom = n == 1 ? before.step.start : before.step.movements[n - 2].end
                previous = (pFrom, p.end, before.step.style, b - (before.startBeat + p.endBeat))
            }
        }
        return Moment(step: step, index: index, t: min(max((local - m.startBeat) / m.beats, 0), 1),
                      sinceStart: local - m.startBeat, from: from, to: m.end,
                      previous: previous.map { (from: $0.0, to: $0.1, style: $0.2, endedBeatsAgo: $0.3) })
    }

    // MARK: Head, degrees

    /// Where each partner's head looks against the chest in a style's closed hold and in promenade, or nil
    /// where the head stays with the chest.
    struct Heads {
        var leaderClosed: Double
        var leaderPromenade: Double
        var followerClosed: Double
        var followerPromenade: Double

        static func of(_ style: Style) -> Heads? {
            switch style {
            case .ballroomTango: Heads(leaderClosed: 30, leaderPromenade: 30, followerClosed: 30, followerPromenade: -40)
            case .tango, .milonga, .vals: nil
            }
        }

        func yaw(_ role: Role, promenade: Bool) -> Double {
            switch role {
            case .leader: promenade ? leaderPromenade : leaderClosed
            case .follower: promenade ? followerPromenade : followerClosed
            }
        }
    }

    /// Beats the head takes to snap to a new position, at the start of the movement that changes the hold.
    static let headSnapBeats = 0.25
    /// The follower's chest turned at least this far to her right of facing the leader is promenade: the
    /// bundled promenade figures turn it 50 to 55 degrees, closed figures 20 at most.
    static let promenadeDegrees = 25.0

    /// Whether the couple stands in promenade: the follower's chest turned well to her right of square.
    public static func isPromenade(_ couple: CouplePose) -> Bool {
        var d = (couple.follower.torso - couple.leader.torso - 180).truncatingRemainder(dividingBy: 360)
        if d >= 180 { d -= 360 } else if d < -180 { d += 360 }
        return d <= -promenadeDegrees
    }

    static func headYaw(_ now: Moment, role: Role) -> Double {
        guard let heads = Heads.of(now.step.style) else { return 0 }
        let from = heads.yaw(role, promenade: isPromenade(now.from))
        let to = heads.yaw(role, promenade: isPromenade(now.to))
        return CouplePoseSolver.lerp(from, to, CouplePoseSolver.smoothstep(now.sinceStart / headSnapBeats))
    }

    /// The foot pitches and head turn for `role` at `beat` of `sequence`.
    public static func at(sequence: PracticeSequence, atBeat beat: Double, role: Role) -> PoseDetail {
        guard let now = moment(sequence, beat: beat) else { return .neutral }
        let s = stride(from: now.from.pose(for: role), to: now.to.pose(for: role), style: now.step.style)
        let p = now.previous.map { stride(from: $0.from.pose(for: role), to: $0.to.pose(for: role), style: $0.style) }
        let ago = now.previous?.endedBeatsAgo ?? 0
        func pitch(_ foot: Foot) -> Double {
            if foot == s.moving {
                // It turns toward its lead once it leaves the floor (`StyleAction.footStarts`, ballroom tango's
                // staccato wait), so a foot still waiting behind keeps the pitch it had and its heel room;
                // turning it from t 0 dropped the follower's promenade 3 cm (agent-notes/motion-r6.md).
                let starts = StyleAction.of(now.step.style).footStarts
                let start = p?.endPitch(foot) ?? 0
                // In a pause the free foot does not leave the floor, so a heel released by the step before
                // settles flat as a landed foot does, over `flattenBeats` from the start of the pause. Eased
                // over the foot clock instead it stayed up through most of the pause: in ballroom tango 0.4
                // beat untouched and down only by 1.5 beats of a 2 beat pause, in a 3 beat vals pause down
                // only after 2.25 beats (DG-121, agent-notes/motion-r9.md).
                if s.holds { return start * (1 - CouplePoseSolver.smoothstep(now.sinceStart / flattenBeats)) }
                return CouplePoseSolver.lerp(start, s.lead,
                                             CouplePoseSolver.smoothstep((now.t - starts) / (leadBy - starts)))
            }
            // The standing foot: rolls flat from its landing, then releases as the body moves off it.
            let landed = p.map { $0.moving == foot ? $0.lead : $0.release } ?? 0
            let flatten = landed * (1 - CouplePoseSolver.smoothstep(ago / flattenBeats))
            let release = s.release * CouplePoseSolver.smoothstep((now.t - releaseFrom) / (1 - releaseFrom))
            return flatten + release
        }
        // Heel room only for a foot whose asked release, if any, lifts the heel. A standing foot asked to
        // release its toes (the front foot as the body moves back off it) would otherwise rise onto its ball
        // while the hips sink and then rock back through flat onto its heel (agent-notes/verify-r4.md). It
        // keeps the room it landed with for a moment and loses it smoothly, so the pitch does not jump.
        func room(_ foot: Foot) -> Double {
            let room = Footwork.of(now.step.style).heelRoom
            guard foot != s.moving, s.release > 0 else { return room }
            return room * (1 - CouplePoseSolver.smoothstep(now.sinceStart / roomFadeBeats))
        }
        // Toe room only for a standing foot asked to release its toes, the stretched front leg as the body
        // moves back off it. It comes in over the movement's first half beat, and a foot that had it in the
        // movement before keeps it, or loses it over the same half beat once it is the moving foot, so the
        // grounded pitch does not jump (DG-141). It also grows with the toes the foot is asked to lift, in the
        // footwork's own ratio of toe room to toe release (15 to 15 in ballroom tango since DG-150), so the whole room
        // arrives with the whole release. Faded in alone it was all there by t 0.5, and the walks follower's
        // front toes flicked from 6 to 24 degrees in 0.1 beat while 5 to 10 were asked (DG-148).
        func toeRoom(_ foot: Foot) -> Double {
            let work = Footwork.of(now.step.style)
            let fade = CouplePoseSolver.smoothstep(now.sinceStart / roomFadeBeats)
            let had = p.map { $0.moving != foot && $0.release > 0 } ?? false
            let has = foot != s.moving && s.release > 0
            let faded = work.toeRoom * (had ? (has ? 1 : 1 - fade) : (has ? fade : 0))
            guard work.toeRelease > 0 else { return faded }
            return min(faded, max(0, pitch(foot)) * work.toeRoom / work.toeRelease)
        }
        return PoseDetail(leftFootPitch: pitch(.left), rightFootPitch: pitch(.right), headYaw: headYaw(now, role: role),
                          leftHeelRoom: room(.left), rightHeelRoom: room(.right),
                          leftToeRoom: toeRoom(.left), rightToeRoom: toeRoom(.right))
    }
}

// MARK: Grounding

/// Where a foot touches the floor, measured from its ankle joint along the foot, in metres.
///
/// A shoe with a raised heel (DG-69) stands the foot on two points: the tip of its heel, `heel` high, under
/// the bare heel, and the sole, `sole` thick, under the ball. The foot then rests heel up by `restPitch` and
/// the ankle stands at `standHeight`, not `ankleHeight`. Every pitch the steps ask for (`PoseDetail`) is
/// counted from that rest: a heel release lifts the heel tip off the floor, rolling about the sole under the
/// ball, and a toe lead rolls back onto the heel tip. With no heel (the default) the two points are the bare
/// heel and ball, and nothing changes.
public struct FootShape: Equatable, Sendable {
    /// The bare foot's ankle above the floor, standing flat.
    public var ankleHeight: Double
    /// Back from the ankle to where the heel meets the floor.
    public var heelBack: Double
    /// Forward from the ankle to the ball of the foot.
    public var ballForward: Double
    /// The shoe's heel, from the floor to under the bare heel; 0 barefoot or flat.
    public var heel: Double
    /// The shoe's sole under the ball; 0 barefoot.
    public var sole: Double

    public init(ankleHeight: Double, heelBack: Double = 0.05, ballForward: Double = 0.14, heel: Double = 0,
                sole: Double = 0) {
        self.ankleHeight = ankleHeight
        self.heelBack = heelBack
        self.ballForward = ballForward
        self.heel = heel
        self.sole = sole
    }

    /// How far the shoe holds the foot heel up, in degrees (negative, heel up, as `PoseDetail` pitches).
    public var restPitch: Double {
        let rise = heel - sole
        guard rise > 0 else { return 0 }
        return -asin(min(rise / (heelBack + ballForward), 1)) * 180 / .pi
    }

    /// The two points the foot stands on, from the ankle at `restPitch`: (along the foot's yaw, up). The heel
    /// tip stands straight below the bare heel.
    public var contacts: (heel: (along: Double, up: Double), ball: (along: Double, up: Double)) {
        let r = restPitch * .pi / 180
        let ball = (ballForward * cos(r) + ankleHeight * sin(r), ballForward * sin(r) - ankleHeight * cos(r))
        let heelAlong = -heelBack * cos(r) + ankleHeight * sin(r)
        return ((heelAlong, ball.1 - sole), (ball.0, ball.1 - sole))
    }

    /// The ankle's height standing on both points.
    public var standHeight: Double { -contacts.ball.up }
}

extension PoseDetail {
    /// `pose` with each pitched foot rolled about the point it stands on: about the heel for toes up and
    /// about the ball for heel up, so the ankle rises and moves, the contact point stays put and nothing
    /// sinks into the floor. Knees are solved again for the moved ankles (`thigh`, `shin`). A foot in the air
    /// turns about its ankle instead, lifted only as far as keeps its heel and ball above the floor. Where a
    /// leg cannot reach the rolled ankle the pitch is reduced until it can; the pitches actually shown come
    /// back with the pose.
    ///
    /// With heel room (`heelRoom(_:)`, ballroom tango, DG-117) the body keeps its level instead: where the
    /// solver had to lower a hip because its leg could not reach the flat foot, that foot rises further onto
    /// its ball, at most to its own room, and the hips rise back toward `standing` (the hip height of the
    /// solver's standing tall, fitted to these legs when nil) as far as the rolled feet let both legs
    /// reach, kept within the solver's hip drop of each other. The feet's contact points stay where the
    /// solver put them; only the hips, the pelvis and the knees move up. With toe room (`toeRoom(_:)`) a
    /// foot asked more than 5 degrees toes up may lift them further the same way, rolling about its heel.
    public static func grounded(_ pose: BodyPose, detail: PoseDetail, foot: FootShape, thigh: Double,
                                shin: Double, standing: Double? = nil) -> (pose: BodyPose, detail: PoseDetail) {
        var out = pose, shown = detail
        let leg = thigh + shin, reach = 0.999 * leg
        func ankle(_ side: Foot) -> SIMD3<Double> { side == .left ? pose.leftFoot : pose.rightFoot }
        func yaw(_ side: Foot) -> Double { side == .left ? pose.leftFootYaw : pose.rightFootYaw }
        func rolled(_ side: Foot, _ pitch: Double) -> SIMD3<Double> {
            roll(ankle: ankle(side), yaw: yaw(side), pitch: pitch, foot: foot)
        }
        // The pitch each foot shows: its own, eased further onto its ball (toward `heelRoom`) the more its
        // leg falls short of the standing height, and only for a foot not on a toe lead; at most to the
        // release that lifts the hip highest. Both factors are continuous, so the release grows and fades
        // with the shortfall. The 6 cm and 5 degree scales are chosen to fade it in, not taken from a source;
        // the DG-140 research found none (agent-notes/research-ballroom.md).
        var pitches = [Foot.left: detail.leftFootPitch, .right: detail.rightFootPitch]
        if detail.leftHeelRoom < 0 || detail.rightHeelRoom < 0 || detail.leftToeRoom > 0 || detail.rightToeRoom > 0 {
            let top = standing ?? standingHeight(foot: foot, thigh: thigh, shin: shin)
            func clamped(_ x: Double) -> Double { min(max(x, 0), 1) }
            for side in Foot.allCases {
                let own = detail.pitch(side), room = min(detail.heelRoom(side), own)
                let hip = side == .left ? pose.leftHip : pose.rightHip
                func height(_ pitch: Double) -> Double {
                    max(hip.y - 1, tallest(hip: hip, ankle: rolled(side, pitch), reach: reach))
                }
                // The release that lifts this hip most, searched by the degree between its own and the room.
                var best = own
                for pitch in Swift.stride(from: own, through: room, by: -1) + [room] where height(pitch) > height(best) {
                    best = pitch
                }
                // The same for a foot on its heel, toes further up, as far as its toe room. Its weight runs
                // from 5 to 10 degrees asked, past the heel band's 0 to 5, so the two never pull at once;
                // the 5 to 10 band is chosen to fade it in, unsourced.
                let toes = max(detail.toeRoom(side), own)
                var bestToes = own
                for pitch in Swift.stride(from: own, through: toes, by: 1) + [toes] where height(pitch) > height(bestToes) {
                    bestToes = pitch
                }
                let short = clamped((top - height(own)) / 0.06)
                pitches[side] = own + (best - own) * short * clamped(1 - own / 5)
                    + (bestToes - own) * short * clamped(own / 5 - 1)
            }
            let dims = BodyDimensions.default
            let drop = dims.hipDrop * leg / (dims.thigh + dims.shin)
            // The highest this hip can sit with its foot so pitched, kept under `top` and never below where
            // it is. A micrometre short of the reach, so the leg still fits after rounding.
            func wanted(_ side: Foot) -> Double {
                let hip = side == .left ? pose.leftHip : pose.rightHip, ankle = rolled(side, pitches[side]!)
                return max(hip.y, min(top, tallest(hip: hip, ankle: ankle, reach: reach - 1e-6)))
            }
            let (left, right) = CouplePoseSolver.levelled(wanted(.left), wanted(.right), drop: drop)
            out.leftHip.y = max(pose.leftHip.y, left)
            out.rightHip.y = max(pose.rightHip.y, right)
            out.pelvis.y += (out.leftHip.y - pose.leftHip.y + out.rightHip.y - pose.rightHip.y) / 2
        }
        for side in Foot.allCases {
            let hip = side == .left ? out.leftHip : out.rightHip
            let knee = side == .left ? pose.leftKnee : pose.rightKnee
            func fits(_ pitch: Double) -> Bool { CouplePoseSolver.length(rolled(side, pitch) - hip) <= reach }
            var pitch = pitches[side]!
            if !fits(pitch) {
                var lo = 0.0, hi = 1.0
                for _ in 0..<24 {
                    let mid = (lo + hi) / 2
                    if fits(pitch * mid) { lo = mid } else { hi = mid }
                }
                pitch *= lo
            }
            let newAnkle = rolled(side, pitch)
            let oldHip = side == .left ? pose.leftHip : pose.rightHip
            let newKnee = Self.knee(hip: hip, ankle: newAnkle, oldHip: oldHip, oldKnee: knee, oldAnkle: ankle(side),
                                    yaw: yaw(side), thigh: thigh, shin: shin)
            if side == .left {
                out.leftFoot = newAnkle; out.leftKnee = newKnee; shown.leftFootPitch = pitch
            } else {
                out.rightFoot = newAnkle; out.rightKnee = newKnee; shown.rightFootPitch = pitch
            }
        }
        return (out, shown)
    }

    /// The hip height of the solver's standing tall (`BodyDimensions.pelvisHeight`), fitted to legs of
    /// `thigh` and `shin` above an ankle at `foot.standHeight`, as `HumanRetarget.refit` scales it. In heels
    /// refit bends each knee `HumanRig.kneeBend` degrees more (Titchenal 2015, DG-69), so the standing hip
    /// comes down by what that bend takes off the hip to ankle distance; left out, the heel room read the
    /// bend's drop as a leg falling short of the level and raised a lowered heel back onto its ball.
    public static func standingHeight(foot: FootShape, thigh: Double, shin: Double) -> Double {
        let d = BodyDimensions.default
        let tall = (d.pelvisHeight - d.ankleHeight) * (thigh + shin) / (d.thigh + d.shin)
        let bend = HumanRig.kneeBend(heel: foot.heel) * .pi / 180
        guard bend > 0 else { return foot.standHeight + tall }
        let length = min(tall, thigh + shin)
        let knee = acos(min(max((length * length - thigh * thigh - shin * shin) / (2 * thigh * shin), -1), 1))
        return foot.standHeight + (thigh * thigh + shin * shin + 2 * thigh * shin * cos(knee + bend)).squareRoot()
    }

    /// The highest a hip above the floor point of `hip` can sit while a leg of `reach` gets to `ankle`.
    static func tallest(hip: SIMD3<Double>, ankle: SIMD3<Double>, reach: Double) -> Double {
        let flat = CouplePoseSolver.length(SIMD3(hip.x - ankle.x, 0, hip.z - ankle.z))
        guard flat < reach else { return -.infinity }
        return ankle.y + (reach * reach - flat * flat).squareRoot()
    }

    /// A dancer's legs as the grounding sees them.
    public struct Legs: Equatable, Sendable {
        public var foot: FootShape
        public var thigh: Double
        public var shin: Double

        public init(foot: FootShape, thigh: Double, shin: Double) {
            self.foot = foot
            self.thigh = thigh
            self.shin = shin
        }
    }

    /// The closest the partners' leg bones may come once their feet are pitched, in metres.
    public static let minimumClearance = 0.06

    /// A leg bone, in the order `legBones` lists them.
    public enum LegBone: Int, CaseIterable, Sendable { case leftThigh, leftShin, rightThigh, rightShin }

    /// Ballroom tango's closed hold keeps the right thighs together: "Lady's R thigh touches Man's R thigh"
    /// (https://www.dancecentral.info/ballroom/international-style/tango/tango-technique), her "right hipbone
    /// tucked firmly into the pocket of his right hip"
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html), "the pelvis, thighs, arms, and hands of
    /// male and female partners remain in contact" (https://frontiersin.org/articles/10.3389/fspor.2022.941042/full).
    /// So in ballroom tango his right thigh and her right thigh may come to this distance, bone to bone, where
    /// every other pair keeps `minimumClearance` (DG-117). NOT FROM A SOURCE: 0.045 m is a drawing value, a
    /// little under the 0.06 m that already means legs pressed together, and Sahil checks it on screen (DG-154).
    public static let ballroomThighContact = 0.045

    /// The closest leader bone `leader` and follower bone `follower` may come in `style` (DG-117): the
    /// right thighs in ballroom tango `ballroomThighContact`, everything else `minimumClearance`.
    public static func clearanceFloor(leader: LegBone, follower: LegBone, style: Style?) -> Double {
        style == .ballroomTango && leader == .rightThigh && follower == .rightThigh ? ballroomThighContact
                                                                                      : minimumClearance
    }

    /// A pose's leg bones, hip to knee and knee to ankle, in `LegBone` order.
    public static func legBones(_ b: BodyPose) -> [(SIMD3<Double>, SIMD3<Double>)] {
        [(b.leftHip, b.leftKnee), (b.leftKnee, b.leftFoot), (b.rightHip, b.rightKnee), (b.rightKnee, b.rightFoot)]
    }

    /// The smallest room any leader leg bone has over its floor against any follower leg bone in `style`:
    /// distance minus `clearanceFloor`, negative where a pair is closer than it may be.
    public static func legMargin(_ l: BodyPose, _ f: BodyPose, style: Style?) -> Double {
        var best = Double.infinity
        for (i, (a0, a1)) in legBones(l).enumerated() {
            for (j, (b0, b1)) in legBones(f).enumerated() {
                let floor = clearanceFloor(leader: LegBone(rawValue: i)!, follower: LegBone(rawValue: j)!, style: style)
                best = min(best, segmentDistance(a0, a1, b0, b1) - floor)
            }
        }
        return best
    }

    /// Grounds both partners together. A moved ankle and knee can bring a leg toward the partner's, so when
    /// the pitched legs come closer than their floor (`clearanceFloor` for `style`; and closer than they were
    /// flat), both feet are pitched less, by one shared fraction, until they clear again. Flat legs are left
    /// as the solver had them. A nil `style` holds every pair to `minimumClearance`.
    public static func grounded(leader: BodyPose, _ leaderDetail: PoseDetail, legs leaderLegs: Legs,
                                follower: BodyPose, _ followerDetail: PoseDetail, legs followerLegs: Legs,
                                style: Style? = nil)
        -> (leader: (pose: BodyPose, detail: PoseDetail), follower: (pose: BodyPose, detail: PoseDetail)) {
        func both(_ s: Double) -> (leader: (pose: BodyPose, detail: PoseDetail),
                                   follower: (pose: BodyPose, detail: PoseDetail)) {
            (grounded(leader, detail: leaderDetail.scaled(s), foot: leaderLegs.foot, thigh: leaderLegs.thigh,
                      shin: leaderLegs.shin),
             grounded(follower, detail: followerDetail.scaled(s), foot: followerLegs.foot,
                      thigh: followerLegs.thigh, shin: followerLegs.shin))
        }
        let floor = min(0, legMargin(leader, follower, style: style))
        let full = both(1)
        if legMargin(full.leader.pose, full.follower.pose, style: style) >= floor { return full }
        var lo = 0.0, hi = 1.0
        for _ in 0..<12 {
            let mid = (lo + hi) / 2
            let g = both(mid)
            if legMargin(g.leader.pose, g.follower.pose, style: style) >= floor { lo = mid } else { hi = mid }
        }
        return both(lo)
    }

    /// The closest any leader leg bone comes to any follower leg bone.
    static func legClearance(_ l: BodyPose, _ f: BodyPose) -> Double {
        func bones(_ b: BodyPose) -> [(SIMD3<Double>, SIMD3<Double>)] {
            [(b.leftHip, b.leftKnee), (b.leftKnee, b.leftFoot), (b.rightHip, b.rightKnee), (b.rightKnee, b.rightFoot)]
        }
        var best = Double.infinity
        for (a0, a1) in bones(l) {
            for (b0, b1) in bones(f) { best = min(best, segmentDistance(a0, a1, b0, b1)) }
        }
        return best
    }

    /// Closest distance between segments p0 p1 and q0 q1.
    static func segmentDistance(_ p0: SIMD3<Double>, _ p1: SIMD3<Double>, _ q0: SIMD3<Double>,
                                _ q1: SIMD3<Double>) -> Double {
        func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }
        let d1 = p1 - p0, d2 = q1 - q0, r = p0 - q0
        let a = dot(d1, d1), e = dot(d2, d2), f = dot(d2, r)
        var s = 0.0, t = 0.0
        if a < 1e-12 && e < 1e-12 { return CouplePoseSolver.length(p0 - q0) }
        if a < 1e-12 {
            t = min(max(f / e, 0), 1)
        } else {
            let c = dot(d1, r)
            if e < 1e-12 {
                s = min(max(-c / a, 0), 1)
            } else {
                let b = dot(d1, d2), denom = a * e - b * b
                s = denom > 1e-12 ? min(max((b * f - c * e) / denom, 0), 1) : 0
                t = (b * s + f) / e
                if t < 0 {
                    t = 0; s = min(max(-c / a, 0), 1)
                } else if t > 1 {
                    t = 1; s = min(max((b - c) / a, 0), 1)
                }
            }
        }
        return CouplePoseSolver.length(p0 + d1 * s - (q0 + d2 * t))
    }

    /// Unit vector a foot with `yaw` points along, in the scene frame.
    static func toes(_ yaw: Double) -> SIMD3<Double> {
        let a = yaw * .pi / 180
        return SIMD3(-sin(a), 0, -cos(a))
    }

    /// The ankle of a foot pitched by `pitch` degrees: rolled about its heel or ball when that foot is down,
    /// and in the air lifted only as far as keeps it off the floor.
    static func roll(ankle: SIMD3<Double>, yaw: Double, pitch: Double, foot: FootShape) -> SIMD3<Double> {
        let r = pitch * .pi / 180
        // A point (along, up) from the ankle, turned by the pitch about the ankle.
        func turned(_ along: Double, _ up: Double) -> (along: Double, up: Double) {
            (along * cos(r) - up * sin(r), along * sin(r) + up * cos(r))
        }
        let f = toes(yaw)
        // How far the foot is off the floor: 1 standing on it, 0 from 2 cm up.
        let down = 1 - min(max((ankle.y - foot.standHeight) / 0.02, 0), 1)
        let c = foot.contacts
        var shift = SIMD3<Double>.zero
        if pitch != 0 {
            // The contact point, from the ankle, before and after the roll.
            let contact = pitch > 0 ? c.heel : c.ball
            let moved = turned(contact.along, contact.up)
            shift = (f * (contact.along - moved.along) + SIMD3(0, contact.up - moved.up, 0)) * down
        }
        var out = ankle + shift
        // Neither the heel nor the ball goes through the floor.
        let heel = turned(c.heel.along, c.heel.up), ball = turned(c.ball.along, c.ball.up)
        out.y = max(out.y, -min(heel.up, ball.up), ankle.y)
        return out
    }

    /// Two-bone knee for a moved hip and ankle, bending the way the old knee bent from the old hip to ankle
    /// line. Measuring the old knee against the new line instead lets the old thigh leak in as bend, which
    /// pointed a nearly straight leg's knee sideways when its foot rose onto its ball (DG-147).
    static func knee(hip: SIMD3<Double>, ankle: SIMD3<Double>, oldHip: SIMD3<Double>, oldKnee: SIMD3<Double>,
                     oldAnkle: SIMD3<Double>, yaw: Double, thigh: Double, shin: Double) -> SIMD3<Double> {
        let leg = ankle - hip
        let length = max(CouplePoseSolver.length(leg), 1e-6)
        let axis = leg / length
        let along = (thigh * thigh - shin * shin + length * length) / (2 * length)
        let out = max(0, thigh * thigh - along * along).squareRoot()
        let oldLeg = oldAnkle - oldHip
        let oldAxis = oldLeg / max(CouplePoseSolver.length(oldLeg), 1e-6)
        let oldBend = (oldKnee - oldHip) - oldAxis * ((oldKnee - oldHip) * oldAxis).sum()
        var bend = oldBend - axis * (oldBend * axis).sum()
        if CouplePoseSolver.length(bend) < 1e-6 { bend = toes(yaw) - axis * (toes(yaw) * axis).sum() }
        if CouplePoseSolver.length(bend) < 1e-6 { return hip + axis * along }
        return hip + axis * along + bend / CouplePoseSolver.length(bend) * out
    }
}
