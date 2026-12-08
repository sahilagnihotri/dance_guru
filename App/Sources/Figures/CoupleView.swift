import RealityKit
import SwiftData
import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// The leader and follower posed at `beat`, seen from the chosen camera. Your own role is highlighted.
struct CoupleView: View {
    let sequence: PracticeSequence
    let beat: Double
    let me: Role
    var camera: CameraMode = .orbit
    var mirrored = false
    var showMarks = true
    @Environment(\.humanFigures) private var humanFigures
    /// The follower outfit comes from the synced settings (DG-75); the oldest record wins, as everywhere.
    @Query(sort: \UserSettings.createdAt) private var allSettings: [UserSettings]
    /// What the follower is wearing on screen, once painted.
    @State private var worn: String?

    @State private var scene: CoupleScene?
    @State private var orbitDegrees = 35.0
    @State private var dragStart: Double?

    private var outfit: Outfit { allSettings.first.map(Outfit.init(settings:)) ?? .standard }

    var body: some View {
        RealityView { content in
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
        .task(id: outfit) {
            guard let scene else { return }
            await scene.wear(outfit)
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
        (self.follower as? HumanFigure)?.partner = self.leader as? HumanFigure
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
        let leadDetail = PoseDetail.at(sequence: sequence, atBeat: beat, role: .leader)
        let followDetail = PoseDetail.at(sequence: sequence, atBeat: beat, role: .follower)
        leader.showMarks(showMarks)
        follower.showMarks(showMarks)
        if let humanLeader = leader as? HumanFigure, let humanFollower = follower as? HumanFigure {
            let posed = Self.human(sequence: sequence, atBeat: beat, lead, leadDetail, rig: humanLeader.rig, follow,
                                   followDetail, rig: humanFollower.rig, solverAnkleHeight: solver.dimensions.ankleHeight,
                                   leadShoulders: humanLeader.shoulders(for:),
                                   followShoulders: humanFollower.shoulders(for:))
            lead = posed.lead
            follow = posed.follow
            var arms = posed.arms
            var details = (lead: posed.leadDetail, follow: posed.followDetail)
            if mirrored {
                // A true mirror image: the figure's left arm does what the right arm did, flipped across x.
                lead = HumanRetarget.mirrored(lead)
                follow = HumanRetarget.mirrored(follow)
                arms = arms.mirrored
                details = (details.lead.mirroredAnatomically, details.follow.mirroredAnatomically)
            }
            humanLeader.apply(lead, detail: details.lead, left: arms.leaderLeft, right: arms.leaderRight)
            humanFollower.apply(follow, detail: details.follow, left: arms.followerLeft, right: arms.followerRight)
        } else if let mannequinLeader = leader as? Mannequin, let mannequinFollower = follower as? Mannequin {
            let d = solver.dimensions
            let legs = PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
            let feet = PoseDetail.grounded(leader: lead, leadDetail, legs: legs, follower: follow, followDetail,
                                           legs: legs, style: sequence.style)
            lead = feet.leader.pose
            follow = feet.follower.pose
            var details = (lead: feet.leader.detail, follow: feet.follower.detail)
            if mirrored {
                lead = FigureGeometry.mirrored(lead)
                follow = FigureGeometry.mirrored(follow)
                details = (details.lead.mirroredKeepingNames, details.follow.mirroredKeepingNames)
            }
            mannequinLeader.apply(lead, detail: details.lead)
            mannequinFollower.apply(follow, detail: details.follow)
        }
        let cam = FigureGeometry.camera(mode, orbitDegrees: orbitDegrees, me: me, leader: lead, follower: follow)
        camera.look(at: cam.target, from: cam.position, relativeTo: nil)
    }
}

extension CoupleScene {
    /// The human figures' poses for the solver's `lead` and `follow`: fitted to each rig, grounded, then the
    /// hand targets of each step's own embrace (blended across a change between steps) for the grounded
    /// bodies. The embrace comes after grounding because grounding can raise the hips and pelvis (ballroom
    /// heel room, DG-117) and the shoulders with them, so targets taken before it would leave the hands
    /// below where the hold puts them (DG-142). `leadShoulders` and `followShoulders` give each loaded
    /// model's own shoulder joints for a pose, so the arms reach from where the skeleton really puts them
    /// (DG-28); nil estimates them from the rig.
    static func human(sequence: PracticeSequence, atBeat beat: Double, _ lead: BodyPose, _ leadDetail: PoseDetail,
                      rig leadRig: HumanRig, _ follow: BodyPose, _ followDetail: PoseDetail, rig followRig: HumanRig,
                      solverAnkleHeight ankle: Double, leadShoulders: ((BodyPose) -> Shoulders)? = nil,
                      followShoulders: ((BodyPose) -> Shoulders)? = nil)
        -> (lead: BodyPose, leadDetail: PoseDetail, follow: BodyPose, followDetail: PoseDetail, arms: EmbraceTargets) {
        let fittedLead = HumanRetarget.refit(lead, to: leadRig, solverAnkleHeight: ankle)
        let fittedFollow = HumanRetarget.refit(follow, to: followRig, solverAnkleHeight: ankle)
        // Heel and toe leads: each foot rolls about its heel or ball, legs kept clear of the partner's.
        let feet = grounded(fittedLead, leadDetail, legs: leadRig, fittedFollow, followDetail, legs: followRig,
                            style: sequence.style)
        // Outside partner, her upper body stays in closed position with his (R5, DG-96).
        let follower = HumanRetarget.closedPositionUpperBody(sequence: sequence, atBeat: beat,
                                                             leader: feet.leader.pose, follower: feet.follower.pose)
        let arms = HumanRetarget.embrace(sequence: sequence, atBeat: beat, leader: feet.leader.pose,
                                         follower: follower, leaderRig: leadRig, followerRig: followRig,
                                         leaderShoulders: leadShoulders?(feet.leader.pose),
                                         followerShoulders: followShoulders?(follower))
        return (feet.leader.pose, feet.leader.detail, follower, feet.follower.detail, arms)
    }

    /// Grounds both fitted figures' pitched feet for their rigs (`PoseDetail.grounded`), each leg pair held to
    /// its floor in `style` (the right thighs closer in ballroom tango, DG-117).
    static func grounded(_ lead: BodyPose, _ leadDetail: PoseDetail, legs leadRig: HumanRig, _ follow: BodyPose,
                         _ followDetail: PoseDetail, legs followRig: HumanRig, style: Style? = nil)
        -> (leader: (pose: BodyPose, detail: PoseDetail), follower: (pose: BodyPose, detail: PoseDetail)) {
        PoseDetail.grounded(leader: lead, leadDetail, legs: leadRig.legs, follower: follow, followDetail,
                            legs: followRig.legs, style: style)
    }
}

extension EnvironmentValues {
    /// Human figures or mannequins, from Settings.
    @Entry var humanFigures = true
}
