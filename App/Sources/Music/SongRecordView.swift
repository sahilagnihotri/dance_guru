import DanceGuruKit
import SwiftData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The recording sheet: starts at once, shows the time and the sound level, then saves, finds the
/// beat and names the song.
struct SongRecordView: View {
    let model: SongRecordingModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    /// Starts as the style chosen on Learn and Practice (DG-91).
    @State private var style: Style

    init(model: SongRecordingModel, style: Style = .tango) {
        self.model = model
        _style = State(initialValue: style)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                content
            }
            .padding()
            .navigationTitle("Record a song")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await model.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { model.noteLeftApp() }
        }
        .onChange(of: model.state) { _, new in
            if case .done = new {
                model.reset()
                dismiss()
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .idle:
            ProgressView()
        case .micDenied:
            Text("Dance Guru needs the microphone to record a song. Turn it on in Settings.")
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("music.micDenied")
            #if canImport(UIKit)
            Button("Open Settings") {
                if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("music.openSettings")
            #endif
            closeButton
        case .recording(let since):
            Text("Start the song first, in Spotify or any app, out loud near the phone. Stay on this screen while it records. Headphones will not work.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("music.hint")
            TimelineView(.periodic(from: since, by: 0.1)) { tl in
                VStack(spacing: 16) {
                    // The seconds actually recorded, not the wall clock: a stalled recording stops the timer.
                    let _ = tl.date
                    Text(Duration.seconds(model.capture.seconds), format: .time(pattern: .minuteSecond))
                        .font(.system(size: 56, weight: .semibold, design: .rounded).monospacedDigit())
                        .accessibilityIdentifier("music.timer")
                    ProgressView(value: min(1, max(0, Double(model.capture.level))))
                        .accessibilityLabel("Sound level")
                        .accessibilityIdentifier("music.level")
                    if let heard = model.liveMatch {
                        Text(heard.artist.isEmpty ? "Heard: \(heard.title)" : "Heard: \(heard.title) by \(heard.artist)")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("music.liveName")
                    }
                    if let warning = model.gapWarning {
                        Text(warning)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.orange)
                            .accessibilityIdentifier("music.gap")
                    }
                }
            }
            Color.clear.frame(height: 0)
                .task(id: since) {
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .milliseconds(500))
                        await model.stopIfFull(style: style, context: context)
                    }
                }
            SongStyleMenu(style: $style)
            HStack {
                Button("Cancel", role: .cancel) {
                    Task {
                        await model.cancel()
                        dismiss()
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("music.cancel")
                Button {
                    Task { await model.stop(style: style, context: context) }
                } label: {
                    Label("Stop and save", systemImage: "stop.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("music.stop")
            }
            .controlSize(.large)
        case .analysing, .naming:
            MusicProgress(state: model.state)
        case .done:
            ProgressView()
        case .failed(let why):
            Text(why)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("music.error")
            closeButton
        }
    }

    private var closeButton: some View {
        Button("Close") {
            model.reset()
            dismiss()
        }
        .accessibilityIdentifier("music.close")
    }
}

/// The style a recording is saved under: one menu of every style grouped by dance, as on Learn and Practice.
/// A segmented control truncated four styles on a phone and showed two "Tango" segments (DG-89).
struct SongStyleMenu: View {
    @Binding var style: Style
    /// Recording uses "music.recordStyle"; a saved song's own menu passes its own id (DG-106).
    var identifier = "music.recordStyle"

    /// The menu's own label: the style's song tag, "Milonga" or "Ballroom tango", never a bare "Tango" twice.
    static func label(_ style: Style) -> String { DanceChoice.name(style) }

    var body: some View {
        Menu {
            SongStyleItems(current: style) { style = $0 }
        } label: {
            HStack(spacing: 4) {
                Text("Style: \(Self.label(style))").lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
            }
        }
        .accessibilityLabel("Style")
        .accessibilityValue(Self.label(style))
        .accessibilityIdentifier(identifier)
    }
}

/// Every style grouped by dance, the current one ticked. Menu content shared by the recording menu, a saved
/// song's detail and the row's context menu.
struct SongStyleItems: View {
    let current: Style
    let pick: (Style) -> Void

    var body: some View {
        ForEach(DanceChoice.sections(), id: \.dance) { section in
            Section(section.dance.displayName) {
                ForEach(section.styles, id: \.self) { item in
                    Button {
                        pick(item)
                    } label: {
                        if item == current {
                            Label(item.displayName, systemImage: "checkmark")
                        } else {
                            Text(item.displayName)
                        }
                    }
                    .accessibilityIdentifier(DanceChoice.itemID(item))
                }
            }
        }
    }
}
