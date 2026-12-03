import DanceGuruKit
import SwiftUI
#if os(iOS)
import ARKit
import RealityKit
#endif

/// Your part of the step, life size on the floor through the camera, the current print lit in time.
/// It runs its own copy of the Learn clock, so the counts go on while you look at the floor.
struct FloorModeView: View {
    @State private var session: LearnSession
    @State private var frame = FrameStep()
    @State private var frames = FrameDriver()
    @State private var aids = CountingAids()
    @State private var placed = false
    @AppStorage("learn.speakCounts") private var speakCounts = true
    @AppStorage("learn.hapticTaps") private var hapticTaps = true
    @Environment(\.dismiss) private var dismiss

    init(session: LearnSession) {
        var s = session
        s.playing = true
        _session = State(initialValue: s)
    }

    static var isSupported: Bool {
        #if os(iOS)
        ARWorldTrackingConfiguration.isSupported
        #else
        false
        #endif
    }

    private var prints: [FootprintLayout.Print] {
        FootprintLayout.prints(step: session.step, role: session.role, mirrored: session.clock.mirrored)
    }

    var body: some View {
        ZStack(alignment: .top) {
            if Self.isSupported {
                // One tick per display frame once the step is placed (see FrameDriver).
                floor
                    .ignoresSafeArea()
                    .onReceive(frames.frames) { tick($0) }
                    .onChange(of: placed) { _, placed in frames.run(placed) }
                overlay
            } else {
                ContentUnavailableView("Floor mode needs an iPhone camera", systemImage: "camera.metering.unknown",
                                       description: Text("Open this step on an iPhone to see your footprints on the floor."))
                    .accessibilityIdentifier("floor.unavailable")
            }
        }
        .overlay(alignment: .topTrailing) {
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .padding()
                .accessibilityIdentifier("floor.done")
        }
        .onDisappear {
            frames.run(false)
            aids.reset()
        }
    }

    @ViewBuilder private var floor: some View {
        #if os(iOS)
        FloorARView(prints: prints, states: FloorGuide.states(prints, movementIndex: session.movementIndex),
                    placed: $placed)
        #endif
    }

    private var overlay: some View {
        VStack(alignment: .leading, spacing: 4) {
            if placed {
                Text("Count \(session.position.count)").font(.headline.monospacedDigit())
                Text(session.cue).font(.title3.weight(.semibold))
            } else {
                Text("Point at the floor, then tap where you will stand, facing the way you will dance.")
                    .font(.headline)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal)
        .padding(.top, 64)
    }

    private func tick(_ now: Date) {
        guard let seconds = frame.elapsed(at: now), placed else { return }
        session.advance(seconds: seconds)
        aids.speakCounts = speakCounts
        aids.hapticTaps = hapticTaps
        aids.tick(beat: session.beat, beatsPerSecond: session.clock.tempoBPM / 60 * session.clock.speed,
                  meter: session.meter, loop: session.loopBeats)
    }
}

#if os(iOS)
/// ARKit floor with the prints. A tap on a detected floor puts the step's start under that point,
/// with forward on the floor plan pointing the way the camera looks.
private struct FloorARView: UIViewRepresentable {
    let prints: [FootprintLayout.Print]
    let states: [FloorGuide.State]
    @Binding var placed: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        view.session.run(config)
        let coaching = ARCoachingOverlayView()
        coaching.session = view.session
        coaching.goal = .horizontalPlane
        coaching.activatesAutomatically = true
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(coaching)
        context.coordinator.view = view
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:))))
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        let c = context.coordinator
        c.prints = prints
        c.onPlaced = { placed = true }
        c.show(states)
    }

    static func dismantleUIView(_ view: ARView, coordinator: Coordinator) {
        view.session.pause()
    }

    @MainActor
    final class Coordinator: NSObject {
        weak var view: ARView?
        var prints: [FootprintLayout.Print] = []
        var onPlaced: () -> Void = {}
        private var anchor: AnchorEntity?
        private var entities: [ModelEntity] = []
        private var shown: [FloorGuide.State] = []

        @objc func tapped(_ g: UITapGestureRecognizer) {
            guard let view, let hit = view.raycast(from: g.location(in: view), allowing: .estimatedPlane,
                                                   alignment: .horizontal).first else { return }
            anchor?.removeFromParent()
            let forward = -SIMD3<Float>(view.cameraTransform.matrix.columns.2.x, view.cameraTransform.matrix.columns.2.y,
                                        view.cameraTransform.matrix.columns.2.z)
            let a = AnchorEntity(world: SIMD3(hit.worldTransform.columns.3.x, hit.worldTransform.columns.3.y,
                                              hit.worldTransform.columns.3.z))
            a.orientation = simd_quatf(angle: FloorGuide.anchorYaw(cameraForward: forward), axis: SIMD3(0, 1, 0))
            // A print is 9 by 22 cm, reaching 18 cm ahead of the foot's point and 4 cm behind it.
            let mesh = MeshResource.generateBox(width: 0.09, height: 0.004, depth: 0.22, cornerRadius: 0.02)
            entities = prints.map { p in
                let e = ModelEntity(mesh: mesh)
                let turn = FloorGuide.yaw(degrees: p.angle)
                e.position = FloorGuide.world(p.pos) + turn.act(SIMD3(0, 0, -0.07))
                e.orientation = turn
                a.addChild(e)
                return e
            }
            view.scene.addAnchor(a)
            anchor = a
            shown = []
            onPlaced()
        }

        func show(_ states: [FloorGuide.State]) {
            guard states != shown, states.count == entities.count else { return }
            for (i, (e, s)) in zip(entities, states).enumerated() {
                let colour: UIColor = prints[i].foot == .left ? .systemBlue : .systemOrange
                var m = UnlitMaterial(color: colour)
                let opacity: Float = switch s {
                case .now: 1
                case .next: 0.6
                case .later: 0.3
                case .done: 0.12
                }
                m.blending = .transparent(opacity: .init(floatLiteral: opacity))
                e.model?.materials = [m]
                e.scale = s == .now ? SIMD3(1.1, 3, 1.1) : SIMD3(1, 1, 1)
            }
            shown = states
        }
    }
}
#endif
