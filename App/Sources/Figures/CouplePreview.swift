import SwiftUI
import DanceGuruKit

/// Plays one step on a loop with the playback clock. The spike checkpoint screen for plan task 9.
struct CouplePreview: View {
    let step: Step
    let me: Role
    @State private var clock: PlaybackClock
    @State private var camera: CameraMode = .orbit
    @State private var playing = true
    @State private var lastTick: Date?

    init(step: Step, me: Role, tempoBPM: Double = 60) {
        self.step = step
        self.me = me
        _clock = State(initialValue: PlaybackClock(tempoBPM: tempoBPM, speed: 0.5))
    }

    private var sequence: PracticeSequence { .single(step) }
    private var meter: Meter { step.style.meter }

    var body: some View {
        VStack(spacing: 12) {
            TimelineView(.animation(paused: !playing)) { context in
                CoupleView(sequence: sequence, beat: loopedBeat, me: me, camera: camera)
                    .onChange(of: context.date) { _, now in tick(now) }
            }
            Text(countLabel).font(.title2.monospacedDigit().weight(.semibold))
                .accessibilityIdentifier("couple.count")
            Picker("Camera", selection: $camera) {
                ForEach(CameraMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            HStack {
                Button(playing ? "Pause" : "Play") {
                    playing.toggle()
                    lastTick = nil
                }
                Slider(value: Binding(get: { clock.speed }, set: { clock.speed = $0 }),
                       in: PlaybackClock.speedRange)
                Text("\(Int(clock.speed * 100))%").monospacedDigit()
            }
        }
        .padding()
        .navigationTitle(step.name)
    }

    /// The single step repeats: once the clock passes its end, play it again from the top.
    private var loopedBeat: Double {
        guard step.durationBeats > 0 else { return 0 }
        return clock.beat.truncatingRemainder(dividingBy: step.durationBeats)
    }

    private var countLabel: String {
        let position = meter.position(atBeat: loopedBeat)
        return "\(position.count)"
    }

    private func tick(_ now: Date) {
        defer { lastTick = now }
        guard playing, let last = lastTick else { return }
        clock.advance(seconds: now.timeIntervalSince(last), meter: meter)
    }
}
