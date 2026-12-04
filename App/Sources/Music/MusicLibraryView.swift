import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The Songs half of the Library tab: saved songs, newest first, with record and import buttons.
/// Shown inside the Library's navigation stack.
struct MusicLibraryView: View {
    @Query(sort: \SavedSong.createdAt, order: .reverse) private var songs: [SavedSong]
    @Query(sort: \UserSettings.createdAt) private var settings: [UserSettings]
    @Environment(\.modelContext) private var context
    @State private var model = MusicFactory.recordingModel(uiTesting: LaunchOptions.current.isUITesting)
    @State private var recording = false
    @State private var importing = false
    @State private var error: String?

    var body: some View {
        Group {
            if songs.isEmpty && !model.isBusy {
                ContentUnavailableView {
                    Label("No songs yet", systemImage: "music.note.list")
                } description: {
                    Text("No songs yet. Play a song out loud and record it, or import a file.")
                        .accessibilityIdentifier("music.empty")
                } actions: {
                    buttons
                }
            } else {
                List {
                    Section { buttons }
                    if model.isBusy && !recording { MusicProgress(state: model.state) }
                    if let error {
                        Text(error).foregroundStyle(.red).accessibilityIdentifier("music.error")
                    }
                    ForEach(songs) { song in
                        NavigationLink {
                            SongDetailView(song: song, model: model)
                        } label: {
                            SongRow(song: song, here: model.files.exists(song.audioFileName))
                        }
                        .accessibilityIdentifier("music.row")
                        // Change a song's style without opening it, so an old tag can be corrected (DG-106).
                        .contextMenu {
                            Menu("Change style", systemImage: "music.note") {
                                SongStyleItems(current: song.style) { changeStyle(of: song, to: $0) }
                            }
                            .accessibilityIdentifier("music.rowStyle")
                        }
                        // Only the device holding the recording deletes it (see MusicLibrary.canDelete).
                        .deleteDisabled(!MusicLibrary.canDelete(song, files: model.files))
                    }
                    .onDelete { offsets in offsets.map { songs[$0] }.forEach(delete) }
                }
            }
        }
        .sheet(isPresented: $recording) {
            SongRecordView(model: model, style: MusicLibrary.newSongStyle(settings))
                .interactiveDismissDisabled(model.isRecording || model.isBusy)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
            switch result {
            case .success(let url):
                Task {
                    error = nil
                    await model.importFile(url, style: MusicLibrary.newSongStyle(settings), context: context)
                    if case .failed(let why) = model.state { error = why }
                    model.reset()
                }
            case .failure(let e):
                error = e.localizedDescription
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        Button {
            error = nil
            model.reset()
            recording = true
        } label: {
            Label("Record a song", systemImage: "mic.circle")
        }
        .disabled(model.isBusy)
        .accessibilityIdentifier("music.record")
        Button {
            importing = true
        } label: {
            Label("Import a file", systemImage: "square.and.arrow.down")
        }
        .disabled(model.isBusy)
        .accessibilityIdentifier("music.import")
    }

    private func changeStyle(of song: SavedSong, to style: Style) {
        guard style != song.style else { return }
        error = nil
        Task {
            do {
                try await MusicLibrary.setStyle(style, of: song, files: model.files, context: context)
            } catch {
                self.error = "The beat could not be found again: \(error.localizedDescription)"
            }
        }
    }

    private func delete(_ song: SavedSong) {
        do {
            try MusicLibrary.delete(song, files: model.files, context: context)
        } catch {
            self.error = "Could not delete: \(error.localizedDescription)"
        }
    }
}

struct MusicProgress: View {
    let state: SongRecordingModel.State

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(state == .naming ? "Naming the song" : "Finding the beat")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(state == .naming ? "Naming the song" : "Finding the beat")
        .accessibilityIdentifier("music.progress")
    }
}

private struct SongRow: View {
    let song: SavedSong
    let here: Bool

    var body: some View {
        HStack(spacing: 12) {
            SongArtwork(url: song.artworkURL, size: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(song.title).font(.headline)
                HStack {
                    if !song.artist.isEmpty { Text(song.artist) }
                    Text(song.bpm > 0 ? "\(Int(song.bpm.rounded())) BPM" : "Beat not found")
                    Text(Duration.seconds(song.durationSeconds), format: .time(pattern: .minuteSecond))
                    if !here { Text("On another device") }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shazam's artwork, or a music note when there is none.
struct SongArtwork: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size / 8))
    }

    private var placeholder: some View {
        Image(systemName: "music.note")
            .font(.system(size: size * 0.45))
            .frame(width: size, height: size)
            .background(.quaternary)
    }
}
