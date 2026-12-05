import Foundation
import Testing
@testable import DanceGuruKit

/// The DG-66 ballroom tango figures authored in `scripts/content/author_steps_ballroom.py`, checked against
/// the timing and footwork in agent-notes/ballroom-research.md (ISTD and WDSF syllabus descriptions).
/// A slow is two beats and a quick one beat.
@Suite("Ballroom tango figures")
struct BallroomFigureTests {
    static func bundled(_ id: String) throws -> Step { try GiroAxisTests.bundled(id) }

    /// Each figure's rhythm in beats, as the syllabus counts it.
    static let timing: [String: [Double]] = [
        "ballroom.tango.walks": [2, 2, 1, 1, 2, 1, 1, 2],                  // S S, link Q Q, promenade S Q Q S
        "ballroom.tango.promenade": [1, 1, 2, 1, 1, 2],                    // link Q Q, then S Q Q S
        "ballroom.tango.side.step": [1, 1, 2, 2, 1, 1, 2, 1, 1, 2],        // Q Q S, rock turn S Q Q S Q Q S
        "ballroom.tango.rock.turn": [2, 2, 1, 1, 2, 1, 1, 2],              // LF walk S, rock turn S Q Q S Q Q S
        "ballroom.tango.back.corte": [2, 1, 1, 2],                         // S Q Q S
        "ballroom.tango.pause": [2],
        "ballroom.tango.open.reverse.turn": [1, 1, 2, 1, 1, 2],            // Q Q S, closed finish Q Q S
        "ballroom.tango.five.step": [1, 1, 1, 1, 2, 2, 1, 1, 2],          // Q Q Q Q S, closed promenade S Q Q S
    ]

    @Test func everyFigureKeepsItsSyllabusRhythm() throws {
        let ids = Set(try StepLibrary.loadBundled().filter { $0.style == .ballroomTango }.map(\.id))
        #expect(ids == Set(Self.timing.keys), "ballroom figures are \(ids.sorted())")
        for (id, beats) in Self.timing {
            let step = try Self.bundled(id)
            #expect(step.movements.map(\.beats) == beats, "\(id)")
            #expect(step.dance == .ballroom && step.embrace == .close, "\(id)")
        }
    }

    /// Ballroom tango is a walking dance: every movement but the pause changes weight, so the leader goes
    /// left, right, left from the right foot, and the follower mirrors them on the other foot.
    ///
    /// One charted exception: the five step's last step "place LF to side in PP without weight" (lady RF), de Boer,
    /// http://dance.djurredeboer.nl/standard/tango/five_step.html (DG-123). Both stay on the foot they stood on,
    /// and the closed promenade's first step takes the weight onto the placed foot, so the alternation goes on
    /// from there.
    static let withoutWeight: [String: Int] = ["ballroom.tango.five.step": 4]

    @Test func everyStepChangesWeightAndTheFollowerMirrors() throws {
        for id in Self.timing.keys where id != "ballroom.tango.pause" {
            let step = try Self.bundled(id)
            #expect(step.start.leader.weight == .right && step.start.follower.weight == .left, "\(id)")
            var before = step.start
            for (i, m) in step.movements.enumerated() {
                if Self.withoutWeight[id] == i {
                    #expect(m.leader.weight == before.leader.weight && m.follower.weight == before.follower.weight,
                            "\(id) movement \(i) is placed without weight")
                    let free = before.leader.weight.other
                    #expect(m.leader.placement(free).pos != before.leader.placement(free).pos,
                            "\(id) movement \(i): the free foot is placed")
                } else {
                    #expect(m.leader.weight == before.leader.weight.other, "\(id) movement \(i)")
                }
                #expect(m.follower.weight == m.leader.weight.other, "\(id) movement \(i)")
                before = m.end
            }
        }
        let pause = try Self.bundled("ballroom.tango.pause")
        #expect(pause.movements.allSatisfy { $0.leader.weight == .right && $0.follower.weight == .left })
    }

    /// Closed position: the follower stands in front and a little to the leader's right, each of their feet
    /// paired with the leader's opposite foot, 0.06 m to the right and 0.32 m ahead.
    @Test func everyFigureStartsInClosedPositionOffsetToTheRight() throws {
        for id in Self.timing.keys {
            let s = try Self.bundled(id).start
            let right = s.follower.right.pos - s.leader.left.pos, left = s.follower.left.pos - s.leader.right.pos
            for d in [right, left] {
                #expect(abs(d.x - 0.06) < 1e-9 && abs(d.y - 0.32) < 1e-9, "\(id): offset \(d)")
            }
            #expect(s.follower.left.angle == 180 && s.follower.right.angle == 180, "\(id): the follower faces the leader")
        }
    }

    /// The link turns the follower to their right into promenade position (their feet a quarter turn from facing
    /// the leader), the promenade S Q travels in it, and the last Q S closes again facing the leader. The quarter
    /// turn is complete on link step 2 (de Boer, progressive link: a quarter turn right between 1 and 2), so the
    /// follower's standing foot already faces 90 there, not the 135 of a turn still in progress.
    @Test func linkOpensIntoPromenadeAndTheFigureClosesAgain() throws {
        let step = try Self.bundled("ballroom.tango.promenade")
        let feet = step.movements.map { $0.follower.placement($0.follower.weight).angle }
        #expect(feet == [180, 90, 90, 90, 180, 180], "the follower's standing foot faces \(feet)")
        #expect(step.movements.allSatisfy { $0.leader.left.angle == 0 && $0.leader.right.angle == 0 },
                "the leader's feet stay facing the line of dance")
        let side = step.movements[2].leader.left.pos - step.movements[1].leader.left.pos
        #expect(side.x < -0.15 && side.y > 0.15, "the slow travels forward and to the leader's left, the way the promenade opens, \(side)")
    }

    /// DG-97, walks and link against the charts. de Boer's LF walk
    /// (http://dance.djurredeboer.nl/standard/tango/walk_LF.html) faces LOD after "1/8 to L before step 1", and
    /// "Over consecutive LF and RF Walks, more or less gradual turn may be made". Dance Central's progressive link
    /// (https://www.dancecentral.info/ballroom/international-style/tango/progressive-link/): "Walks naturally curve
    /// to left", so a link after two walks begun facing DW starts with the man's feet pointing along LOD; step 1 has
    /// no turn and step 2 is facing DW, an eighth back to the right for his feet. The follower turns a quarter right
    /// on step 2, from backing LOD (225) to facing DC (90). In this figure's frame DW is 0 and LOD is 45, so the
    /// leader's standing foot faces 22.5, 45, 45, then 0 to the end, and the follower's faces the leader until
    /// promenade.
    @Test func walksCurveAnEighthLeftAndTheLinkTurnsBackIntoPromenade() throws {
        let step = try Self.bundled("ballroom.tango.walks")
        let leader = step.movements.map { $0.leader.placement($0.leader.weight).angle }
        let follower = step.movements.map { $0.follower.placement($0.follower.weight).angle }
        #expect(leader == [22.5, 45, 45, 0, 0, 0, 0, 0], "the leader's standing foot faces \(leader)")
        #expect(follower == [202.5, 225, 225, 90, 90, 90, 180, 180], "the follower's standing foot faces \(follower)")
        // Each walk travels along the facing it turns to: mostly forward, at least a walk's length less the close.
        for (i, foot) in [(0, Foot.left), (1, Foot.right)] {
            let before = i == 0 ? step.start.leader : step.movements[i - 1].leader
            let to = step.movements[i].leader.placement(foot)
            let d = to.pos - before.placement(foot).pos, a = to.angle * .pi / 180
            let ahead = -d.x * sin(a) + d.y * cos(a), side = d.x * cos(a) + d.y * sin(a)
            #expect(ahead >= 0.15 && abs(side) < 0.1, "walk \(i + 1) travels \(ahead) ahead, \(side) to the side")
        }
    }

    /// DG-117: "the backward stride of the follower will perfectly match the forward stride of partner" (Fisher,
    /// https://www.rounddancing.net/dance/articles/guest/fisher/anintroductionleadandfollow.html, ruling in
    /// agent-notes/research-ballroom.md). On both tango walks the follower's feet end as far apart, ankle to ankle,
    /// as the leader's, within 0.02 m, and each is the 0.30 m walk (WALK in author_steps_ballroom.py, unsourced as
    /// a number, DG-87) within 0.02 m. Before DG-117 the RF walk split her feet 0.380 m against his 0.265 m.
    @Test func backwardWalkStrideMatchesTheForwardWalk() throws {
        let step = try Self.bundled("ballroom.tango.walks")
        for i in 0..<2 {
            let m = step.movements[i]
            let split = Role.allCases.map { role -> Double in
                let p = m.end.pose(for: role)
                return StepValidator.distance(p.left.pos, p.right.pos)
            }
            #expect(abs(split[0] - split[1]) <= 0.02, "walk \(i + 1): leader split \(split[0]) m, follower \(split[1]) m")
            for s in split { #expect(abs(s - 0.30) <= 0.02, "walk \(i + 1): split \(s) m, not a 0.30 m walk") }
        }
    }

    /// Rock turn: a quarter turn right through the rock (S Q Q), back to facing the rock turn's own start through
    /// the closed finish (S Q Q S). Feet turn with the leader, and the follower stays facing them. The angles are
    /// measured from the facing the rock turn begins in, `rockTurnBase`.
    @Test func rockTurnGoesAQuarterRightAndBack() throws {
        for (id, first) in Self.rockTurnStart {
            let step = try Self.bundled(id)
            let base = Self.rockTurnBase[id]!
            let leader = step.movements[first...].map { $0.leader.placement($0.leader.weight).angle - base }
            #expect(leader.min() == -90 && leader.last == 0, "\(id): the leader's standing foot faces \(leader) from \(base)")
            for m in step.movements {
                let f = m.follower.placement(m.follower.weight).angle, l = m.leader.placement(m.leader.weight).angle
                #expect(f - l == 180, "\(id): follower faces \(f) against leader \(l)")
            }
        }
    }

    /// DG-98, the progressive side step against de Boer's chart
    /// (http://dance.djurredeboer.nl/standard/tango/side_step.html): steps 1 and 3 face "between DW and LOD" and
    /// then "LOD", "1/8 to L gradually over 1-3", and at a corner it ends "Facing DW of new LOD" followed by the
    /// rock turn. So the rock turn is danced in that turned frame, an eighth left of the start (45 in this
    /// figure's frame), and the figure ends turned 45 to the left: the leader's standing foot faces 15, 30, 45 on
    /// the side step, and the rock turn's own angles are taken from 45.
    @Test func sideStepTurnsAnEighthLeftAndTheRockTurnFollowsInThatFrame() throws {
        let step = try Self.bundled("ballroom.tango.side.step")
        let leader = step.movements.map { $0.leader.placement($0.leader.weight).angle }
        #expect(Array(leader.prefix(3)) == [15, 30, 45], "the side step faces \(leader.prefix(3))")
        #expect(Array(leader.dropFirst(3)) == [22.5, 0, -45, -45, -45, 45, 45], "the rock turn faces \(leader.dropFirst(3))")
        #expect(step.netTurn == 45, "the figure ends turned \(step.netTurn)")
    }

    /// Index of rock turn step `n` (1 to 7) in each figure that contains the rock turn: after the walk in, or
    /// after the side step's Q Q S.
    static let rockTurnStart = ["ballroom.tango.rock.turn": 1, "ballroom.tango.side.step": 3]
    /// The facing the rock turn begins in: DW for the rock turn after a LF walk, an eighth left of that after the
    /// progressive side step at a corner (DG-98).
    static let rockTurnBase: [String: Double] = ["ballroom.tango.rock.turn": 0, "ballroom.tango.side.step": 45]

    /// Where `foot` lands, measured from the dancer's other foot in the dancer's facing after the step:
    /// (to their right, ahead).
    static func landing(_ pose: DancerPose, _ foot: Foot) -> (side: Double, ahead: Double) {
        let moved = pose.placement(foot), other = pose.placement(foot.other)
        let d = moved.pos - other.pos, a = moved.angle * .pi / 180
        return (d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a))
    }

    /// DG-88, rock turn shape against de Boer's rock turn chart
    /// (http://dance.djurredeboer.nl/standard/tango/rock_turn.html). Follower step 2 is forward and a little to
    /// the side, so their right lands ahead of their left and to their right of it, not straight in line. Step 3
    /// is a rock back onto the left: the left foot only moves as far as the eighth of a turn carries it, under a
    /// quarter metre, not a third of a metre. Step 6 is a quick side step: the follower's right travels under
    /// 0.6 m on one beat. The leader's quarter turn left comes between steps 5 and 6: step 5 still faces the
    /// rock's -90 and step 6 faces the start.
    @Test func rockTurnStepsTakeTheShapeTheChartGives() throws {
        for (id, first) in Self.rockTurnStart {
            let step = try Self.bundled(id)
            func end(_ n: Int) -> CouplePose { step.movements[first + n - 1].end }
            let two = Self.landing(end(2).follower, .right)
            #expect(two.side >= 0.04 && two.ahead >= 0.04,
                    "\(id): follower step 2 lands \(two.side) to the right and \(two.ahead) ahead of their left")
            let rock = StepValidator.distance(end(3).follower.left.pos, end(2).follower.left.pos)
            #expect(rock < 0.25, "\(id): the rock moves the follower's left \(rock) m")
            let six = StepValidator.distance(end(6).follower.right.pos, end(5).follower.right.pos)
            #expect(six < 0.6, "\(id): the follower's right travels \(six) m on the quick of step 6")
            let base = Self.rockTurnBase[id]!
            for n in [4, 5] {
                #expect(end(n).leader.left.angle == base - 90 && end(n).leader.right.angle == base - 90,
                        "\(id): the leader's feet face \(end(n).leader.left.angle) on step \(n)")
            }
            #expect(end(6).leader.left.angle == base && end(6).leader.right.angle == base, "\(id): step 6 faces the start")
        }
    }

    /// DG-100, the rock turn's closed finish against de Boer's chart
    /// (http://dance.djurredeboer.nl/standard/tango/rock_turn.html): man step 6 "LF to side & slightly fwd",
    /// step 7 "RF closes to LF, slightly behind"; lady step 6 "RF to side & slightly back", step 7 "LF closes to
    /// RF, slightly in front"; "Steps 5-7 are known as a Closed Finish". A side step that the close then follows
    /// has to be wide enough to see: the leader's left lands at least 0.15 m to the left of the right and a
    /// little forward, and the leader's right then travels at least 0.15 m to close. The follower's right still
    /// travels under 0.6 m on the quick of step 6.
    @Test func rockTurnClosedFinishIsASideStepAndAVisibleClose() throws {
        for (id, first) in Self.rockTurnStart {
            let step = try Self.bundled(id)
            func end(_ n: Int) -> CouplePose { step.movements[first + n - 1].end }
            let six = Self.landing(end(6).leader, .left)
            #expect(six.side <= -0.15 && six.ahead > 0 && six.ahead < -six.side,
                    "\(id): leader step 6 lands \(six.side) to the right and \(six.ahead) ahead of their right")
            let close = StepValidator.distance(end(7).leader.right.pos, end(6).leader.right.pos)
            #expect(close >= 0.15, "\(id): the leader's right travels \(close) m to close")
            let her = StepValidator.distance(end(6).follower.right.pos, end(5).follower.right.pos)
            #expect(her < 0.6, "\(id): the follower's right travels \(her) m on the quick of step 6")
        }
    }

    /// DG-87, the tango close. de Boer's rock turn step 7 (http://dance.djurredeboer.nl/standard/tango/rock_turn.html)
    /// closes the leader's right "slightly behind" the left and the follower's left "slightly in front" of the
    /// right; Finch (https://rounddancing.net/dance/articles/guest/finch/advancedtango.html) puts the ball of the
    /// right at the instep of the left, and Garza (https://rounddancing.net/dance/articles/guest/garza/tango.html)
    /// gives the number: "right foot 2-3 inches back, so toe of right foot is level with middle of left foot".
    /// So at the start and the end of every figure the leader's right sits 2 to 3 inches (0.051 to 0.076 m)
    /// behind their left, and the follower's left the same distance in front of their right, each measured along
    /// the dancer's own facing.
    @Test func closedFeetFollowTheTangoClose() throws {
        func ahead(_ pose: DancerPose, of foot: Foot) -> Double {
            let d = pose.placement(foot.other).pos - pose.placement(foot).pos
            let a = pose.placement(foot).angle * .pi / 180
            return -d.x * sin(a) + d.y * cos(a)
        }
        for id in Self.timing.keys {
            let step = try Self.bundled(id)
            for (when, pose) in [("start", step.start), ("end", step.end)] {
                let leader = ahead(pose.leader, of: .left), follower = ahead(pose.follower, of: .right)
                #expect(leader <= -0.051 && leader >= -0.076, "\(id) \(when): the leader's right is \(leader) ahead of their left")
                #expect(follower >= 0.051 && follower <= 0.076, "\(id) \(when): the follower's left is \(follower) ahead of their right")
            }
        }
    }

    /// A cue that names a direction of travel ("Small step back with your left", "Right foot forward, start
    /// turning right", "Right foot forward in line with your partner") moves that foot that way: at least
    /// 0.08 m, mostly along the dancer's facing before the step, and on the named side of it. Whatever follows
    /// "forward" or "back" in the cue, it is checked (DG-168), with three readings the syllabus gives:
    /// - "forward and a little to the side" (de Boer rock_turn.html, lady step 2) says where the foot lands
    ///   from the standing foot, as "to the side and a little back" does, so it is measured from there, in
    ///   the facing the foot lands in;
    /// - "back with the turn" turns on the step, so it is measured in the facing after the step, the chart's
    ///   alignment for it ("LF back, backing LOD", de Boer open_reverse_turn.html step 3);
    /// - "forward and across in promenade" travels along the promenade line, the couple's line of travel in
    ///   promenade position, not the feet's facing, so it is measured along the way the centre of the four
    ///   feet travels on that movement.
    /// "With the turn" is the only cue form measured in the facing after the step: there the chart puts the
    /// turn on the step itself. Every other cue is measured in the facing before it, so a foot that goes the
    /// wrong way on a step that also turns is still caught.
    /// Cues such as "Left foot to the side and a little back" do not start with a direction, so they are skipped.
    @Test func travelCuesMoveTheFootThatWay() throws {
        let travel = #/^(?:(?:Small step|Walk) (?<dir1>forward|back) with your (?<foot1>left|right)|(?<foot2>Left|Right) foot (?<dir2>forward|back)\b)/#
        var checked = 0
        for id in Self.timing.keys {
            let step = try Self.bundled(id)
            var before = step.start
            for (i, m) in step.movements.enumerated() {
                for role in [Role.leader, .follower] {
                    guard let match = m.cue.text(for: role).firstMatch(of: travel) else { continue }
                    let footName = String(match.foot1 ?? match.foot2 ?? "").lowercased()
                    let back = (match.dir1 ?? match.dir2) == "back"
                    let text = m.cue.text(for: role)
                    let from = footName == "left" ? before.pose(for: role).left : before.pose(for: role).right
                    let standing = footName == "left" ? before.pose(for: role).right : before.pose(for: role).left
                    let to = footName == "left" ? m.end.pose(for: role).left : m.end.pose(for: role).right
                    let landing = text.contains("a little to the side") || text.contains("slightly to the side")
                    let d = to.pos - (landing ? standing.pos : from.pos)
                    let a = (landing || text.contains("with the turn") ? to.angle : from.angle) * .pi / 180
                    var ahead = -d.x * sin(a) + d.y * cos(a), side = d.x * cos(a) + d.y * sin(a)
                    if text.contains("in promenade") {
                        func centre(_ c: CouplePose) -> SIMD2<Double> {
                            (c.leader.left.pos + c.leader.right.pos + c.follower.left.pos + c.follower.right.pos) / 4
                        }
                        let line = centre(m.end) - centre(before), n = (line * line).sum().squareRoot()
                        #expect(n > 0.05, "\(id) movement \(i): the couple does not travel in promenade")
                        let u = line / max(n, 1e-9)
                        ahead = (d * u).sum(); side = d.x * u.y - d.y * u.x
                    }
                    let along = back ? -ahead : ahead
                    let message: Comment = "\(id) movement \(i) \(role) \(footName): \"\(text)\" travels \(ahead) ahead, \(side) to the side"
                    if id == "ballroom.tango.open.reverse.turn" && i == 2 && role == .follower {
                        // DEFER(DG-168): her step 3 RF "forward in line" travels 0.255 m back from where it stood
                        // (0.225 m to the side). Measured from her standing LF, in the facing it lands in, it lands
                        // 0.121 m ahead and 0.214 m to the side, so it fails that reading too. Her step 1 RF back
                        // along DC leaves the RF ahead of her along LOD after the 3/8 turn; the reshape needs about
                        // 0.4 m of couple travel along LOD over steps 2 and 3 and a route for her round him
                        // (agent-notes/content-r12.md, DG-168).
                        withKnownIssue("in-line ORT her step 3, DG-168") { #expect(along >= 0.08 && along > abs(side), message) }
                    } else {
                        #expect(along >= 0.08 && along > abs(side), message)
                    }
                    checked += 1
                }
                before = m.end
            }
        }
        #expect(checked >= 30, "only \(checked) travel cues found")
    }

    /// Where a forward or back cue's foot lands (DG-168): ahead of the standing foot for "forward", behind it for
    /// "back", by at least 0.05 m and more along than to the side, measured in the facing the foot lands in. This
    /// is the chart's own reading of a step as a placing of the foot ("LF fwd", "RF back"), and it catches a step
    /// that travels the right way but lands short of or beside the standing foot, which
    /// `travelCuesMoveTheFootThatWay` does not. Two cue forms are left out, each for a chart reason:
    /// - "across" ("Left foot forward across your body", de Boer back_corte.html lady step 2, "LF fwd in CBMP"):
    ///   CBMP places the foot across the front of the body, onto the standing foot's line, so it lands as much to
    ///   the side as ahead;
    /// - "in promenade" ("Right foot forward and across in promenade", de Boer closed_promenade.html, "RF fwd and
    ///   across in PP and CBMP"): the step travels along the promenade line, not the dancer's facing, which
    ///   `travelCuesMoveTheFootThatWay` measures.
    @Test func forwardAndBackCuesLandThatWayOfTheStandingFoot() throws {
        let travel = #/^(?:(?:Small step|Walk) (?<dir1>forward|back) with your (?<foot1>left|right)|(?<foot2>Left|Right) foot (?<dir2>forward|back)\b)/#
        let known: [String: String] = [
            // DEFER(DG-111): rock turn step 5, his RF back lands 0.04 m forward of his LF and 0.12 m to the side,
            // her LF forward 0.053 m ahead and 0.094 m to the side; the chart has a full step (CBMP, de Boer
            // rock_turn.html step 5). The side step ends with the same rock turn.
            "ballroom.tango.rock.turn 5 leader": "DG-111", "ballroom.tango.rock.turn 5 follower": "DG-111",
            "ballroom.tango.side.step 7 leader": "DG-111", "ballroom.tango.side.step 7 follower": "DG-111",
            // DEFER(DG-172): five step her step 3 "Right foot forward, outside your partner" lands 0.089 m ahead of
            // her LF and 0.147 m to the side; a possible CBMP outside partner defect.
            "ballroom.tango.five.step 2 follower": "DG-172",
            // DEFER(DG-168): the in line open reverse turn, her steps 3 and 4 (agent-notes/content-r12.md).
            "ballroom.tango.open.reverse.turn 2 follower": "DG-168", "ballroom.tango.open.reverse.turn 3 follower": "DG-168",
        ]
        var checked = 0, seen: Set<String> = []
        for id in Self.timing.keys {
            let step = try Self.bundled(id)
            var before = step.start
            for (i, m) in step.movements.enumerated() {
                for role in [Role.leader, .follower] {
                    let text = m.cue.text(for: role)
                    guard let match = text.firstMatch(of: travel), !text.contains("across"), !text.contains("in promenade")
                    else { continue }
                    let left = String(match.foot1 ?? match.foot2 ?? "").lowercased() == "left"
                    let back = (match.dir1 ?? match.dir2) == "back"
                    let standing = left ? before.pose(for: role).right : before.pose(for: role).left
                    let to = left ? m.end.pose(for: role).left : m.end.pose(for: role).right
                    let d = to.pos - standing.pos, a = to.angle * .pi / 180
                    let ahead = -d.x * sin(a) + d.y * cos(a), side = d.x * cos(a) + d.y * sin(a)
                    let along = back ? -ahead : ahead
                    let key = "\(id) \(i) \(role)"
                    let message: Comment = "\(key): \"\(text)\" lands \(ahead) ahead of the standing foot, \(side) to the side"
                    if let item = known[key] {
                        seen.insert(key)
                        withKnownIssue("\(item)") { #expect(along >= 0.05 && along > abs(side), message) }
                    } else {
                        #expect(along >= 0.05 && along > abs(side), message)
                    }
                    checked += 1
                }
                before = m.end
            }
        }
        #expect(seen == Set(known.keys), "known issues not reached: \(Set(known.keys).subtracting(seen))")
        #expect(checked >= 30, "only \(checked) landing cues found")
    }

    /// Back corte: the leader walks back left, back right, and the follower walks forward, then the closed
    /// finish. Step 2's right foot goes back in CBMP: back past the left foot and onto its line, not out to the
    /// leader's right of it. The three eighths turn is pinned by backCorteTurnsThreeEighthsLeftIntoTheClosedFinish.
    @Test func backCorteTravelsBackForTheLeader() throws {
        let step = try Self.bundled("ballroom.tango.back.corte")
        let m = step.movements
        #expect(m[0].leader.left.pos.y < step.start.leader.left.pos.y - 0.2)
        #expect(m[1].leader.right.pos.y < step.start.leader.right.pos.y - 0.2)
        #expect(m[1].leader.right.pos.y < m[0].leader.left.pos.y - 0.1)
        #expect(m[0].follower.right.pos.y < step.start.follower.right.pos.y - 0.2)
        #expect(step.level == .intermediate)
        // Across the 45 facing of step 2: his right foot is no more than 1 cm to his right of the left foot's line.
        let a = 45.0 * Double.pi / 180, d = m[1].leader.right.pos - m[0].leader.left.pos
        let side = d.x * cos(a) + d.y * sin(a)
        #expect(side <= 0.01, "the right foot lands \(side) m to the right of the left foot's line")
    }

    /// Open reverse turn step 1 is in CBMP for both partners (de Boer: LF forward in CBMP, lady RF back in
    /// CBMP), as the cues say, "across your body". The leader's left lands on or across his right foot's line
    /// and the follower's right on or across her left foot's line, each measured along the step's facing and
    /// allowed at most 1 cm short of it, the same bound as the back corte's step 2. Each foot still travels the
    /// way the cue says, at least 0.1 m.
    @Test func openReverseTurnStepOneIsInCBMPForBoth() throws {
        let step = try Self.bundled("ballroom.tango.open.reverse.turn")
        let m = step.movements[0]
        #expect(m.leader.weight == .left && m.follower.weight == .right)
        func across(_ moved: FootPlacement, from standing: FootPlacement) -> (side: Double, ahead: Double) {
            let d = moved.pos - standing.pos, a = standing.angle * .pi / 180
            return (d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a))
        }
        // His left: to his right of his right foot's line is across, so side >= -0.01.
        let leader = across(m.leader.left, from: m.leader.right)
        #expect(leader.side >= -0.01, "the leader's left lands \(-leader.side) m short of his right foot's line")
        // Her right: to her left of her left foot's line is across, so side <= 0.01.
        let follower = across(m.follower.right, from: m.follower.left)
        #expect(follower.side <= 0.01, "the follower's right lands \(follower.side) m to her right of her left foot's line")
        #expect(m.leader.left.pos.y - step.start.leader.left.pos.y >= 0.1, "the leader's left goes forward")
        #expect(m.follower.right.pos.y - step.start.follower.right.pos.y >= 0.1, "the follower's right goes back")
    }

    /// DG-99, CBMP on every step the charts give it, for both partners. CBMP puts the moving foot on or across
    /// the standing foot's line, measured in the standing foot's facing after the step: a moving left lands on or
    /// to the right of the right foot's line, a moving right on or to the left of the left foot's line, within
    /// 1 cm. Sources, each "in CBMP" for the man and the lady:
    /// - LF walk, man "LF fwd in CBMP", lady "RF back in CBMP" (de Boer,
    ///   http://dance.djurredeboer.nl/standard/tango/walk_LF.html). The walks figure and the walk into the rock turn.
    /// - Progressive link step 1, the same words (de Boer, http://dance.djurredeboer.nl/standard/tango/progressive_link.html).
    /// - Closed promenade step 2, man "RF fwd & across in CBMP", lady "LF fwd & across in CBMP" (de Boer,
    ///   http://dance.djurredeboer.nl/standard/tango/closed_promenade.html).
    /// - Progressive side step steps 1 and 3, man "LF fwd in CBMP", lady "RF back in CBMP" (de Boer,
    ///   http://dance.djurredeboer.nl/standard/tango/side_step.html).
    /// Not pinned: rock turn step 5, man "RF back in CBMP", lady "LF fwd in CBMP" in Dance Central
    /// (https://www.dancecentral.info/ballroom/international-style/tango/rock-turn/) but "RF back" in de Boer. On the
    /// left foot's line his right has to go at least 0.20 m behind it, and with the closed finish paired as it is
    /// her step 6 then travels 0.75 m or more on a quick (agent-notes/ballroom-figures.md, DG-99).
    static let cbmpSteps: [String: [Int]] = [
        "ballroom.tango.walks": [0, 2, 5],
        "ballroom.tango.promenade": [0, 3],
        "ballroom.tango.side.step": [0, 2],
        "ballroom.tango.rock.turn": [0],
    ]

    @Test func cbmpStepsLandOnOrAcrossTheStandingFootsLine() throws {
        var checked = 0
        for (id, indices) in Self.cbmpSteps {
            let step = try Self.bundled(id)
            for i in indices {
                let before = i == 0 ? step.start : step.movements[i - 1].end, m = step.movements[i]
                for role in Role.allCases {
                    let pose = m.end.pose(for: role)
                    let moving = before.pose(for: role).weight.other, standing = pose.placement(moving.other)
                    #expect(pose.weight == moving, "\(id) movement \(i) \(role): weight goes onto the moving foot")
                    let d = pose.placement(moving).pos - standing.pos, a = standing.angle * .pi / 180
                    let side = d.x * cos(a) + d.y * sin(a)
                    // Across is toward the standing foot's side: rightward for a moving left, leftward for a right.
                    let across = moving == .left ? side : -side
                    #expect(across >= -0.01, "\(id) movement \(i) \(role): \(moving) lands \(-across) m short of the standing foot's line")
                    checked += 1
                }
            }
        }
        #expect(checked == 16)
    }

    /// DG-99, the net turn each figure declares is the turn its standing feet actually make: the leader's and the
    /// follower's standing foot at the end face the start's angle plus `netTurn`. Walks, link and promenade end
    /// square (the walks' eighth left is turned back on link step 2, DG-97), the side step ends an eighth left
    /// (DG-98), the rock turn's quarter right is turned back by the closed finish, the back corte turns 3/8 left
    /// and the open reverse turn 3/4 left.
    @Test func everyFigureDeclaresTheTurnItMakes() throws {
        let expected: [String: Double] = [
            "ballroom.tango.walks": 0, "ballroom.tango.promenade": 0, "ballroom.tango.side.step": 45,
            "ballroom.tango.rock.turn": 0, "ballroom.tango.back.corte": 135, "ballroom.tango.open.reverse.turn": 270,
            "ballroom.tango.pause": 0, "ballroom.tango.five.step": 90,
        ]
        #expect(Set(expected.keys) == Set(Self.timing.keys))
        for (id, turn) in expected {
            let step = try Self.bundled(id)
            #expect(step.netTurn == turn, "\(id) declares \(step.netTurn)")
            for role in Role.allCases {
                let s = step.start.pose(for: role), e = step.end.pose(for: role)
                let made = e.placement(e.weight).angle - s.placement(s.weight).angle
                #expect(made == turn, "\(id) \(role): the standing foot turns \(made), not \(turn)")
                for foot in Foot.allCases {
                    #expect(e.placement(foot).angle - s.placement(foot).angle == turn, "\(id) \(role) \(foot) ends turned wrong")
                }
            }
        }
    }

    /// Only the back corte and the open reverse turn are intermediate, and the five step (a Gold figure in de Boer's
    /// tango charts, http://dance.djurredeboer.nl/standard/tango.html, DG-123) is advanced. The pause is the only
    /// filler.
    @Test func levelsMatchTheSyllabus() throws {
        let intermediate: Set = ["ballroom.tango.back.corte", "ballroom.tango.open.reverse.turn"]
        let advanced: Set = ["ballroom.tango.five.step"]
        for id in Self.timing.keys {
            let step = try Self.bundled(id)
            let level: Level = advanced.contains(id) ? .advanced : intermediate.contains(id) ? .intermediate : .beginner
            #expect(step.level == level, "\(id)")
            #expect(!step.isLesson && !step.reviewed, "\(id)")
        }
    }

    /// DG-86, open reverse turn with the closed finish, against de Boer's chart
    /// (http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html). Three quarters of a turn to the
    /// left, so the figure declares a net turn of 270 and ends in the closed hold turned by it. Each standing
    /// foot takes the chart's alignment, written from the leader's DC as 0: the leader 0, 90, 135, 135, 270,
    /// 270 and the follower 180, 315, 315, 360, 450, 450. Leg clearance is pinned for every bundled step by
    /// LegClearanceTests. Here the reach: no foot travels more than 0.6 m on one movement, and the partners'
    /// centres stay between 0.2 and 0.45 m apart at the end of every movement, so the hold never stretches.
    @Test func openReverseTurnTurnsThreeQuartersLeftIntoTheClosedFinish() throws {
        let step = try Self.bundled("ballroom.tango.open.reverse.turn")
        #expect(step.netTurn == 270)
        #expect(StepValidator.issues(in: step).isEmpty, "\(StepValidator.issues(in: step))")
        let leader = step.movements.map { $0.leader.placement($0.leader.weight).angle }
        let follower = step.movements.map { $0.follower.placement($0.follower.weight).angle }
        #expect(leader == [0, 90, 135, 135, 270, 270], "the leader's standing foot faces \(leader)")
        #expect(follower == [180, 315, 315, 360, 450, 450], "the follower's standing foot faces \(follower)")
        let end = step.end
        #expect(end.leader.left.angle == 270 && end.leader.right.angle == 270, "the leader ends facing DW")
        #expect(end.follower.left.angle == 450 && end.follower.right.angle == 450, "the follower ends backing DW")
        func centre(_ p: DancerPose) -> (x: Double, y: Double) {
            ((p.left.pos.x + p.right.pos.x) / 2, (p.left.pos.y + p.right.pos.y) / 2)
        }
        var before = step.start
        for (i, m) in step.movements.enumerated() {
            for role in [Role.leader, .follower] {
                for foot in Foot.allCases {
                    let metres = StepValidator.distance(before.pose(for: role).placement(foot).pos, m.end.pose(for: role).placement(foot).pos)
                    #expect(metres < 0.6, "movement \(i) \(role) \(foot) travels \(metres) m")
                }
            }
            let l = centre(m.end.leader), f = centre(m.end.follower)
            let gap = ((l.x - f.x) * (l.x - f.x) + (l.y - f.y) * (l.y - f.y)).squareRoot()
            #expect(gap > 0.2 && gap < 0.45, "movement \(i): the partners' centres are \(gap) m apart")
            before = m.end
        }
    }

    /// DG-85, the back corte's three eighths to the left (agent-notes/ballroom-research.md, ISTD and de Boer).
    /// The leader commences backing LOD, written as 0: RF back backing DC is an eighth left (45), then a quarter
    /// more between 2 and 3 to point and face DW (135). The follower mirrors: 180, 225, 315, 315. The figure
    /// declares the net turn of 135 and ends in the closed hold turned by it.
    @Test func backCorteTurnsThreeEighthsLeftIntoTheClosedFinish() throws {
        let step = try Self.bundled("ballroom.tango.back.corte")
        #expect(step.netTurn == 135)
        #expect(StepValidator.issues(in: step).isEmpty, "\(StepValidator.issues(in: step))")
        let leader = step.movements.map { $0.leader.placement($0.leader.weight).angle }
        let follower = step.movements.map { $0.follower.placement($0.follower.weight).angle }
        #expect(leader == [0, 45, 135, 135], "the leader's standing foot faces \(leader)")
        #expect(follower == [180, 225, 315, 315], "the follower's standing foot faces \(follower)")
        var before = step.start
        for (i, m) in step.movements.enumerated() {
            for role in [Role.leader, .follower] {
                for foot in Foot.allCases {
                    let metres = StepValidator.distance(before.pose(for: role).placement(foot).pos, m.end.pose(for: role).placement(foot).pos)
                    #expect(metres < 0.6, "movement \(i) \(role) \(foot) travels \(metres) m")
                }
            }
            before = m.end
        }
    }
}
