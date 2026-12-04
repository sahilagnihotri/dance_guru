import Testing
import RealityKit
import DanceGuruKit
@testable import DanceGuru

@MainActor
struct MannequinTests {
    func colour(_ entity: ModelEntity?) -> PlatformColor? {
        (entity?.model?.materials.first as? SimpleMaterial)?.color.tint
    }

    /// RealityKit stores tints converted to linear colour, so compare with a colour that went the same way.
    static func stored(_ c: PlatformColor) -> PlatformColor { SimpleMaterial(color: c, isMetallic: false).color.tint }
    static let mine = stored(Mannequin.mineColour), partner = stored(Mannequin.partnerColour)
    static let axis = stored(Mannequin.axisColour)

    @Test func switchingRoleRecoloursTheBodyButNotTheAxis() {
        let figure = Mannequin(highlighted: false)
        #expect(colour(figure.limbs[.spine]) == Self.partner)
        figure.setHighlighted(true)
        #expect(Mannequin.Limb.allCases.filter { $0 != .axis }.allSatisfy { colour(figure.limbs[$0]) == Self.mine })
        #expect(Mannequin.Joint.allCases.allSatisfy { colour(figure.joints[$0]) == Self.mine })
        #expect(colour(figure.limbs[.axis]) == Self.axis)
        figure.setHighlighted(false)
        #expect(colour(figure.joints[.head]) == Self.partner)
    }

    @Test func marksCanBeHidden() {
        let figure = Mannequin(highlighted: true)
        figure.showMarks(false)
        #expect(figure.limbs[.torsoArrow]?.isEnabled == false && figure.limbs[.axis]?.isEnabled == false)
        #expect(figure.limbs[.spine]?.isEnabled == true)
        figure.showMarks(true)
        #expect(figure.limbs[.torsoArrow]?.isEnabled == true && figure.limbs[.axis]?.isEnabled == true)
    }

    @Test func sceneFollowsRoleAndMirror() throws {
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        let sequence = PracticeSequence.single(step)
        let scene = CoupleScene(me: .leader)
        #expect(scene.leader.highlighted && !scene.follower.highlighted)
        scene.update(sequence: sequence, beat: 1, me: .follower, camera: .top, orbitDegrees: 0)
        #expect(!scene.leader.highlighted && scene.follower.highlighted)
        let leader = try #require(scene.leader as? Mannequin), follower = try #require(scene.follower as? Mannequin)
        let plain = try #require(leader.joints[.leftAnkle]?.position)
        scene.update(sequence: sequence, beat: 1, me: .follower, camera: .top, orbitDegrees: 0, mirrored: true)
        let flipped = try #require(leader.joints[.leftAnkle]?.position)
        #expect(abs(plain.x) > 0.01, "the test needs a foot off the centre line")
        #expect(abs(flipped.x + plain.x) < 1e-5 && abs(flipped.z - plain.z) < 1e-5)
        scene.update(sequence: sequence, beat: 1, me: .follower, camera: .top, orbitDegrees: 0, showMarks: false)
        #expect(follower.limbs[.axis]?.isEnabled == false)
    }

    /// The tip of a foot limb, from where `place` puts it.
    static func toeTip(_ figure: Mannequin, _ limb: Mannequin.Limb) throws -> SIMD3<Float> {
        let e = try #require(figure.limbs[limb])
        return e.position + e.orientation.act(SIMD3(0, e.scale.y / 2, 0))
    }

    /// Degrees a limb points to the left of another, seen from above.
    static func turn(_ figure: Mannequin, _ limb: Mannequin.Limb, from base: Mannequin.Limb) throws -> Double {
        func heading(_ l: Mannequin.Limb) throws -> Double {
            let v = try #require(figure.limbs[l]).orientation.act(SIMD3<Float>(0, 1, 0))
            return atan2(Double(-v.x), Double(-v.z)) * 180 / .pi
        }
        let r = (try heading(limb) - heading(base) + 180).truncatingRemainder(dividingBy: 360)
        return (r < 0 ? r + 360 : r) - 180
    }

    /// The mannequin's face shows the ballroom tango heads (DG-108 rank 10): left in the closed hold, hers to
    /// the right in promenade, his still left; mirrored, the other way.
    @Test(arguments: [false, true])
    func faceTurnsFromTheChest(mirrored: Bool) throws {
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.promenade" })
        let scene = CoupleScene(me: .leader)
        let sign = mirrored ? -1.0 : 1
        for (beat, his, hers) in [(0.5, 30.0, 30.0), (2.5, 30, -40)] {
            scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .top, orbitDegrees: 0, mirrored: mirrored)
            let lead = try #require(scene.leader as? Mannequin), follow = try #require(scene.follower as? Mannequin)
            let he = try Self.turn(lead, .face, from: .torsoArrow), she = try Self.turn(follow, .face, from: .torsoArrow)
            #expect(abs(he - sign * his) < 1, "beat \(beat): his face turned \(he), wants \(sign * his)")
            #expect(abs(she - sign * hers) < 1, "beat \(beat): her face turned \(she), wants \(sign * hers)")
        }
    }

    /// Heel lead (DG-108): landing the first forward walk of ballroom tango, the leader's left toe is up off
    /// the floor while the standing right foot has its heel released, toe down. Mirroring keeps each foot's
    /// name, so the same feet do it mirrored.
    @Test(arguments: [false, true])
    func feetPitchOnALanding(mirrored: Bool) throws {
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.walks" })
        let scene = CoupleScene(me: .leader)
        scene.update(sequence: .single(step), beat: 1.95, me: .leader, camera: .top, orbitDegrees: 0, mirrored: mirrored)
        let leader = try #require(scene.leader as? Mannequin)
        let left = try Self.toeTip(leader, .leftFoot), right = try Self.toeTip(leader, .rightFoot)
        let rightAnkle = try #require(leader.joints[.rightAnkle]?.position)
        // Flat, every toe sits at 0.02 m.
        #expect(left.y > 0.06, "the leading left toe is at \(left.y) m, wants it lifted on the heel lead")
        #expect(abs(right.y - 0.01) < 0.002, "the released right toe is at \(right.y) m, wants it on the floor")
        #expect(rightAnkle.y > 0.11, "the released right ankle is at \(rightAnkle.y) m, wants the heel up")
    }
}
