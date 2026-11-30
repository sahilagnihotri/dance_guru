import RealityKit
import SwiftUI
import DanceGuruKit

/// The leader and follower posed at `beat`, seen from the chosen camera. Your own role is highlighted.
struct CoupleView: View {
    let sequence: PracticeSequence
    let beat: Double
    let me: Role
    var camera: CameraMode = .orbit
    var mirrored = false
    var showMarks = true

    @State private var scene: CoupleScene?
    @State private var orbitDegrees = 35.0
    @State private var dragStart: Double?

    var body: some View {
        RealityView { content in
            let made = CoupleScene(me: me)
            content.add(made.root)
            #if os(iOS)
            content.camera = .virtual
            #endif
            scene = made
            made.update(sequence: sequence, beat: beat, me: me, camera: camera, orbitDegrees: orbitDegrees,
                        mirrored: mirrored, showMarks: showMarks)
        } update: { _ in
            scene?.update(sequence: sequence, beat: beat, me: me, camera: camera, orbitDegrees: orbitDegrees,
                          mirrored: mirrored, showMarks: showMarks)
        }
        .gesture(
            DragGesture()
                .onChanged { drag in
                    guard camera == .orbit else { return }
                    let start = dragStart ?? orbitDegrees
                    dragStart = start
                    orbitDegrees = start - Double(drag.translation.width) * 0.4
                }
                .onEnded { _ in dragStart = nil }
        )
        .accessibilityElement()
        .accessibilityLabel("Leader and follower figures")
        .accessibilityIdentifier("couple.view")
    }
}

@MainActor
final class CoupleScene {
    let root = Entity()
    let leader: Mannequin
    let follower: Mannequin
    private let camera = PerspectiveCamera()
    private var me: Role
    private let solver = CouplePoseSolver()

    init(me: Role) {
        self.me = me
        leader = Mannequin(highlighted: me == .leader)
        follower = Mannequin(highlighted: me == .follower)
        root.addChild(leader.root)
        root.addChild(follower.root)
        root.addChild(camera)
        camera.camera.fieldOfViewInDegrees = 50

        let floor = ModelEntity(mesh: .generatePlane(width: 6, depth: 6),
                                materials: [SimpleMaterial(color: PlatformColor(white: 0.18, alpha: 1), isMetallic: false)])
        root.addChild(floor)
        let light = DirectionalLight()
        light.light.intensity = 3000
        light.look(at: .zero, from: SIMD3(1.5, 4, 2), relativeTo: nil)
        root.addChild(light)
    }

    func update(sequence: PracticeSequence, beat: Double, me: Role, camera mode: CameraMode, orbitDegrees: Double,
                mirrored: Bool = false, showMarks: Bool = true) {
        if me != self.me {
            self.me = me
            leader.setHighlighted(me == .leader)
            follower.setHighlighted(me == .follower)
        }
        var lead = solver.pose(sequence: sequence, atBeat: beat, role: .leader)
        var follow = solver.pose(sequence: sequence, atBeat: beat, role: .follower)
        if mirrored {
            lead = FigureGeometry.mirrored(lead)
            follow = FigureGeometry.mirrored(follow)
        }
        leader.showMarks(showMarks)
        follower.showMarks(showMarks)
        leader.apply(lead)
        follower.apply(follow)
        let cam = FigureGeometry.camera(mode, orbitDegrees: orbitDegrees, me: me, leader: lead, follower: follow)
        camera.look(at: cam.target, from: cam.position, relativeTo: nil)
    }
}
