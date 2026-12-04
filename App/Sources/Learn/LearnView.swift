import Combine
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
import DanceGuruKit

/// Learn one step: the couple or the footprint map, the count bar, the cue for your part, and controls
/// for speed, loop range, mirror, camera and which role to show.
struct LearnView: View {
    @State private var session: LearnSession
    @State private var camera: CameraMode = .orbit
    @State private var showFootprints = false
    @State private var showMarks = true
    @State private var onFloor = false
    @State private var frame = FrameStep()
    @State private var frames = FrameDriver()
    @State private var aids = CountingAids()
    @State private var notesExpanded: Bool
    @AppStorage("learn.speakCounts") private var speakCounts = true
    @AppStorage("learn.hapticTaps") private var hapticTaps = true

    private let solver = CouplePoseSolver()
    private let layout: CountBarLayout

    init(step: Step, role: Role) {
        _session = State(initialValue: LearnSession(step: step, role: role))
        // A lesson is mostly its notes, so they start open; for a figure they start closed.
        _notesExpanded = State(initialValue: step.isLesson)
        layout = CountBarLayout(step: step)
    }

    private var step: Step { session.step }

    /// "Close embrace", "Open embrace", "V embrace".
    nonisolated static func embraceName(_ embrace: Embrace) -> String {
        switch embrace {
        case .close: "Close embrace"
        case .open: "Open embrace"
        case .v: "V embrace"
        }
    }
    private var sequence: PracticeSequence { session.sequence }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if !step.reviewed {
                    Label("Awaiting teacher review", systemImage: "hourglass")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(.yellow.opacity(0.25), in: Capsule())
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("learn.reviewBadge")
                }
                // One tick per display frame. A TimelineView with onChange(of: date) ran the tick again
                // whenever the state it changed redrew the view, which SwiftUI flagged as several updates
                // in one frame.
                stage
                    .frame(height: 320)
                    .onReceive(frames.frames) { tick($0) }

                speedBar

                Picker("View", selection: $showFootprints) {
                    Text("Figures").tag(false)
                    Text("Footprints").tag(true)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("learn.viewPicker")

                CountBarView(layout: layout, beat: session.beat)
                HStack {
                    Text("Count \(session.position.count)").font(.headline.monospacedDigit())
                        .accessibilityIdentifier("learn.count")
                    Spacer()
                }
                Text(session.cue)
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("learn.cue")
                Label(Self.embraceName(step.embrace), systemImage: "person.2")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Self.embraceName(step.embrace))
                    .accessibilityIdentifier("learn.embrace")

                if !step.teachingNotes.isEmpty {
                    DisclosureGroup(isExpanded: $notesExpanded) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(step.teachingNotes.enumerated()), id: \.offset) { i, note in
                                Text(note)
                                    .font(.callout)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .accessibilityIdentifier("learn.note.\(i)")
                            }
                        }
                        .padding(.top, 4)
                    } label: {
                        // On the label, not the group: an identifier on the group would replace the notes' own.
                        Text("Notes").accessibilityIdentifier("learn.notes")
                    }
                }

                controls
            }
            .padding()
        }
        .navigationTitle(step.name)
        .toolbar {
            Button("On the floor", systemImage: "shoeprints.fill") {
                session.playing = false
                onFloor = true
            }
            .accessibilityIdentifier("learn.floor")
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $onFloor) { FloorModeView(session: session) }
        #else
        .sheet(isPresented: $onFloor) { FloorModeView(session: session) }
        #endif
        .onAppear {
            keepAwake(true)
            frames.run(session.playing)
        }
        .onChange(of: session.playing) { _, playing in frames.run(playing) }
        .onDisappear {
            keepAwake(false)
            frames.run(false)
            aids.reset()
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder private var stage: some View {
        if showFootprints {
            let mirrored = session.clock.mirrored
            // The footprints sit in the figure's own frame, so the live feet are placed in it too.
            let body = solver.pose(sequence: .single(step), atBeat: session.beat, role: session.role)
            FootprintMapView(prints: FootprintLayout.prints(step: step, role: session.role, mirrored: mirrored),
                             live: FootprintLayout.live(body, mirrored: mirrored))
        } else {
            CoupleView(sequence: sequence, beat: session.beat, me: session.role, camera: camera,
                       mirrored: session.clock.mirrored, showMarks: showMarks)
        }
    }

    /// Play, slower and faster sit right under the figures so the speed can be changed while watching.
    private var speedBar: some View {
        let speed = session.clock.speed
        return HStack(spacing: 16) {
            Button {
                session.playing.toggle()
                frame.reset()
                aids.reset()
            } label: {
                Image(systemName: session.playing ? "pause.fill" : "play.fill").frame(width: 28)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(session.playing ? "Pause" : "Play")
            .accessibilityIdentifier("learn.play")
            Spacer()
            Button { session.clock.speed = PlaybackClock.slower(than: speed) } label: {
                Image(systemName: "minus").frame(width: 28)
            }
            .buttonStyle(.bordered)
            .disabled(speed <= PlaybackClock.speedRange.lowerBound + 1e-9)
            .accessibilityLabel("Slower")
            .accessibilityIdentifier("learn.slower")
            Text("\(Int((speed * 100).rounded()))%")
                .font(.headline.monospacedDigit())
                .frame(minWidth: 56)
                .accessibilityLabel("Speed")
                .accessibilityValue("\(Int((speed * 100).rounded())) percent")
                .accessibilityIdentifier("learn.speedValue")
            Button { session.clock.speed = PlaybackClock.faster(than: speed) } label: {
                Image(systemName: "plus").frame(width: 28)
            }
            .buttonStyle(.bordered)
            .disabled(speed >= PlaybackClock.speedRange.upperBound - 1e-9)
            .accessibilityLabel("Faster")
            .accessibilityIdentifier("learn.faster")
        }
    }

    @ViewBuilder private var controls: some View {
        Picker("Show part", selection: $session.role) {
            Text("Leader").tag(Role.leader)
            Text("Follower").tag(Role.follower)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("learn.role")

        if !showFootprints {
            Picker("Camera", selection: $camera) {
                ForEach(CameraMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("learn.camera")
        }

        CountStepper(title: "Loop from count \(session.loopCounts.lowerBound)",
                     value: Binding(get: { session.loopCounts.lowerBound },
                                    set: { session.setLoop($0...max($0, session.loopCounts.upperBound)); aids.reset() }),
                     range: 1...session.stepCounts)
            .accessibilityIdentifier("learn.loopFrom")
        CountStepper(title: "Loop to count \(session.loopCounts.upperBound)",
                     value: Binding(get: { session.loopCounts.upperBound },
                                    set: { session.setLoop(min($0, session.loopCounts.lowerBound)...$0); aids.reset() }),
                     range: 1...session.stepCounts)
            .accessibilityIdentifier("learn.loopTo")
        Toggle("Mirror", isOn: $session.clock.mirrored)
            .accessibilityIdentifier("learn.mirror")
        Toggle("Torso arrow and axis", isOn: $showMarks)
            .accessibilityIdentifier("learn.marks")
        Toggle("Say the counts", isOn: $speakCounts)
            .accessibilityIdentifier("learn.speakCounts")
        Toggle("Tap on strong beats", isOn: $hapticTaps)
            .accessibilityIdentifier("learn.hapticTaps")
    }

    private func tick(_ now: Date) {
        guard let seconds = frame.elapsed(at: now), session.playing else { return }
        session.advance(seconds: seconds)
        aids.speakCounts = speakCounts
        aids.hapticTaps = hapticTaps
        aids.tick(beat: session.beat, beatsPerSecond: session.clock.tempoBPM / 60 * session.clock.speed,
                  meter: session.meter, loop: session.loopBeats)
    }

    /// Practising is hands-free, so the screen must not lock while this screen is open.
    private func keepAwake(_ on: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }
}

/// Sends the time once per display frame while running, for the Learn and floor clocks. It replaces a
/// TimelineView whose date fed onChange: the tick there changed state, the redraw read a new date and
/// fired the change again in the same frame.
@MainActor final class FrameDriver {
    let frames = PassthroughSubject<Date, Never>()
    #if canImport(UIKit)
    private var link: CADisplayLink?

    func run(_ on: Bool) {
        if on, link == nil {
            let link = CADisplayLink(target: Target(self), selector: #selector(Target.frame(_:)))
            link.add(to: .main, forMode: .common)
            self.link = link
        } else if !on {
            link?.invalidate()
            link = nil
        }
    }

    /// The display link holds its target strongly, so it holds this instead of the driver. Once the
    /// driver is gone the link stops itself. The link runs on the main run loop, so the callback is on
    /// the main actor.
    @MainActor private final class Target: NSObject {
        weak var driver: FrameDriver?
        init(_ driver: FrameDriver) { self.driver = driver }
        @objc func frame(_ link: CADisplayLink) {
            if let driver { driver.frames.send(Date()) } else { link.invalidate() }
        }
    }
    #else
    func run(_ on: Bool) {}
    #endif
}
