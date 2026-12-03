import AVFoundation
import DanceGuruAudio
import DanceGuruKit
import SwiftUI
import UniformTypeIdentifiers

/// Hidden tool for building beat ground truth: play a recording, tap along, export `BeatAnnotation` JSON,
/// and score the tracker against a folder of annotations. Reached by tapping the version in Settings 7 times.
struct AnnotateView: View {
    private enum Picking { case recording, folder }

    @State private var picking: Picking?
    @State private var player: AVAudioPlayer?
    @State private var recordingName: String?
    @State private var pattern: RhythmPattern = .tango
    @State private var marks = AnnotationMarks()
    @State private var lastKind: AnnotationMarks.Kind?
    @State private var touchDown: (media: Double, wall: Date)?
    @State private var isPlaying = false
    @State private var exportURL: URL?
    @State private var rows: [EvaluationRow] = []
    @State private var isEvaluating = false
    @State private var message: String?

    var body: some View {
        Form {
            Section("Recording") {
                Button(recordingName ?? "Choose a recording") { picking = .recording }
                    .accessibilityIdentifier("annotate.chooseRecording")
                Picker("Rhythm", selection: $pattern) {
                    ForEach(RhythmPattern.allCases, id: \.self) { Text(Self.patternName($0)).tag($0) }
                }
                if player != nil {
                    Button(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill", action: togglePlay)
                }
            }
            Section {
                pad
                LabeledContent("Beats", value: "\(marks.beats.count)")
                LabeledContent("Downbeats", value: "\(marks.downbeats.count)")
                LabeledContent("Phrase starts", value: "\(marks.phraseStarts.count)")
                if !marks.isEmpty {
                    Button("Export JSON", action: export).accessibilityIdentifier("annotate.export")
                    if let exportURL {
                        ShareLink(item: exportURL).accessibilityIdentifier("annotate.share")
                    }
                    Button("Clear", role: .destructive) { marks.clear(); exportURL = nil; lastKind = nil }
                }
            } header: {
                Text("Tap along")
            } footer: {
                Text("Tap on every beat. Hold on a downbeat. Double tap where a phrase starts.")
            }
            Section("Evaluate the tracker") {
                Button("Choose a folder of annotations") { picking = .folder }
                    .accessibilityIdentifier("annotate.chooseFolder")
                if isEvaluating { ProgressView() }
                ForEach(rows) { row in
                    VStack(alignment: .leading) {
                        Text(row.recording).font(.headline)
                        if let error = row.error {
                            Text(error).foregroundStyle(.red)
                        } else {
                            Text("Beat F \(score(row.beatF))  Downbeat F \(score(row.downbeatF))").monospacedDigit()
                        }
                    }
                }
            }
            if let message { Text(message).foregroundStyle(.secondary) }
        }
        .navigationTitle("Annotate")
        .fileImporter(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }),
                      allowedContentTypes: picking == .folder ? [.folder] : [.audio]) { result in
            let mode = picking
            picking = nil
            switch result {
            case .success(let url): mode == .folder ? evaluate(url) : load(url)
            case .failure(let error): message = error.localizedDescription
            }
        }
        .onDisappear { player?.stop() }
    }

    private var pad: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.tint.opacity(touchDown == nil ? 0.15 : 0.4))
            .frame(height: 180)
            .overlay { Text(label(lastKind)).font(.title2.bold()) }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if touchDown == nil { touchDown = (player?.currentTime ?? 0, .now) }
                }
                .onEnded { _ in
                    guard let down = touchDown else { return }
                    touchDown = nil
                    let held = Date.now.timeIntervalSince(down.wall)
                    lastKind = marks.touch(media: down.media, wall: down.wall.timeIntervalSinceReferenceDate, held: held)
                    exportURL = nil
                })
            .accessibilityIdentifier("annotate.pad")
            .accessibilityAddTraits(.isButton)
    }

    private func label(_ kind: AnnotationMarks.Kind?) -> String {
        switch kind {
        case .beat: "Beat"
        case .downbeat: "Downbeat"
        case .phraseStart: "Phrase start"
        case nil: "Tap here"
        }
    }

    /// The picker name of a rhythm, the same as the style's song tag: "Ballroom tango", not the raw value
    /// capitalised into "Ballroomtango" (DG-89).
    static func patternName(_ pattern: RhythmPattern) -> String {
        let style: Style = switch pattern {
        case .tango: .tango
        case .milonga: .milonga
        case .vals: .vals
        case .ballroomTango: .ballroomTango
        }
        return DanceChoice.name(style)
    }

    private func score(_ f: Double?) -> String { f.map { String(format: "%.2f", $0) } ?? "n/a" }

    private func togglePlay() {
        guard let player else { return }
        if player.isPlaying { player.pause() } else { player.play() }
        isPlaying = player.isPlaying
    }

    /// Copies the picked file into the app's temp folder, so playback does not depend on security-scoped access.
    private func load(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(url.lastPathComponent)
        do {
            try? FileManager.default.removeItem(at: copy)
            try FileManager.default.copyItem(at: url, to: copy)
            player?.stop()
            player = try AVAudioPlayer(contentsOf: copy)
            if TestAudio.muted { player?.volume = 0 }
            player?.prepareToPlay()
            recordingName = url.lastPathComponent
            marks.clear()
            exportURL = nil
            isPlaying = false
            message = nil
        } catch {
            message = "Could not open \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    private func export() {
        let name = recordingName ?? "recording"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(AnnotationFiles.fileName(for: name))
        do {
            try AnnotationFiles.encode(marks.annotation(recording: name, pattern: pattern)).write(to: url)
            exportURL = url
        } catch {
            message = "Could not write the annotation: \(error.localizedDescription)"
        }
    }

    private func evaluate(_ folder: URL) {
        isEvaluating = true
        rows = []
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                let scoped = folder.startAccessingSecurityScopedResource()
                defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
                return AnnotationEvaluator.evaluate(folder: folder)
            }.value
            rows = result
            isEvaluating = false
            if result.isEmpty { message = "No annotations found in \(folder.lastPathComponent)." }
        }
    }
}
