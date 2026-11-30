import Foundation
import simd
import Testing
import DanceGuruKit
@testable import DanceGuru

struct FloorGuideTests {
    @Test func theFootLandingNowIsLitAndTheNextOneIsShown() throws {
        let step = try LearnLayoutTests.step("tango.basic8")
        let prints = FootprintLayout.prints(step: step, role: .leader)
        let states = FloorGuide.states(prints, movementIndex: 2)
        for (p, s) in zip(prints, states) {
            switch p.number {
            case 0...2: #expect(s == .done, "print \(p.number) is behind us")
            case 3: #expect(s == .now)
            case 4: #expect(s == .next)
            default: #expect(s == .later, "print \(p.number)")
            }
        }
        #expect(states.contains(.now), "basic 8 moves a foot in its third movement")
    }

    @Test func aStepWithNoMovementLightsWhereTheFeetStart() {
        let prints = [FootprintLayout.Print(number: 0, foot: .left, pos: .zero, angle: 0),
                      FootprintLayout.Print(number: 0, foot: .right, pos: SIMD2(0.2, 0), angle: 0)]
        #expect(FloorGuide.states(prints, movementIndex: nil) == [.now, .now])
    }

    @Test func forwardOnThePlanIsAwayFromTheCameraInTheRoom() {
        // Floor plan: x right, y forward. RealityKit: x right, y up, -z forward.
        let w = FloorGuide.world(SIMD2(0.3, 0.5))
        #expect(abs(w.x - 0.3) < 1e-6 && abs(w.z + 0.5) < 1e-6 && w.y > 0 && w.y < 0.01, "\(w)")
    }

    @Test func aPrintTurnedLeftOnThePlanTurnsLeftOnTheFloor() {
        // 90 degrees counterclockwise on the plan points the toe at -x.
        let toe = FloorGuide.yaw(degrees: 90).act(SIMD3<Float>(0, 0, -1))
        #expect(simd_distance(toe, SIMD3(-1, 0, 0)) < 1e-5, "\(toe)")
    }

    @Test(arguments: [SIMD3<Float>(0, -0.6, -1), SIMD3(1, -0.3, 0), SIMD3(-0.5, -0.8, 0.5), SIMD3(0.2, -0.9, 1)])
    func theStepFacesTheWayTheCameraLooks(camera: SIMD3<Float>) {
        let yaw = FloorGuide.anchorYaw(cameraForward: camera)
        let forward = simd_quatf(angle: yaw, axis: SIMD3(0, 1, 0)).act(FloorGuide.world(SIMD2(0, 1)) - FloorGuide.world(.zero))
        let flat = simd_normalize(SIMD3(camera.x, 0, camera.z))
        #expect(simd_distance(simd_normalize(forward), flat) < 1e-4, "camera \(camera) gave \(forward)")
    }

    @Test func aCameraPointingStraightDownGivesNoTurn() {
        #expect(FloorGuide.anchorYaw(cameraForward: SIMD3(0, -1, 0)) == 0)
    }
}
