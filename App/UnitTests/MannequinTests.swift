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
