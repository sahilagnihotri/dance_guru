import DanceGuruKit
import DanceGuruStore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Dance to music in the room, or to the built-in rhythm when there is none or the mic is off.
struct PracticeView: View {
    @Bindable var settings: UserSettings
    @State private var model: PracticeModel?

    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    PracticeContent(model: model, role: settings.role ?? .leader)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Practice")
        }
        .onAppear {
            if model?.style != settings.style || model?.level != settings.level {
                model?.stop()
                model = PracticeModel(style: settings.style, level: settings.level)
            }
            keepAwake(true)
        }
        .onDisappear {
            model?.stop()
            keepAwake(false)
        }
    }

    private func keepAwake(_ on: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }
}

private struct PracticeContent: View {
    let model: PracticeModel
    let role: Role
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 16) {
            Text(model.phase.status)
                .font(.headline)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier(model.phase == .micDenied ? "practice.micDenied" : "practice.status")
            if let error = model.error {
                Text(error).foregroundStyle(.red).font(.callout).accessibilityIdentifier("practice.error")
            }
            switch model.phase {
            case .choosing, .micDenied:
                chooser
            case .listening, .locked, .paused, .builtIn:
                running
            }
        }
        .padding()
    }

    private var chooser: some View {
        VStack(spacing: 12) {
            Spacer()
            if model.phase == .micDenied {
                Text("Turn it on in Settings to dance to your own music, or practise now with the built-in rhythm.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                #if canImport(UIKit)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .accessibilityIdentifier("practice.openSettings")
                #endif
            } else {
                Button {
                    Task { await model.listen() }
                } label: {
                    Label("Listen to music", systemImage: "mic").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("practice.listen")
            }
            Button {
                model.useBuiltInRhythm()
            } label: {
                Label("Use the built-in rhythm", systemImage: "metronome").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("practice.useBuiltIn")
            Spacer()
        }
    }

    private var running: some View {
        TimelineView(.animation) { _ in
            let musicBeat = model.musicBeat
            let beat = model.sequenceBeat
            VStack(spacing: 12) {
                HStack {
                    Circle()
                        .fill(.tint.opacity(0.2 + 0.8 * PracticeTimeline.pulse(atBeat: musicBeat ?? 0.5)))
                        .frame(width: 22, height: 22)
                        .accessibilityIdentifier("practice.pulse")
                    Text("\(Int(model.bpm.rounded())) BPM")
                        .font(.title2.monospacedDigit())
                        .accessibilityIdentifier("practice.tempo")
                    Spacer()
                    Text(beat.map { "Count \(model.style.meter.position(atBeat: $0).count)" } ?? "Waiting")
                        .monospacedDigit()
                        .accessibilityIdentifier("practice.count")
                }
                if let sequence = model.sequence {
                    CoupleView(sequence: sequence, beat: beat ?? 0, me: role)
                        .frame(maxHeight: .infinity)
                } else {
                    Spacer()
                }
                controls
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if model.source == .mic {
            Button {
                model.tap()
            } label: {
                Text("Tap the beat").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("practice.tap")
        } else {
            Stepper("Tempo \(Int(model.bpm.rounded()))", value: Binding(get: { model.bpm }, set: { model.setTempo($0) }),
                    in: 60...200, step: 4)
                .accessibilityIdentifier("practice.bpm")
        }
        Button("Stop", role: .destructive) { model.stop() }
            .accessibilityIdentifier("practice.stop")
    }
}
