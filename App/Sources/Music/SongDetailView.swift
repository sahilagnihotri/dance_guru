import DanceGuruAudio
import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI

/// One saved song: its name, tempo and style, renaming, naming again with Shazam, the Apple Music
/// link, and delete. Songs have no share or export button: recordings stay private on the device.
struct SongDetailView: View {
    @Bindable var song: SavedSong
    let model: SongRecordingModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var renaming = false
    @State private var confirmingDelete = false
    @State private var confirmingRemove = false
    @State private var trimming = false
    @State private var tapping = false
    @State private var working = false
    @State private var message: String?

    private var here: Bool { model.files.exists(song.audioFileName) }

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    SongArtwork(url: song.artworkURL, size: 88)
                        .accessibilityLabel(song.artworkURL == nil ? "No artwork" : "Artwork")
                        .accessibilityIdentifier("music.artwork")
                    VStack(alignment: .leading, spacing: 6) {
                        Text(song.title).font(.title3.weight(.semibold)).accessibilityIdentifier("music.title")
                        if !song.artist.isEmpty {
                            Text(song.artist).foregroundStyle(.secondary).accessibilityIdentifier("music.artist")
                        }
                        Text(song.bpm > 0 ? "\(Int(song.bpm.rounded())) BPM" : "Beat not found")
                            .font(.callout.monospacedDigit())
                            .accessibilityIdentifier("music.tempo")
                    }
                }
                if !here {
                    Text("This song is on another device. Songs stay on the device that recorded them, and are deleted there. If that device is gone, you can remove the song from your library.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            Section {
                Picker("Style", selection: Binding(get: { song.style }, set: { setStyle($0) })) {
                    ForEach(Style.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                .disabled(working)
                .accessibilityIdentifier("music.style")
                if working || model.isBusy { MusicProgress(state: model.isBusy ? model.state : .analysing) }
                if let message { Text(message).font(.callout).accessibilityIdentifier("music.message") }
            }
            if here {
                Section {
                    Button("Practise to this song", systemImage: "figure.dance") {
                        navigation?.practise(song.id)
                    }
                    .disabled(song.bpm <= 0 || working || model.isBusy)
                    .accessibilityIdentifier("music.practise")
                } footer: {
                    if song.bpm <= 0 { Text("Dance Guru could not find the beat in this song.") }
                }
            }
            Section {
                Button("Rename", systemImage: "pencil") { renaming = true }
                    .accessibilityIdentifier("music.rename")
                if here {
                    Button("Name with Shazam again", systemImage: "magnifyingglass") { identify() }
                        .disabled(working || model.isBusy)
                        .accessibilityIdentifier("music.identify")
                }
                if here {
                    Button("Trim", systemImage: "scissors") { trimming = true }
                        .disabled(working || model.isBusy)
                        .accessibilityIdentifier("music.trim")
                }
                if here {
                    Button("Correct the beat by tapping", systemImage: "hand.tap") { tapping = true }
                        .disabled(working || model.isBusy)
                        .accessibilityIdentifier("music.correctBeat")
                }
                if !song.shazamID.isEmpty {
                    Button("Add to my Shazam library", systemImage: "plus.circle") { addToShazam() }
                        .disabled(working)
                        .accessibilityIdentifier("music.addToShazam")
                }
            }
            if let link = AppleMusicHint.link(for: song) {
                Section {
                    Link(destination: link) { Label("Open in Apple Music", systemImage: "music.note") }
                        .accessibilityIdentifier("music.appleMusic")
                    Button("Practise by listening", systemImage: "mic") { navigation?.listenToMusic() }
                        .accessibilityIdentifier("music.listenToAppleMusic")
                } footer: {
                    Text(AppleMusicHint.explanation).accessibilityIdentifier("music.appleMusicNote")
                }
            }
            if here {
                Section {
                    Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                        .accessibilityIdentifier("music.delete")
                        .confirmationDialog("Delete \(song.title)?", isPresented: $confirmingDelete,
                                            titleVisibility: .visible) {
                            Button("Delete song", role: .destructive) { delete() }
                                .accessibilityIdentifier("music.confirmDelete")
                        } message: {
                            Text("The recording is deleted from every device.")
                        }
                } footer: {
                    Text("A recording cannot be made again.")
                }
            } else {
                Section {
                    Button("Remove from library", systemImage: "trash", role: .destructive) { confirmingRemove = true }
                        .accessibilityIdentifier("music.remove")
                        .confirmationDialog("Remove \(song.title) from your library?", isPresented: $confirmingRemove,
                                            titleVisibility: .visible) {
                            Button("Remove song", role: .destructive) { remove() }
                                .accessibilityIdentifier("music.confirmRemove")
                        } message: {
                            Text("The song leaves the list on every device. If another device still holds the recording, it stays there out of sight.")
                        }
                } footer: {
                    Text("Use this when the device that recorded the song is gone for good.")
                }
            }
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $renaming) {
            RenameSongView(song: song)
        }
        .sheet(isPresented: $tapping) {
            TapBeatView(song: song, files: model.files) { message = $0 }
        }
        .sheet(isPresented: $trimming) {
            TrimSongView(song: song, files: model.files) { message = $0 }
        }
    }

    private func setStyle(_ style: Style) {
        guard style != song.style else { return }
        working = true
        message = nil
        Task {
            do {
                try await MusicLibrary.setStyle(style, of: song, files: model.files, context: context)
            } catch {
                message = "The beat could not be found again: \(error.localizedDescription)"
            }
            working = false
        }
    }

    private func identify() {
        message = nil
        Task {
            if !(await model.name(song, context: context)) { message = "Shazam did not recognise this song." }
        }
    }

    private func addToShazam() {
        message = nil
        working = true
        Task {
            message = await model.addToShazam(song)
            working = false
        }
    }

    private func remove() {
        do {
            try MusicLibrary.removeFromLibrary(song, files: model.files, context: context)
            dismiss()
        } catch {
            message = "Could not remove: \(error.localizedDescription)"
        }
    }

    private func delete() {
        do {
            try MusicLibrary.delete(song, files: model.files, context: context)
            dismiss()
        } catch {
            message = "Could not delete: \(error.localizedDescription)"
        }
    }
}

private struct RenameSongView: View {
    let song: SavedSong
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var artist = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title).accessibilityIdentifier("music.renameTitle")
                TextField("Artist", text: $artist).accessibilityIdentifier("music.renameArtist")
            }
            .navigationTitle("Rename")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? MusicLibrary.rename(song, title: title, artist: artist, context: context)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("music.renameSave")
                }
            }
        }
        .onAppear {
            title = song.title
            artist = song.artist
        }
    }
}

/// Choose where the song starts and ends, then keep only that part. The recording is replaced, so it
/// asks first.
private struct TrimSongView: View {
    let song: SavedSong
    let files: SongFiles
    let finished: (String) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var start = 0.0
    @State private var end = 0.0
    @State private var confirming = false
    @State private var working = false
    @State private var problem: String?
    /// Read once when the sheet opens: the sliders redraw the copy on every step.
    @State private var tapped: BeatGrid?

    private var duration: Double { song.durationSeconds }

    /// The same decision the trim acts on, for the range now chosen.
    private var beatOutcome: SongTrim.BeatOutcome {
        SongTrim.beatOutcome(tapped: tapped, range: SongTrim.Range(start: max(0, start), end: min(duration, end)))
    }

    private var check: SongTrim.Problem? {
        do { _ = try SongTrim.validate(start: start, end: end, duration: duration) } catch { return error as? SongTrim.Problem }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Start") {
                    Slider(value: $start, in: 0...max(duration, 1), step: 0.5)
                        .accessibilityIdentifier("music.trimStart")
                        .accessibilityValue(Self.clock(start))
                    Text(Self.clock(start)).monospacedDigit().accessibilityIdentifier("music.trimStartLabel")
                }
                Section("End") {
                    Slider(value: $end, in: 0...max(duration, 1), step: 0.5)
                        .accessibilityIdentifier("music.trimEnd")
                        .accessibilityValue(Self.clock(end))
                    Text(Self.clock(end)).monospacedDigit().accessibilityIdentifier("music.trimEndLabel")
                }
                Section {
                    if let check {
                        Text(check.localizedDescription).foregroundStyle(.red).accessibilityIdentifier("music.trimProblem")
                    } else {
                        Text("Keeps \(Self.clock(end - start)) of \(Self.clock(duration)).")
                            .accessibilityIdentifier("music.trimKeeps")
                    }
                    if let problem { Text(problem).foregroundStyle(.red).accessibilityIdentifier("music.trimFailed") }
                } footer: {
                    Text("The recording is replaced by the part you keep. \(Self.beatNote(beatOutcome == .tappedBeatKept)) This cannot be undone.")
                }
            }
            .navigationTitle("Trim")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(working) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Trim") { confirming = true }
                        .disabled(check != nil || working)
                        .accessibilityIdentifier("music.trimSave")
                }
            }
            .confirmationDialog("Trim \(song.title)?", isPresented: $confirming, titleVisibility: .visible) {
                Button("Replace the recording", role: .destructive) { trim() }
                    .accessibilityIdentifier("music.confirmTrim")
            } message: {
                Text("Only \(Self.clock(end - start)) is kept. The rest is deleted from this device. \(Self.beatNote(beatOutcome == .tappedBeatKept))")
            }
            .overlay { if working { ProgressView("Trimming").padding().background(.regularMaterial, in: .rect(cornerRadius: 12)) } }
        }
        .interactiveDismissDisabled(working)
        .onAppear {
            start = 0
            end = duration
            tapped = SongTrim.tappedGrid(for: song, files: files)
        }
    }

    private func trim() {
        working = true
        problem = nil
        Task {
            do {
                let outcome = try await SongTrim.trim(song, start: start, end: end, files: files, context: context)
                let beat = outcome == .tappedBeatKept ? "The beat you tapped was kept." : "The beat was found again."
                finished("Trimmed to \(Self.clock(song.durationSeconds)). \(beat)")
                dismiss()
            } catch {
                problem = error.localizedDescription
            }
            working = false
        }
    }

    static func beatNote(_ tapped: Bool) -> String {
        tapped ? "The beat you tapped is kept for the part you keep."
               : "The beat is found again on the part you keep."
    }

    static func clock(_ seconds: Double) -> String {
        let s = Int(max(0, seconds).rounded())
        return "\(s / 60):" + String(format: "%02d", s % 60)
    }
}

/// Plays the song while the dancer taps the beat, then moves the song's beat grid onto the taps. For a
/// song the app got wrong: half or double time, or beats a little early or late.
private struct TapBeatView: View {
    let song: SavedSong
    let files: SongFiles
    let finished: (String) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var model = BeatTapModel(clock: SongPlayer())

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Tap on every beat while the song plays. Tap at least four in a row, then save. The current tempo is \(song.bpm > 0 ? "\(Int(song.bpm.rounded())) BPM" : "unknown").")
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .accessibilityIdentifier("music.tapHint")
                Button {
                    model.tap()
                } label: {
                    Text("Tap")
                        .font(.largeTitle.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 160)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!model.playing)
                .accessibilityIdentifier("music.tapBeat")
                VStack(spacing: 4) {
                    Text("\(model.tapCount) taps").monospacedDigit().accessibilityIdentifier("music.tapCount")
                    if let bpm = model.bpm {
                        Text("\(Int(bpm.rounded())) BPM").foregroundStyle(.secondary).monospacedDigit()
                            .accessibilityIdentifier("music.tapTempo")
                    }
                }
                if let failure = model.failure {
                    Text(failure).foregroundStyle(.red).multilineTextAlignment(.center)
                        .accessibilityIdentifier("music.tapFailed")
                }
                HStack {
                    Button("Start over") { model.reset() }
                        .disabled(model.tapCount == 0)
                        .accessibilityIdentifier("music.tapReset")
                    if !model.playing {
                        Button("Play again", systemImage: "play.fill") { model.start(files.url(for: song.audioFileName)) }
                            .accessibilityIdentifier("music.tapPlay")
                    }
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Tap the beat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { close() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!model.canSave)
                        .accessibilityIdentifier("music.tapSave")
                }
            }
        }
        .onAppear { model.start(files.url(for: song.audioFileName)) }
        .onDisappear { model.stop() }
    }

    private func close() {
        model.stop()
        dismiss()
    }

    private func save() {
        Task {
            if await model.save(song, files: files, context: context) == nil {
                model.stop()
                finished("The beat was corrected to \(Int(song.bpm.rounded())) BPM.")
                dismiss()
            }
        }
    }
}
