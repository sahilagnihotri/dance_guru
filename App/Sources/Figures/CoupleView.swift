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
    @Environment(\.humanFigures) private var humanFigures
    @AppStorage(Outfit.dressKey) private var dress = Outfit.standard.dress
    @AppStorage(Outfit.shoesKey) private var shoes = Outfit.standard.shoes
    /// What the follower is wearing on screen, once painted.
    @State private var worn: String?

    @State private var scene: CoupleScene?
    @State private var orbitDegrees = 35.0
    @State private var dragStart: Double?

    var body: some View {
        RealityView { content in
            let outfit = Outfit(dress: dress, shoes: shoes)
            let made = await CoupleScene.make(me: me, human: humanFigures, outfit: outfit)
            content.add(made.root)
            #if os(iOS)
            content.camera = .virtual
            #endif
            scene = made
            worn = made.worn
            made.update(sequence: sequence, beat: beat, me: me, camera: camera, orbitDegrees: orbitDegrees,
                        mirrored: mirrored, showMarks: showMarks)
        } update: { _ in
            scene?.update(sequence: sequence, beat: beat, me: me, camera: camera, orbitDegrees: orbitDegrees,
                          mirrored: mirrored, showMarks: showMarks)
        }
        .id(humanFigures)
        // Settings changes the outfit live, without building the scene again.
        .task(id: Outfit(dress: dress, shoes: shoes)) {
            guard let scene else { return }
            await scene.wear(Outfit(dress: dress, shoes: shoes))
            worn = scene.worn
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
        // What is actually on screen, after any fallback: lets a UI test check the Settings choice took effect.
        .accessibilityValue(scene.map { $0.leader is HumanFigure ? "Human figures" : "Mannequins" } ?? "Loading")
        .accessibilityIdentifier("couple.view")
        // The follower's outfit as painted, for a UI test of the Settings pickers (DG-67).
        .overlay(alignment: .topLeading) {
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement()
                .accessibilityLabel("Follower outfit")
                .accessibilityValue(worn ?? "None")
                .accessibilityIdentifier("couple.outfit")
        }
    }
}

@MainActor
final class CoupleScene {
    let root = Entity()
    let leader: any DancerFigure
    let follower: any DancerFigure
    let camera = PerspectiveCamera()
    private var me: Role
    private let solver = CouplePoseSolver()

    /// Human figures when asked for and bundled, otherwise mannequins. The human follower wears `outfit`.
    static func make(me: Role, human: Bool, outfit: Outfit = .standard) async -> CoupleScene {
        if human, let leader = await HumanFigure.load(role: .leader, highlighted: me == .leader),
           let follower = await HumanFigure.load(role: .follower, highlighted: me == .follower) {
            await follower.wear(outfit)
            return CoupleScene(me: me, leader: leader, follower: follower)
        }
        return CoupleScene(me: me)
    }

    /// Dresses the human follower; mannequins have no outfit.
    func wear(_ outfit: Outfit) async {
        await (follower as? HumanFigure)?.wear(outfit)
    }

    /// The human follower's outfit as painted, as Settings names it.
    var worn: String? {
        guard let figure = follower as? HumanFigure, let outfit = figure.outfit,
              let dress = outfit.dress, let shoes = outfit.shoes else { return nil }
        return Outfit(dress: dress, shoes: shoes).label
    }

    init(me: Role, leader: (any DancerFigure)? = nil, follower: (any DancerFigure)? = nil) {
        self.me = me
        self.leader = leader ?? Mannequin(highlighted: me == .leader)
        self.follower = follower ?? Mannequin(highlighted: me == .follower)
        root.addChild(self.leader.root)
        root.addChild(self.follower.root)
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
        leader.showMarks(showMarks)
        follower.showMarks(showMarks)
        if let humanLeader = leader as? HumanFigure, let humanFollower = follower as? HumanFigure {
            let ankle = solver.dimensions.ankleHeight
            lead = HumanRetarget.refit(lead, to: humanLeader.rig, solverAnkleHeight: ankle)
            follow = HumanRetarget.refit(follow, to: humanFollower.rig, solverAnkleHeight: ankle)
            // Each step's own embrace, blended across a change between steps.
            var arms = HumanRetarget.embrace(sequence: sequence, atBeat: beat, leader: lead, follower: follow,
                                             leaderRig: humanLeader.rig, followerRig: humanFollower.rig)
            if mirrored {
                // A true mirror image: the figure's left arm does what the right arm did, flipped across x.
                lead = HumanRetarget.mirrored(lead)
                follow = HumanRetarget.mirrored(follow)
                arms = arms.mirrored
            }
            humanLeader.apply(lead, left: arms.leaderLeft, right: arms.leaderRight)
            humanFollower.apply(follow, left: arms.followerLeft, right: arms.followerRight)
        } else if let mannequinLeader = leader as? Mannequin, let mannequinFollower = follower as? Mannequin {
            if mirrored {
                lead = FigureGeometry.mirrored(lead)
                follow = FigureGeometry.mirrored(follow)
            }
            mannequinLeader.apply(lead)
            mannequinFollower.apply(follow)
        }
        let cam = FigureGeometry.camera(mode, orbitDegrees: orbitDegrees, me: me, leader: lead, follower: follow)
        camera.look(at: cam.target, from: cam.position, relativeTo: nil)
    }
}

extension EnvironmentValues {
    /// Human figures or mannequins, from Settings.
    @Entry var humanFigures = true
}
