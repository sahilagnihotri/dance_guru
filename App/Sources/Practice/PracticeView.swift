import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Dance to music in the room, or to the built-in rhythm when there is none or the mic is off.
struct PracticeView: View {
    @Bindable var settings: UserSettings
    @State private var model: PracticeModel?
    @State private var recording: PracticeRecording = {
        let launch = LaunchOptions.current
        return PracticeRecording(recorder: Recorders.make(uiTesting: launch.isUITesting),
                                 files: .forLaunch(uiTesting: launch.isUITesting))
    }()
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    PracticeContent(model: model, recording: recording, role: settings.role ?? .leader)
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
            if let model {
                Task { await recording.finish(style: model.style, level: model.level, context: context) }
                model.stop()
            }
            keepAwake(false)
        }
    }

    private func keepAwake(_ on: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }
}

struct PracticeContent: View {
    let model: PracticeModel
    let recording: PracticeRecording
    let role: Role
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var context
    @AppStorage("practice.musicNoteSeen") private var musicNoteSeen = false
    @State private var showSaved = false

    var body: some View {
        VStack(spacing: 16) {
            Text(model.phase.status)
                .font(.headline)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier(model.phase == .micDenied ? "practice.micDenied" : "practice.status")
            if let error = model.error ?? recording.error {
                Text(error).foregroundStyle(.red).font(.callout).accessibilityIdentifier("practice.error")
            }
            if showSaved {
                savedNote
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
                        .accessibilityValue(beat.map { "Phrase \(model.style.meter.position(atBeat: $0).phrase + 1)" } ?? "")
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
            CountStepper(title: "Tempo \(Int(model.bpm.rounded()))",
                         value: Binding(get: { model.bpm }, set: { model.setTempo($0) }),
                         range: 60...200, step: 4)
                .accessibilityIdentifier("practice.bpm")
        }
        HStack {
            recordButton
            Button("Stop", role: .destructive) {
                Task {
                    await finishRecording()
                    model.stop()
                }
            }
            .accessibilityIdentifier("practice.stop")
        }
    }

    @ViewBuilder private var recordButton: some View {
        switch recording.state {
        case .idle:
            Button {
                Task { await recording.start() }
            } label: {
                Label("Record", systemImage: "record.circle")
            }
            .accessibilityIdentifier("practice.record")
        case .recording(let since):
            Button {
                Task { await finishRecording() }
            } label: {
                HStack {
                    Image(systemName: "stop.circle.fill").foregroundStyle(.red)
                    Text(since, style: .timer).monospacedDigit()
                }
            }
            .accessibilityIdentifier("practice.stopRecording")
        case .saving:
            ProgressView().accessibilityIdentifier("practice.saving")
        }
    }

    private var savedNote: some View {
        VStack(spacing: 6) {
            Label("Saved to Library", systemImage: "checkmark.circle")
                .accessibilityIdentifier("practice.saved")
            if !musicNoteSeen {
                Text("If you share a video with commercial music in it, the site you post to may mute or remove it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("practice.musicNote")
            }
            Button("OK") {
                musicNoteSeen = true
                showSaved = false
            }
            .accessibilityIdentifier("practice.savedOK")
        }
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func finishRecording() async {
        let before = recording.savedCount
        await recording.finish(style: model.style, level: model.level, context: context)
        if recording.savedCount > before { showSaved = true }
    }
}
