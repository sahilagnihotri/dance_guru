import Foundation
import Testing
@testable import DanceGuruKit

/// How far the drawn feet pitch, against the web research rulings for DG-150, DG-140 and DG-141
/// (agent-notes/research-ballroom.md).
@Suite("Drawn foot angles")
struct FootAngleTests {
    let solver = CouplePoseSolver()

    static func legs(_ drawn: FeetMotionTests.Drawn, _ role: Role, _ d: BodyDimensions) -> PoseDetail.Legs {
        guard drawn == .human else {
            return PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
        }
        let rig = HumanRig.for(role)
        return PoseDetail.Legs(foot: FootShape(ankleHeight: rig.ankleHeight), thigh: rig.thigh, shin: rig.shin)
    }

    /// Every ballroom figure on its own, both roles, mannequin and human, after the pair grounding, every
    /// hundredth of every movement: the shown pitch per figure, role and foot.
    func shownPitches() -> [(label: String, beat: Double, shown: Double)] {
        let d = solver.dimensions
        var out: [(String, Double, Double)] = []
        for drawn in [FeetMotionTests.Drawn.mannequin, .human] {
            for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
                let seq = CouplePoseSolverTests.single(step)
                for m in step.movements {
                    for k in 0...100 {
                        let beat = m.startBeat + min(Double(k) / 100, 1 - 1e-6) * m.beats
                        func posed(_ role: Role) -> BodyPose {
                            let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                            return drawn == .human
                                ? HumanRetarget.refit(b, to: HumanRig.for(role), solverAnkleHeight: d.ankleHeight) : b
                        }
                        let g = PoseDetail.grounded(
                            leader: posed(.leader), PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                            legs: Self.legs(drawn, .leader, d),
                            follower: posed(.follower), PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                            legs: Self.legs(drawn, .follower, d), style: seq.style)
                        for (role, detail) in [(Role.leader, g.leader.detail), (.follower, g.follower.detail)] {
                            for foot in Foot.allCases {
                                out.append(("\(drawn) \(step.id) \(role) \(foot)", beat, detail.pitch(foot)))
                            }
                        }
                    }
                }
            }
        }
        return out
    }

    /// A released front foot lifts its toes about as far as an ordinary walking heel strike, no further
    /// (DG-150). The research ruling (agent-notes/research-ballroom.md, DG-150, confidence low) asks for
    /// the 15 degree toe release and accepts up to 20: a toe release only lifts the toe off the floor, and
    /// the foot floor angle at initial contact in ordinary gait is 18.7 +/- 2.8 degrees (Foot 2018, PubMed
    /// 30326414, seen in a search summary only). So no drawn foot shows more than 20 degrees toes up, heel
    /// leads included. Before, the toe room (25 degrees) let the walks follower's front foot end each
    /// backward walk at 25 degrees with 15 asked, and the rock turn and side step leader's at 24.
    ///
    /// The ruling asks for 15 and only accepts 20, so the drawn feet are also held to the asked 15 plus
    /// `askedMargin` (DG-158): a toe room above the toe release (7e0c889 set both to 15) lifts the walks
    /// follower's front toes to the toe room, which this catches where the 20 alone would let up to 20 by.
    @Test func toesNeverLiftPastAWalkingHeelStrike() {
        let all = shownPitches()
        let worst = all.max { $0.shown < $1.shown }!
        let over = all.filter { $0.shown > 20 }
        print("FOOT-ANGLE worst toes up \(FeetMotionTests.f3(worst.shown)) degrees at beat "
              + "\(FeetMotionTests.f3(worst.beat)) \(worst.label), \(over.count) of \(all.count) frames over 20")
        #expect(all.count > 10000)
        #expect(all.contains { $0.shown >= 14.9 }, "no toe release or heel lead measured")
        #expect(over.count == 0, "toes up \(worst.shown) degrees at beat \(worst.beat), \(worst.label)")
        let asked = PoseDetail.Footwork.of(.ballroomTango).toeRelease
        let overAsked = all.filter { $0.shown > asked + Self.askedMargin }
        #expect(overAsked.isEmpty, "toes up \(worst.shown) degrees at beat \(worst.beat), \(worst.label), \(overAsked.count) frames over the asked \(asked) plus \(Self.askedMargin)")
    }

    /// How far past the asked toe release a drawn foot may show (degrees). Measured on 2026-12-05 the
    /// worst is the asked 15 to within float rounding (agent-notes/motion-r10.md); 0.1 is the room left
    /// for rounding in the grounding and refit, unsourced.
    static let askedMargin = 0.1
}

extension FootAngleTests {
    /// The asked foot angles stay inside the DG-140 ruling (agent-notes/research-ballroom.md, confidence low):
    /// a heel lead or a toe release lifts the toes at most 20 degrees, about an ordinary walking heel strike,
    /// and a heel lifts at most 25 degrees, inside ordinary push off. Every style's footwork.
    /// The toe room is also held at or under the toe release, the ruling's asked angle (DG-158).
    @Test(arguments: Style.allCases)
    func footworkStaysInsideTheGaitRuling(style: Style) {
        let w = PoseDetail.Footwork.of(style)
        for (name, toesUp) in [("forward lead", w.forwardLead), ("toe release", w.toeRelease), ("toe room", w.toeRoom)] {
            #expect(toesUp >= 0 && toesUp <= 20, "\(style) \(name) \(toesUp) degrees")
        }
        // The toe room lifts released toes no further than the release asks (DG-150, DG-158).
        #expect(w.toeRoom <= w.toeRelease, "\(style) toe room \(w.toeRoom) over the toe release \(w.toeRelease)")
        for (name, heelUp) in [("back lead", w.backLead), ("heel release", w.heelRelease), ("heel room", w.heelRoom)] {
            #expect(heelUp <= 0 && heelUp >= -25, "\(style) \(name) \(heelUp) degrees")
        }
    }
}
