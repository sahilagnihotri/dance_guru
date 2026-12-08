import Foundation
import Testing
@testable import DanceGuruKit

/// How the feet move inside a movement, measured on the poses the solver gives for every bundled step on
/// its own, against teaching sources (DG-108, agent-notes/movement-audit.md and agent-notes/feet.md).
@Suite("Feet motion per style")
struct FeetMotionTests {
    let solver = CouplePoseSolver()

    /// One movement of one role, sampled every hundredth of its length.
    struct Track {
        var stepID: String
        var style: Style
        var index: Int
        var role: Role
        /// The moving foot's travel from mark to mark, metres.
        var travel: Double
        /// Moving ankle and standing ankle on the floor plan (x, -z), and the moving ankle's height
        /// above its resting height, at t = k / 100.
        var moving: [SIMD2<Double>]
        var standing: [SIMD2<Double>]
        var lift: [Double]
        var standingYaw: [Double]
        var pelvisHeight: [Double]
        /// The standing foot's turn from its start mark to its end mark, degrees.
        var pivot: Double
    }

    static let samples = 100

    func tracks() -> [Track] {
        var out: [Track] = []
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            for role in Role.allCases {
                var before = step.start
                for (index, m) in step.movements.enumerated() {
                    let from = before.pose(for: role), to = m.end.pose(for: role)
                    before = m.end
                    let movingFoot = from.weight.other
                    var track = Track(stepID: step.id, style: step.style, index: index, role: role,
                                      travel: StepValidator.distance(from.placement(movingFoot).pos,
                                                                     to.placement(movingFoot).pos),
                                      moving: [], standing: [], lift: [], standingYaw: [], pelvisHeight: [],
                                      pivot: CouplePoseSolver.wrap(to.placement(from.weight).angle
                                                                   - from.placement(from.weight).angle))
                    for k in 0...Self.samples {
                        // The last sample sits a hair inside the movement, so it is not the next one's start.
                        let t = min(Double(k) / Double(Self.samples), 1 - 1e-6)
                        let b = solver.pose(sequence: seq, atBeat: m.startBeat + t * m.beats, role: role)
                        let (mv, sd, yaw) = movingFoot == .left ? (b.leftFoot, b.rightFoot, b.rightFootYaw)
                                                                : (b.rightFoot, b.leftFoot, b.leftFootYaw)
                        track.moving.append(SIMD2(mv.x, -mv.z))
                        track.standing.append(SIMD2(sd.x, -sd.z))
                        track.lift.append(mv.y - solver.dimensions.ankleHeight)
                        track.standingYaw.append(yaw)
                        track.pelvisHeight.append(b.pelvis.y)
                    }
                    out.append(track)
                }
            }
        }
        return out
    }

    /// The fraction of the movement in which the moving foot goes faster than a fifth of its own peak
    /// speed over the floor (the audit's "moving fraction").
    static func movingFraction(_ track: Track) -> Double {
        let speeds = zip(track.moving, track.moving.dropFirst()).map { StepValidator.distance($0, $1) }
        guard let peak = speeds.max(), peak > 0 else { return 0 }
        return Double(speeds.filter { $0 > 0.2 * peak }.count) / Double(speeds.count)
    }

    static func f3(_ x: Double) -> String { String(format: "%.3f", x) }

    /// Which poses a pelvis is measured on: the solver's own, the mannequin's (the solver's poses grounded
    /// with their foot pitches), or the human figures' (fitted to each model's rig, then grounded), as
    /// `CoupleScene.update` draws them.
    enum Drawn: String, CaseIterable { case solver, mannequin, human }

    /// The pelvis range, highest minus lowest, per bundled figure and role ("id role"), sampled every
    /// hundredth of every movement.
    func pelvisRanges(_ drawn: Drawn, styles: Set<Style> = Set(Style.allCases)) -> [String: Double] {
        var range: [String: (Double, Double)] = [:]
        let d = solver.dimensions
        func legs(_ role: Role) -> PoseDetail.Legs {
            guard drawn == .human else {
                return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
            }
            let rig = HumanRig.for(role)
            return rig.legs
        }
        for step in CouplePoseSolverTests.library where styles.contains(step.style) {
            let seq = CouplePoseSolverTests.single(step)
            for m in step.movements {
                for k in 0...Self.samples {
                    let t = min(Double(k) / Double(Self.samples), 1 - 1e-6)
                    let beat = m.startBeat + t * m.beats
                    var pose: [Role: BodyPose] = [:]
                    for role in Role.allCases {
                        let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                        pose[role] = drawn == .human
                            ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
                    }
                    if drawn != .solver {
                        let g = PoseDetail.grounded(
                            leader: pose[.leader]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                            legs: legs(.leader),
                            follower: pose[.follower]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                            legs: legs(.follower), style: seq.style)
                        pose = [.leader: g.leader.pose, .follower: g.follower.pose]
                    }
                    for role in Role.allCases {
                        let key = "\(step.id) \(role)", y = pose[role]!.pelvis.y
                        let (lo, hi) = range[key] ?? (.infinity, -.infinity)
                        range[key] = (min(lo, y), max(hi, y))
                    }
                }
            }
        }
        return range.mapValues { $0.1 - $0.0 }
    }

    /// Prints every figure's pelvis range on each kind of drawn pose, for the agent notes.
    @Test func pelvisRangesMeasured() {
        let all = Drawn.allCases.map { pelvisRanges($0) }
        for key in all[0].keys.sorted() {
            print("PELVIS-RANGE \(key) " + zip(Drawn.allCases, all).map { "\($0.rawValue) \(Self.f3($1[key] ?? -1))" }
                .joined(separator: " "))
        }
    }

    /// The heel room grounding (DG-117) moves smoothly: across generated ballroom sequences on seeds 1 to 7,
    /// step boundaries included, on the mannequin and the human figures, no grounded foot pitch changes by
    /// more than 4 degrees in 0.01 beat and no pelvis by more than 1.5 cm (DG-141). The asked pitches keep
    /// the 3 degree bound of `pitchNeverJumps`; the release adds a little to it. Both bounds are pins, not
    /// sources: 4 degrees per 0.01 beat is about 870 degrees per second at 130 bpm, and the DG-141 research
    /// found no number for how fast a dancer's foot may pitch (agent-notes/research-ballroom.md, DG-140 and
    /// DG-141). The 1.5 cm pelvis bound is unsourced too.
    @Test(arguments: [Drawn.mannequin, .human])
    func ballroomGroundingNeverJumps(drawn: Drawn) throws {
        let d = solver.dimensions
        func legs(_ role: Role) -> PoseDetail.Legs {
            guard drawn == .human else {
                return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
            }
            let rig = HumanRig.for(role)
            return rig.legs
        }
        var pitch = (0.0, 0.0, ""), pelvis = (0.0, 0.0, ""), raised = 0
        for seed in 1...7 {
            let seq = try SequenceGenerator.generate(
                SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4, seed: UInt64(seed)),
                library: CouplePoseSolverTests.library)
            func posed(_ beat: Double, _ role: Role) -> BodyPose {
                let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                return drawn == .human
                    ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
            }
            func grounded(_ beat: Double) -> [(Role, BodyPose, PoseDetail, Double)] {
                let l = posed(beat, .leader), f = posed(beat, .follower)
                let g = PoseDetail.grounded(
                    leader: l, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader), legs: legs(.leader),
                    follower: f, PoseDetail.at(sequence: seq, atBeat: beat, role: .follower), legs: legs(.follower),
                    style: seq.style)
                return [(.leader, g.leader.pose, g.leader.detail, g.leader.pose.pelvis.y - l.pelvis.y),
                        (.follower, g.follower.pose, g.follower.detail, g.follower.pose.pelvis.y - f.pelvis.y)]
            }
            var last = grounded(0), beat = 0.01
            while beat <= seq.durationBeats {
                let now = grounded(beat)
                for (a, b) in zip(last, now) {
                    for foot in Foot.allCases where abs(b.2.pitch(foot) - a.2.pitch(foot)) > pitch.0 {
                        pitch = (abs(b.2.pitch(foot) - a.2.pitch(foot)), beat, "seed \(seed) \(b.0) \(foot)")
                    }
                    if abs(b.1.pelvis.y - a.1.pelvis.y) > pelvis.0 {
                        pelvis = (abs(b.1.pelvis.y - a.1.pelvis.y), beat, "seed \(seed) \(b.0)")
                    }
                    if b.3 > 0.005 { raised += 1 }
                }
                last = now
                beat += 0.01
            }
        }
        print("FEET-GROUND-JUMP \(drawn) pitch \(Self.f3(pitch.0)) deg at beat \(Self.f3(pitch.1)) \(pitch.2), pelvis "
              + "\(Self.f3(pelvis.0)) m at beat \(Self.f3(pelvis.1)) \(pelvis.2), frames raised over 5 mm \(raised)")
        #expect(raised > 700)
        #expect(pitch.0 <= 4, "\(drawn): grounded pitch jumps \(pitch.0) degrees at beat \(pitch.1), \(pitch.2)")
        #expect(pelvis.0 <= 0.015, "\(drawn): grounded pelvis jumps \(pelvis.0) m at beat \(pelvis.1), \(pelvis.2)")
    }

    /// A grounded knee bends the way the solver's knee bends, so it never swings across the leg (DG-147). The
    /// knee's offset from its hip to ankle line, measured across the foot (square to the toes on the floor),
    /// may not change by more than 1.5 cm in 0.01 beat (about twice the worst after the fix, unsourced), over
    /// generated ballroom sequences on seeds 1 to 7, both roles, mannequin and human, after the pair
    /// grounding. Before the fix the leader's right knee on
    /// seed 5 swung 14 cm sideways in 0.07 beat from beat 5.19 while the solver's knee moved 1.5 cm, by this
    /// measure 0.112 m in one 0.01 beat on the mannequin and 0.034 m on the human: a nearly straight solver
    /// leg was measured against the raised hip's line (and on the human the refitted hip's), so part of the
    /// thigh read as a sideways bend, which the foot rising onto its ball then opened up.
    @Test(arguments: [Drawn.mannequin, .human])
    func groundedKneeNeverSwingsSideways(drawn: Drawn) throws {
        let d = solver.dimensions
        func legs(_ role: Role) -> PoseDetail.Legs {
            guard drawn == .human else {
                return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
            }
            let rig = HumanRig.for(role)
            return rig.legs
        }
        func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }
        // The knee's offset from the line from hip to ankle.
        func bend(_ hip: SIMD3<Double>, _ knee: SIMD3<Double>, _ ankle: SIMD3<Double>) -> SIMD3<Double> {
            let axis = (ankle - hip) / CouplePoseSolver.length(ankle - hip)
            return (knee - hip) - axis * dot(knee - hip, axis)
        }
        func bends(_ b: BodyPose) -> [(SIMD3<Double>, Double)] {
            [(bend(b.leftHip, b.leftKnee, b.leftFoot), b.leftFootYaw),
             (bend(b.rightHip, b.rightKnee, b.rightFoot), b.rightFootYaw)]
        }
        var worst = (0.0, 0.0, ""), frames = 0
        for seed in 1...7 {
            let seq = try SequenceGenerator.generate(
                SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4, seed: UInt64(seed)),
                library: CouplePoseSolverTests.library)
            func posed(_ beat: Double, _ role: Role) -> BodyPose {
                let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                return drawn == .human
                    ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
            }
            func grounded(_ beat: Double) -> [BodyPose] {
                let g = PoseDetail.grounded(
                    leader: posed(beat, .leader), PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                    legs: legs(.leader),
                    follower: posed(beat, .follower), PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                    legs: legs(.follower), style: seq.style)
                return [g.leader.pose, g.follower.pose]
            }
            var last = grounded(0), beat = 0.01
            while beat <= seq.durationBeats {
                let now = grounded(beat)
                for (role, (a, b)) in zip(Role.allCases, zip(last, now)) {
                    for (foot, (was, now)) in zip(Foot.allCases, zip(bends(a), bends(b))) {
                        let toes = PoseDetail.toes(now.1)
                        let across = SIMD3(-toes.z, 0, toes.x)
                        let swing = abs(dot(now.0 - was.0, across))
                        frames += 1
                        if swing > worst.0 { worst = (swing, beat, "seed \(seed) \(role) \(foot)") }
                    }
                }
                last = now
                beat += 0.01
            }
        }
        print("KNEE-SWING \(drawn) worst sideways \(Self.f3(worst.0)) m in 0.01 beat at beat \(Self.f3(worst.1)) "
              + "\(worst.2), frames \(frames)")
        #expect(frames > 10000)
        #expect(worst.0 <= 0.015, "\(drawn): grounded knee swings \(worst.0) m sideways at beat \(worst.1), \(worst.2)")
    }

    /// A released foot's toes come up with the release asked of them, not in a flick (DG-148). Over any
    /// 0.1 beat, the grounded toes-up pitch of either foot rises at most 12 degrees (unsourced: the room
    /// following the asked release allows about 10.8, and the release itself rises at most about 4.5),
    /// generated ballroom sequences on seeds 1 to 7, both roles, mannequin and human, pair grounding. Pitch
    /// below flat counts as flat, so a heel coming down is not a toe flick. Before, toe room faded in over
    /// the first half beat whatever the release, and the walks follower's front toes rose from 6 to 24
    /// degrees in 0.1 beat while 5.3 to 9.7 were asked: 18.2 degrees on the human, 17.9 on the mannequin.
    @Test(arguments: [Drawn.mannequin, .human])
    func releasedToesRiseWithTheRelease(drawn: Drawn) throws {
        let d = solver.dimensions
        func legs(_ role: Role) -> PoseDetail.Legs {
            guard drawn == .human else {
                return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
            }
            let rig = HumanRig.for(role)
            return rig.legs
        }
        var worst = (0.0, 0.0, ""), raised = 0
        for seed in 1...7 {
            let seq = try SequenceGenerator.generate(
                SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4, seed: UInt64(seed)),
                library: CouplePoseSolverTests.library)
            func posed(_ beat: Double, _ role: Role) -> BodyPose {
                let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                return drawn == .human
                    ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
            }
            // The shown pitch of each foot, leader's then follower's.
            func shown(_ beat: Double) -> [Double] {
                let g = PoseDetail.grounded(
                    leader: posed(beat, .leader), PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                    legs: legs(.leader),
                    follower: posed(beat, .follower), PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                    legs: legs(.follower), style: seq.style)
                return [g.leader.detail, g.follower.detail].flatMap { detail in Foot.allCases.map { detail.pitch($0) } }
            }
            let names = Role.allCases.flatMap { role in Foot.allCases.map { "\(role) \($0)" } }
            var window: [[Double]] = [], beat = 0.0
            while beat <= seq.durationBeats {
                window.append(shown(beat))
                if window.count > 11 { window.removeFirst() }
                if window.count == 11 {
                    for (i, (was, now)) in zip(window[0], window[10]).enumerated() where now > 0 {
                        if now > 10 { raised += 1 }
                        let rise = now - max(was, 0)
                        if rise > worst.0 { worst = (rise, beat, "seed \(seed) \(names[i])") }
                    }
                }
                beat += 0.01
            }
        }
        print("TOE-RISE \(drawn) worst \(Self.f3(worst.0)) degrees in 0.1 beat to beat \(Self.f3(worst.1)) \(worst.2), "
              + "\(raised) frames over 10 degrees")
        #expect(raised > 1000, "no released toes measured")
        #expect(worst.0 <= 12, "\(drawn): toes rise \(worst.0) degrees in 0.1 beat to beat \(worst.1), \(worst.2)")
    }

    /// A foot on the floor never rises onto its ball and then rocks back onto its heel inside one movement
    /// (DG-117, agent-notes/verify-r4.md section 4). The model's footwork asks a standing foot to lift its
    /// heel (a forward step) or its toes (a back step), never one then the other, so a grounded pitch that
    /// falls more than 5 degrees below where it has been, to more than 5 degrees heel up, and then goes more
    /// than 5 degrees toes up, is the grounding's own doing. Measured on every ballroom figure, both roles,
    /// mannequin and human, after the pair grounding. On 7b3691f the follower's front foot in a backward walk
    /// did it: walks mv1, her right, -1.9 to -13.3 then +15 degrees, 17 degrees in 0.2 beat.
    @Test func ballroomFootNeverRocksFromBallToHeel() {
        let d = solver.dimensions
        var rocks: [String] = [], measured = 0
        for drawn in [Drawn.mannequin, .human] {
            func legs(_ role: Role) -> PoseDetail.Legs {
                guard drawn == .human else {
                    return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
                }
                let rig = HumanRig.for(role)
                return rig.legs
            }
            for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
                let seq = CouplePoseSolverTests.single(step)
                for (index, m) in step.movements.enumerated() {
                    // Per role and foot while it stays on the floor: the highest pitch so far, the lowest after
                    // falling 5 degrees below that, and whether it then went toes up.
                    var high: [String: Double] = [:], ball: [String: Double] = [:]
                    var reported = Set<String>()
                    for k in 0...Self.samples {
                        let t = min(Double(k) / Double(Self.samples), 1 - 1e-6)
                        let beat = m.startBeat + t * m.beats
                        var pose: [Role: BodyPose] = [:]
                        for role in Role.allCases {
                            let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                            pose[role] = drawn == .human
                                ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
                        }
                        let g = PoseDetail.grounded(
                            leader: pose[.leader]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                            legs: legs(.leader),
                            follower: pose[.follower]!, PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                            legs: legs(.follower), style: seq.style)
                        for role in Role.allCases {
                            let shown = role == .leader ? g.leader.detail : g.follower.detail
                            for foot in Foot.allCases {
                                let key = "\(step.id) mv\(index) \(drawn) \(role) \(foot)"
                                let ankle = foot == .left ? pose[role]!.leftFoot : pose[role]!.rightFoot
                                guard ankle.y - legs(role).foot.standHeight < 0.005 else {
                                    high[key] = nil; ball[key] = nil
                                    continue
                                }
                                measured += 1
                                let p = shown.pitch(foot)
                                if let top = high[key], p < top - 5, p < -5 { ball[key] = min(ball[key] ?? p, p) }
                                high[key] = max(high[key] ?? p, p)
                                if let low = ball[key], p > 5, !reported.contains(key) {
                                    reported.insert(key)
                                    rocks.append("\(key): ball \(Self.f3(low)) then heel \(Self.f3(p)) at t \(Self.f3(t))")
                                }
                            }
                        }
                    }
                }
            }
        }
        print("FEET-ROCK measured \(measured) foot frames, rocks \(rocks.count): " + rocks.prefix(12).joined(separator: "; "))
        #expect(measured > 10000)
        #expect(rocks.isEmpty, "\(rocks.count) feet rock from ball to heel, first \(rocks.first ?? "")")
    }

    // MARK: rank 9, ballroom tango staccato

    /// Ballroom tango is staccato: "Take the step sharply and hold it", "step, delay the movement of the
    /// non-supporting foot, and then quickly take that second step"
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html), and the feet "pick up and place onto
    /// the floor" (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). So the moving foot
    /// waits, travels in at most half of the movement, and holds. The Argentine styles are not staccato
    /// and keep moving through most of the movement (the audit measured 0.68 for tango).
    ///
    /// The 0.5 bound is the movement audit's own choice, not a number from a source: the sources only say
    /// to delay the foot and then move it quickly. One movement may move for up to 0.52 (`staccatoAllowed`).
    static let staccatoMost = 0.5
    /// DG-149, ruled from research (agent-notes/research-ballroom.md): the leader's first rock turn step sets
    /// off with his free toe 5 cm behind his standing heel on the same track (the charted "LF in line with RF,
    /// not across"), so it must move aside within its first centimetre of travel. The solver eases that move
    /// on the foot's clock there (`CouplePoseSolver.besideClockGain`), which cuts the foot's acceleration from
    /// 3.90 to 0.94 mm per (0.01 beat)^2 and lengthens its moving share to 0.510. 0.52 is the ruling's allowance.
    static let staccatoAllowed: [String: Double] = ["ballroom.tango.rock.turn leader 1": 0.52]

    @Test func ballroomTangoFootMovesSharplyThenHolds() {
        var ballroom: [Double] = [], argentine: [Double] = []
        var allowedSeen = Set<String>()
        for track in tracks() where track.travel > 0.001 {
            let fraction = Self.movingFraction(track)
            if track.style == .ballroomTango {
                ballroom.append(fraction)
                let key = "\(track.stepID) \(track.role) \(track.index)"
                let most = Self.staccatoAllowed[key] ?? Self.staccatoMost
                if Self.staccatoAllowed[key] != nil {
                    allowedSeen.insert(key)
                    print("FEET-STACCATO allowed \(key) moving \(Self.f3(fraction)) of \(Self.f3(most))")
                }
                #expect(fraction <= most, "\(track.stepID) m\(track.index) \(track.role): moving \(Self.f3(fraction))")
            } else {
                argentine.append(fraction)
            }
        }
        let mean = { (v: [Double]) in v.reduce(0, +) / Double(max(v.count, 1)) }
        print("FEET-STACCATO ballroom n \(ballroom.count) mean \(Self.f3(mean(ballroom))) max \(Self.f3(ballroom.max() ?? 0))"
              + " | argentine n \(argentine.count) mean \(Self.f3(mean(argentine))) min \(Self.f3(argentine.min() ?? 0))")
        #expect(ballroom.count > 30)
        #expect(allowedSeen == Set(Self.staccatoAllowed.keys), "every allowance names a bundled ballroom movement")
        // Argentine keeps its continuous walk: the moving foot is in motion for most of the movement.
        #expect(mean(argentine) > 0.6)
    }

    // MARK: rank 7, lift per style

    /// Argentine feet brush the floor ("Brush through on every step",
    /// https://web.mit.edu/al24406/www/dance/7june.html); ballroom tango feet "pick up and place onto the
    /// floor" (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA) but skim low. So the
    /// Argentine moving ankle rises at most 1.5 cm, and the ballroom one clearly higher than that but at
    /// most 3 cm. The audit measured 4 cm for every style. The centimetre bounds are not from a source.
    @Test func feetLiftPerStyle() {
        var ballroom: [Double] = [], argentine: [Double] = []
        for track in tracks() where track.travel > 0.001 {
            let peak = track.lift.max() ?? 0
            if track.style == .ballroomTango { ballroom.append(peak) } else { argentine.append(peak) }
        }
        let argentineTop = argentine.max() ?? 0, ballroomLow = ballroom.min() ?? 0, ballroomTop = ballroom.max() ?? 0
        print("FEET-LIFT argentine n \(argentine.count) max \(Self.f3(argentineTop))"
              + " | ballroom n \(ballroom.count) min \(Self.f3(ballroomLow)) max \(Self.f3(ballroomTop))")
        #expect(argentine.count > 300 && ballroom.count > 30)
        #expect(argentineTop <= 0.015, "Argentine feet brush the floor: \(Self.f3(argentineTop)) m")
        #expect(ballroomLow > argentineTop + 0.005, "ballroom feet pick up: \(Self.f3(ballroomLow)) m")
        #expect(ballroomTop <= 0.03, "ballroom feet skim low: \(Self.f3(ballroomTop)) m")
    }

    // MARK: rank 3, the free foot goes around the standing foot

    /// The closest the two ankles may come while the free foot passes. A foot cannot travel through the
    /// other. The tango article closes the feet in two different figures: in the Walk the dancer will
    /// "sharply bring the trail foot to the lead foot on the &-count", and the Promenade closes with "the
    /// ball of the trail foot about even with the instep of the lead foot"
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html, Some Tango Figures). Neither says the
    /// free foot passes beside the standing foot, so the path around it is drawn from anatomy, not a source.
    /// 6 cm between ankle centres, ankles brushing, is not from a source; the audit used 7 cm, which the
    /// solver cannot keep without the partners' legs meeting in tango.sanguchito (agent-notes/feet.md).
    static let ankleGap = 0.06

    @Test func freeFootGoesAroundTheStandingFoot() {
        var near: [(String, Double)] = [], measured = 0
        for track in tracks() where track.travel > 0.001 {
            // A step that starts or ends against the standing foot (a close) is not passing it.
            let gap = { (k: Int) in StepValidator.distance(track.moving[k], track.standing[k]) }
            guard gap(0) > Self.ankleGap, gap(track.moving.count - 1) > Self.ankleGap else { continue }
            measured += 1
            let closest = track.moving.indices.map(gap).min() ?? 0
            if closest < Self.ankleGap - 0.001 {
                near.append(("\(track.stepID) m\(track.index) \(track.role)", closest))
            }
        }
        near.sort { $0.1 < $1.1 }
        print("FEET-PASS measured \(measured), through \(near.count), worst "
              + near.prefix(5).map { "\($0.0) \(Self.f3($0.1))" }.joined(separator: ", "))
        #expect(measured > 300)
        #expect(near.isEmpty, "\(near.count) movements pass through the standing foot, worst \(near.first.map { "\($0.0) \(Self.f3($0.1))" } ?? "")")
    }

    // MARK: rank 8, pivot while the foot carries the weight

    /// A dancer pivots on the standing foot while it carries the weight, then steps: ochos are "Step
    /// Forward with the first foot", "Pivot Forward on the first foot", "Step Forward with the 2nd foot"
    /// (https://sites.google.com/a/malevos-tango.com/home/tangobasics/lesson-3-pivot-ocho), with the weight
    /// kept on the pivoting foot and the free foot held at its ankle
    /// (https://web.mit.edu/al24406/www/dance/7june.html). So in every Argentine movement whose standing
    /// foot turns more than 30 degrees, at least 90 percent of the turn is done before a tenth of the weight
    /// has left that foot; before DG-108 rank 8 it was 10 percent. The 30 degree and 90 percent bounds are not from a
    /// source. The sources are Argentine; ballroom tango keeps its pivot on the weight shift (deferred,
    /// agent-notes/feet.md).
    @Test func pivotsWhileTheFootCarriesTheWeight() {
        var late: [(String, Double)] = [], measured = 0
        // The first sample at which a tenth of the weight has left the standing foot.
        let k = (0...Self.samples).first {
            let t = Double($0) / Double(Self.samples)
            return CouplePoseSolver.smoothstep((t - CouplePoseSolver.weightStarts)
                                               / (CouplePoseSolver.weightArrives - CouplePoseSolver.weightStarts)) >= 0.1
        }!
        for track in tracks() where abs(track.pivot) > 30 && track.style != .ballroomTango {
            measured += 1
            let done = CouplePoseSolver.wrap(track.standingYaw[k] - track.standingYaw[0]) / track.pivot
            if done < 0.9 { late.append(("\(track.stepID) m\(track.index) \(track.role)", done)) }
        }
        late.sort { $0.1 < $1.1 }
        print("FEET-PIVOT measured \(measured) at t \(Double(k) / Double(Self.samples)), late \(late.count), worst "
              + late.prefix(5).map { "\($0.0) \(Self.f3($0.1))" }.joined(separator: ", "))
        #expect(measured > 50)
        #expect(late.isEmpty, "\(late.count) pivots happen while the weight leaves, worst \(late.first.map { "\($0.0) \(Self.f3($0.1))" } ?? "")")
    }

    // MARK: rank 1, the foot passes the collect point at speed

    /// The free foot brushes past the standing foot on its way to the mark, it does not stop there: "Brush
    /// through on every step" (https://web.mit.edu/al24406/www/dance/7june.html), and in ballroom tango the
    /// delayed foot is then taken "quickly" to the second step
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html), one stroke and not two. So in the
    /// middle 60 percent of the foot's own travel window its slowest speed over the floor is at least a
    /// quarter of its peak; the audit measured at most 0.048 with the stop at the collect point. The 0.25
    /// bound is the audit's, not from a source.
    ///
    /// The foot runs along one Catmull Rom curve through the collect point (`FootPath`, DG-118): 0 slow of
    /// 440 on 2026-12-04, against 437 with the old stop at the collect point (agent-notes/collect-r3.md).
    ///
    /// DG-139: which movements brush through is chosen by their geometry, the turn at the collect point
    /// between the way in and the way out (`FootPathTests.collect`). Under 150 degrees the foot brushes
    /// through as above (391 movements). At 179 degrees or more the way out runs
    /// straight back along the way in, and the foot comes to rest at the collect point before it reverses, as
    /// a real foot does: over the 0.01 of the movement centred on its closest approach, sampled finely, it
    /// covers under 0.06 of the ground it covers in its fastest frame (53 movements; before DG-139 they
    /// reversed at speed, all at 0.5 or more, worst 0.812; with one pace floor of 0.35 everywhere the worst was
    /// 0.158, with the floor raised only round a turn back, DG-161, 0.029).
    ///
    /// DG-161: between the two the foot slows with the turn, as `FootPath`'s floor rises from 150 to 179
    /// degrees, and the same measure is checked. From 160 degrees it is under 0.15 (measured worst 0.131,
    /// tango.cruzada leader m3 and m4 at 163.7 degrees; under the single 0.35 floor 0.214 to 0.414). Under 160
    /// it still brushes, at least 0.25 as above (measured 0.339 to 0.651, ballroom.tango.walks). The bounds are
    /// those measures with a small margin, not a source; 150, 160, 179 are unsourced (agent-notes/path-r10.md,
    /// agent-notes/path-r12.md).
    ///
    /// DG-165: a foot that misses its own side's collect point by 5 mm or more may have been routed beside the
    /// standing foot (DG-138, `FootPathTests.routeCollects`): it collects on its marks' side, in the standing foot's
    /// frame as that foot turns. Where it passes such a route's collect knot within 5 mm, that knot and the turn
    /// there along the route stand in for the collect point and its turn (tango.parada follower m1: 172.5 degrees
    /// on its own side, 30.5 along the route, so a brush, slowest 0.323). A movement turning 150 degrees or more
    /// that passes neither is not judged, and none may be left so.
    ///
    /// A pivot with the free foot collected beside the standing ankle is the other exception, ruled by the main
    /// session on 2026-12-05 from the research ruling "collect, pivot, then step out" (agent-notes/research-ballroom.md,
    /// DG-138): the foot is meant to rest there while the standing foot turns, so it is not held to brushing
    /// through. Chosen by geometry, never by name (`CouplePoseSolver.collectedThroughPivot`: the standing foot turns
    /// 30 degrees or more while the free ankle is within 0.125 m, and the free foot travels under 0.7 as far against
    /// the standing foot as over the floor), and checked the other way: such a foot stays within 0.125 m of the
    /// standing ankle throughout and rests, its slowest through the middle under 0.25 of its peak (11 movements,
    /// tango.giro.right and tango.media.luna leader pivots, agent-notes/solver-r11.md).
    /// The least turn of the standing foot between two frames (of `samples` per movement) that counts as pivoting,
    /// degrees: above rounding, so a standing foot that does not turn has no pivot window. Unsourced.
    static let turning = 0.01

    @Test func freeFootPassesTheCollectPointAtSpeed() {
        var slow: [(String, Double)] = [], moving: [(String, Double)] = [], measured = 0, resting = 0, turning = 0
        var pivoting = 0, notResting: [(String, Double)] = []
        var worstRest = 0.0, offCollect = 0, routed = 0, turningWrong: [(String, Double)] = []
        for track in tracks() where track.travel > 0.05 {
            let action = StyleAction.of(track.style)
            let span = action.footArrives - action.footStarts
            let lo = Int(((action.footStarts + 0.2 * span) * Double(Self.samples)).rounded(.up))
            let hi = Int(((action.footArrives - 0.2 * span) * Double(Self.samples)).rounded(.down))
            let speeds = zip(track.moving, track.moving.dropFirst()).map { StepValidator.distance($0, $1) }
            guard let peak = speeds.max(), peak > 0, hi > lo else { continue }
            let name = "\(track.stepID) m\(track.index) \(track.role)"
            let step = CouplePoseSolverTests.library.first { $0.id == track.stepID }
            let collect = step.flatMap { FootPathTests.collect($0, track.role, track.index, solver.dimensions) }
            if CouplePoseSolver.collectedThroughPivot(moving: track.moving, standing: track.standing,
                                                      standingYaw: track.standingYaw) {
                // Collected through the pivot: the foot rests beside the standing ankle while it turns, then steps
                // (main session's ruling, 2026-12-05). So it must stay beside and must rest, not brush through.
                pivoting += 1
                let ratio = (speeds[lo..<hi].min() ?? 0) / peak
                // Widest over the pivot window only, the frames where the standing foot turns: the foot must stay
                // collected while the turn carries it, and may then step out to its mark once the turn is done, as her
                // straight steps in the giro do (collect, pivot, then step out: R1, rulings T2 and T3,
                // agent-notes/giro2-r14.md). Over the whole movement it would count that step as leaving the ankle.
                let widest = track.moving.indices.dropFirst().filter {
                    abs(CouplePoseSolver.wrap(track.standingYaw[$0] - track.standingYaw[$0 - 1])) > Self.turning
                }.flatMap { [$0 - 1, $0] }.map { StepValidator.distance(track.moving[$0], track.standing[$0]) }.max() ?? 0
                if ratio >= 0.25 || widest > CouplePoseSolver.collectedWithin + 1e-9 { notResting.append((name, ratio)) }
                continue
            }
            // The frames are too coarse to see a stop (a reversal inside one frame covers little ground whatever
            // the speed), so the four frames round the point nearest the collect point are sampled again 100
            // times each, and the ground the foot covers over the 0.01 of the movement centred on its closest
            // approach is compared with its peak per frame. Also returns how far that approach misses the point,
            // which may move with the movement fraction (a route's collect knot turns with the standing foot).
            func nearCollect(_ point: (Double) -> SIMD2<Double>) -> (share: Double, miss: Double)? {
                guard let step else { return nil }
                let k = track.moving.indices.min {
                    StepValidator.distance(track.moving[$0], point(Double($0) / Double(Self.samples)))
                        < StepValidator.distance(track.moving[$1], point(Double($1) / Double(Self.samples))) }!
                let m = step.movements[track.index], seq = CouplePoseSolverTests.single(step)
                let left = StepValidator.distance(track.moving[k], { let b = solver.pose(sequence: seq,
                    atBeat: m.startBeat + min(Double(k) / Double(Self.samples), 1 - 1e-6) * m.beats, role: track.role)
                    return SIMD2(b.leftFoot.x, -b.leftFoot.z) }()) < 1e-9
                let fine = (0...400).map { j -> (foot: SIMD2<Double>, point: SIMD2<Double>) in
                    let t = min(max((Double(k) - 2 + Double(j) / 100) / Double(Self.samples), 0), 1 - 1e-6)
                    let b = solver.pose(sequence: seq, atBeat: m.startBeat + t * m.beats, role: track.role)
                    let a = left ? b.leftFoot : b.rightFoot
                    return (SIMD2(a.x, -a.z), point(t))
                }
                let c = fine.indices.min { StepValidator.distance(fine[$0].foot, fine[$0].point)
                    < StepValidator.distance(fine[$1].foot, fine[$1].point) }!
                let window = max(c - 50, 0)..<min(c + 50, fine.count - 1)
                let covered = window.map { StepValidator.distance(fine[$0 + 1].foot, fine[$0].foot) }.reduce(0, +)
                return (covered / (Double(window.count) / 100) / peak, StepValidator.distance(fine[c].foot, fine[c].point))
            }
            // DG-165: a foot that misses its own side's collect point may have been routed beside the standing foot
            // (DG-138); then the collect point and the turn are the route's, and it is judged by that turn.
            var turn = collect?.turn ?? 0
            var near = collect.flatMap { c in turn >= 150 ? nearCollect { _ in c.point } : nil }
            if let n = near, n.miss >= 0.005, let step,
               let route = FootPathTests.routeCollects(step, track.role, track.index, solver.dimensions) {
                for knot in route.knots {
                    guard let n = nearCollect({ CouplePoseSolver.fromLocal(knot.local, route.frame($0)) }), n.miss < 0.005
                    else { continue }
                    routed += 1
                    print("FEET-COLLECT-ROUTED \(name) turn \(Self.f3(turn)) on its own side, \(Self.f3(knot.turn)) along the route, near \(Self.f3(n.share))")
                    turn = knot.turn
                    near = n
                    break
                }
            }
            if turn >= 179, let near = near?.share {
                resting += 1
                worstRest = max(worstRest, near)
                if near >= 0.06 { moving.append((name, near)) }
                continue
            }
            if turn >= 150, let near {
                guard near.miss < 0.005 else { offCollect += 1; continue }
                turning += 1
                print("FEET-COLLECT-TURNING \(name) turn \(Self.f3(turn)) near \(Self.f3(near.share))")
                if turn >= 160 ? near.share >= 0.15 : near.share < 0.25 {
                    turningWrong.append(("\(name) turn \(Self.f3(turn))", near.share))
                }
                continue
            }
            measured += 1
            let ratio = (speeds[lo..<hi].min() ?? 0) / peak
            if near != nil { print("FEET-COLLECT-BRUSH \(name) turn \(Self.f3(turn)) slowest \(Self.f3(ratio))") }
            if ratio < 0.25 { slow.append((name, ratio)) }
        }
        slow.sort { $0.1 < $1.1 }
        moving.sort { $0.1 > $1.1 }
        print("FEET-COLLECT measured \(measured), resting \(resting) (worst \(Self.f3(worstRest))), turning \(turning) (off the collect point \(offCollect), routed \(routed)), pivoting \(pivoting), slow \(slow.count), worst "
              + slow.prefix(5).map { "\($0.0) \(Self.f3($0.1))" }.joined(separator: ", "))
        #expect(measured > 300)
        #expect(resting >= 50, "the hairpin movements are found, so their rest is checked")
        #expect(pivoting >= 11, "the pivots collected beside the standing foot are found, so their rest is checked")
        #expect(notResting.isEmpty, "\(notResting.count) collected pivots brush through or leave the ankle, \(notResting.first.map { "\($0.0) \(Self.f3($0.1))" } ?? "")")
        #expect(slow.count == 0, "\(slow.count) movements stop at the collect point, worst \(slow.first.map { "\($0.0) \(Self.f3($0.1))" } ?? "")")
        #expect(offCollect == 0, "\(offCollect) movements turning 150 degrees or more pass neither their collect point nor a route's, so they are not judged")
        // 14 since back.corte follower m3 goes straight to its mark (her collect is off after his longer RF back, DG-138).
        #expect(turning >= 14, "the movements turning 150 to 179 degrees are found, so their pace is checked")
        #expect(turningWrong.isEmpty, "\(turningWrong.count) movements turning 150 to 179 degrees do not slow with the turn, \(turningWrong.map { "\($0.0) \(Self.f3($0.1))" }.joined(separator: ", "))")
        #expect(moving.isEmpty, "\(moving.count) movements turn straight back at the collect point without resting, worst \(moving.first.map { "\($0.0) \(Self.f3($0.1))" } ?? "")")
    }

    // MARK: rank 2, ballroom tango holds its level

    /// "There is no rise & fall action in Tango. The body level should remain constant throughout"
    /// (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA), danced with "hips forward and
    /// knees flexed" (https://rounddancing.net/dance/articles/guest/finch/tangointro.html). So in every
    /// ballroom tango figure each dancer's pelvis stays within 2 cm of one height; the audit measured 5 to 9
    /// cm. The 2 cm bound is not from a source. The Argentine walk keeps its softer action and is only
    /// printed (`pelvisRangesMeasured`).
    ///
    /// Measured on the poses the app draws: the mannequin's and the human figures' (`Drawn`), after
    /// `PoseDetail.grounded`. The solver alone still dips, because the staccato clock holds the trailing foot
    /// back while the body travels and the solver keeps every ankle flat on its mark (DG-117); grounding then
    /// lets that foot onto its ball, at most `heelRoom` (25 degrees), and lifts the hips back toward their
    /// standing height. The back heel lifting in a tango stride is not from a source.
    ///
    /// Known issue, not fixed: the release fades in with the shortfall and stays off a foot on a toe lead,
    /// so the drawn pelvis still moves 1 to 9 cm (agent-notes/motion-r4.md); the walks follower and side
    /// step leader stay a few millimetres above their neutral clock range. If the
    /// level ever holds, the known issue goes unrecorded and this fails.
    /// Pelvis range per ballroom figure and role, the larger of mannequin and human, measured 2026-12-04
    /// with the heel room, against 0.017 to 0.109 before it. Measured again after the toe releasing foot
    /// lost its room (agent-notes/motion-r5.md): every row the same to 0.1 mm. Repinned 2026-12-04 after
    /// the toe releasing foot got toe room and the moving foot waits for `footStarts` before turning to its
    /// lead (agent-notes/motion-r6.md): walks follower 0.091 to 0.085, promenade follower 0.059 to 0.038,
    /// side step leader 0.058 to 0.037, rock turn leader 0.045 to 0.038, no row higher. Repinned again after her
    /// RF walk stride was matched to his (DG-117, agent-notes/content-r9.md): walks follower 0.085 to 0.041, the
    /// leader's own 0.042, no row higher. The five step (DG-123) pinned as measured when it was bundled, 2026-12-05
    /// (agent-notes/content-r11.md): follower 0.062 and leader 0.045, both the human figure's. They are its own
    /// values, not a target: the follower's is the highest row, mostly from her pivot on the closed promenade's
    /// third step, which the bundled promenade does with less travel.
    static let pinnedLevel: [String: Double] = [
        "ballroom.tango.walks follower": 0.041, "ballroom.tango.side.step follower": 0.060,
        "ballroom.tango.rock.turn follower": 0.059, "ballroom.tango.promenade follower": 0.038,
        "ballroom.tango.side.step leader": 0.037, "ballroom.tango.rock.turn leader": 0.038,
        "ballroom.tango.promenade leader": 0.042, "ballroom.tango.walks leader": 0.042,
        "ballroom.tango.open.reverse.turn follower": 0.042, "ballroom.tango.back.corte follower": 0.017,
        "ballroom.tango.open.reverse.turn leader": 0.014, "ballroom.tango.back.corte leader": 0.016,
        "ballroom.tango.pause leader": 0, "ballroom.tango.pause follower": 0,
        "ballroom.tango.five.step follower": 0.062, "ballroom.tango.five.step leader": 0.045,
    ]

    @Test func ballroomTangoHoldsItsLevel() {
        let drawn = [Drawn.mannequin, .human].map { pelvisRanges($0, styles: [.ballroomTango]) }
        let ballroom = drawn[0].keys.map { key in (key, drawn.map { $0[key] ?? .infinity }.max()!) }
            .sorted { $0.1 > $1.1 }
        print("FEET-LEVEL ballroom " + ballroom.map { "\($0.0) \(Self.f3($0.1))" }.joined(separator: ", "))
        #expect(ballroom.count >= 10)
        // The bob must not grow while the 2 cm target waits: each figure keeps within 3 mm of the range
        // measured on 2026-12-04 (agent-notes/motion-r6.md), and a new figure needs its own row here.
        for row in ballroom {
            guard let pinned = Self.pinnedLevel[row.0] else {
                Issue.record("\(row.0) has no pinned pelvis range")
                continue
            }
            #expect(row.1 <= pinned + 0.003, "\(row.0): drawn pelvis moves \(Self.f3(row.1)) m, pinned at \(Self.f3(pinned))")
        }
        withKnownIssue("ballroom tango still rises and falls, DG-108 rank 2") {
            for row in ballroom {
                #expect(row.1 <= 0.02, "\(row.0): pelvis moves \(Self.f3(row.1)) m")
            }
        }
    }
}
