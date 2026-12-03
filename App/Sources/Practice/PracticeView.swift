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
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @Query(sort: \SavedSong.createdAt, order: .reverse) private var songs: [SavedSong]
    private let files = SongFiles.forLaunch(uiTesting: LaunchOptions.current.isUITesting)

    /// Songs with a beat that are on this device.
    private var playable: [SavedSong] {
        songs.filter { $0.bpm > 0 && files.exists($0.audioFileName) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    PracticeContent(model: model, recording: recording, role: settings.role ?? .leader,
                                    songs: playable, play: { song in Task { await play(song) } })
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Practice")
            .toolbar {
                // Choose what to dance before starting; a change while dancing would restart the practice.
                if Self.canChoose(model?.phase) {
                    ToolbarItem(placement: .topBarTrailing) {
                        DancePicker(settings: settings, idPrefix: "practice", showsLevel: true)
                    }
                }
            }
        }
        .onChange(of: settings.style) { makeModel() }
        .onChange(of: settings.level) { makeModel() }
        .onAppear {
            makeModel()
            keepAwake(true)
        }
        .task(id: navigation?.practiseSong) {
            guard let id = navigation?.practiseSong else { return }
            navigation?.practiseSong = nil
            if let song = songs.first(where: { $0.id == id }) { await play(song) }
        }
        .task(id: navigation?.listenRequested) {
            guard navigation?.takeListenRequest() == true else { return }
            makeModel()
            await model?.listen()
        }
        .onDisappear {
            if let model {
                Task { await recording.finish(style: model.style, level: model.level, context: context) }
                model.stop()
            }
            keepAwake(false)
        }
    }

    /// The songs offered for `style`: its own songs, or every song when `showAll` is on. Order is kept.
    static func songs(_ songs: [SavedSong], style: Style, showAll: Bool) -> [SavedSong] {
        showAll ? songs : songs.filter { $0.style == style }
    }

    /// The style and level menus show while choosing how to practise, never while the figures run.
    nonisolated static func canChoose(_ phase: PracticePhase?) -> Bool {
        switch phase {
        case .choosing, .micDenied: true
        case nil, .listening, .locked, .paused, .builtIn, .song: false
        }
    }

    /// A new practice when there is none yet or the style or level changed.
    private func makeModel() {
        if model?.style != settings.style || model?.level != settings.level {
            model?.stop()
            model = PracticeModel(style: settings.style, level: settings.level)
        }
    }

    private func play(_ song: SavedSong) async {
        makeModel()
        guard let model else { return }
        let grid = try? await MusicLibrary.grid(for: song, files: files, context: context)
        guard let grid else {
            model.songUnavailable()
            return
        }
        model.useSong(id: song.id, title: song.title, grid: grid, file: files.url(for: song.audioFileName))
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
    /// Saved songs that can be danced to; the song button shows only when there is one.
    var songs: [SavedSong] = []
    var play: (SavedSong) -> Void = { _ in }
    @State private var choosingSong = false
    /// The song list shows the chosen style's songs unless this is on (DG-91).
    @State private var showAllSongs = false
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
            case .listening, .locked, .paused, .builtIn, .song:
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
            if !songs.isEmpty {
                Button {
                    choosingSong = true
                } label: {
                    Label("Dance to a saved song", systemImage: "music.note.list").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityIdentifier("practice.useSong")
            }
            Spacer()
        }
        .sheet(isPresented: $choosingSong) {
            NavigationStack {
                let shown = PracticeView.songs(songs, style: model.style, showAll: showAllSongs)
                List {
                    Section {
                        ForEach(shown) { song in
                            Button {
                                choosingSong = false
                                play(song)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(song.title)
                                    Text(showAllSongs ? "\(DanceChoice.name(song.style)), \(Int(song.bpm.rounded())) BPM"
                                                      : "\(Int(song.bpm.rounded())) BPM")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityIdentifier("practice.songRow")
                        }
                    } footer: {
                        if shown.isEmpty {
                            Text("No saved \(DanceChoice.name(model.style).lowercased()) songs yet.")
                                .accessibilityIdentifier("practice.noStyleSongs")
                        }
                    }
                    Section {
                        Toggle("Show songs of every style", isOn: $showAllSongs)
                            .accessibilityIdentifier("practice.allSongs")
                    }
                }
                .navigationTitle("Saved songs")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { choosingSong = false } }
                }
            }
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
        } else if model.source == .builtIn {
            CountStepper(title: "Tempo \(Int(model.bpm.rounded()))",
                         value: Binding(get: { model.bpm }, set: { model.setTempo($0) }),
                         range: PracticeTempo.bounds, step: 4)
                .accessibilityIdentifier("practice.bpm")
            if let hint = PracticeTempo.hint(model.style, bpm: model.bpm) {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("practice.tempoHint")
            }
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
