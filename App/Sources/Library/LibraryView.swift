import AVKit
import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI
#if canImport(UIKit)
import Photos
#endif

/// The Library tab: practice videos or saved songs, picked at the top.
struct LibraryView: View {
    enum Kind: String, CaseIterable { case videos = "Videos", songs = "Songs" }
    @State private var kind: Kind = .videos

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Show", selection: $kind) {
                    ForEach(Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .accessibilityIdentifier("library.kind")
                switch kind {
                case .videos: VideoLibraryView()
                case .songs: MusicLibraryView()
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Library")
        }
    }
}

/// Saved practice videos, newest first, with play, share, save to Photos and delete.
struct VideoLibraryView: View {
    @Query(sort: \SavedSession.createdAt, order: .reverse) private var sessions: [SavedSession]
    @Environment(\.modelContext) private var context
    @State private var error: String?
    private let files = RecordingFiles.forLaunch(uiTesting: LaunchOptions.current.isUITesting)

    var body: some View {
        Group {
                if sessions.isEmpty {
                    ContentUnavailableView("No videos yet", systemImage: "film",
                                           description: Text("Record a practice from the Practice tab."))
                } else {
                    List {
                        ForEach(sessions) { session in
                            NavigationLink {
                                SessionPlayerView(session: session, files: files) { delete(session) }
                            } label: {
                                SessionRow(session: session, here: files.exists(session.videoFileName))
                            }
                            .accessibilityIdentifier("library.row")
                        }
                        .onDelete { offsets in offsets.map { sessions[$0] }.forEach(delete) }
                    }
                }
            }
            .alert("Could not delete", isPresented: .constant(error != nil)) {
                Button("OK") { error = nil }
            } message: {
                Text(error ?? "")
            }
    }

    private func delete(_ session: SavedSession) {
        do {
            try SessionLibrary.delete(session, files: files, context: context)
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct SessionRow: View {
    let session: SavedSession
    let here: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.style.rawValue.capitalized).font(.headline)
            HStack {
                Text(session.createdAt, format: .dateTime.day().month().hour().minute())
                Text(Duration.seconds(session.durationSeconds), format: .time(pattern: .minuteSecond))
                if !here { Text("On another device") }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

struct SessionPlayerView: View {
    let session: SavedSession
    let files: RecordingFiles
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?
    @State private var photosMessage: String?

    /// The recording's player, silent in test runs like the rest of the app's sound.
    static func player(for url: URL, muted: Bool = TestAudio.muted) -> AVPlayer {
        let player = AVPlayer(url: url)
        player.isMuted = muted
        return player
    }

    var body: some View {
        let url = files.url(for: session.videoFileName)
        VStack(spacing: 16) {
            if files.exists(session.videoFileName) {
                VideoPlayer(player: player)
                    .aspectRatio(9 / 16, contentMode: .fit)
                    .accessibilityIdentifier("library.player")
                    .onAppear { player = Self.player(for: url) }
                    .onDisappear { player?.pause() }
                HStack {
                    ShareLink(item: url) { Label("Share", systemImage: "square.and.arrow.up") }
                        .accessibilityIdentifier("library.share")
                    #if canImport(UIKit)
                    Button {
                        Task { photosMessage = await PhotosSaver.save(url) }
                    } label: {
                        Label("Save to Photos", systemImage: "photo.on.rectangle")
                    }
                    .accessibilityIdentifier("library.saveToPhotos")
                    #endif
                }
                .buttonStyle(.bordered)
                if let photosMessage { Text(photosMessage).font(.callout).accessibilityIdentifier("library.photosMessage") }
            } else {
                ContentUnavailableView("Video on another device", systemImage: "icloud.slash",
                                       description: Text("Videos stay on the device that recorded them."))
            }
            Spacer()
        }
        .padding()
        .navigationTitle(session.style.rawValue.capitalized)
        .toolbar {
            Button("Delete", systemImage: "trash", role: .destructive) {
                onDelete()
                dismiss()
            }
            .accessibilityIdentifier("library.delete")
        }
    }
}

#if canImport(UIKit)
/// Adds a video to Photos with add-only access, which never lets the app read the library.
enum PhotosSaver {
    @MainActor
    static func save(_ url: URL) async -> String {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            return "Photos access is off. Turn it on in Settings to save videos there."
        }
        do {
            try await addVideo(url)
            return "Saved to Photos."
        } catch {
            return "Could not save to Photos: \(error.localizedDescription)"
        }
    }

    /// Photos runs the change block on its own queue, so the block must not be main actor isolated
    /// (Swift 6 would stop the app when Photos calls it). Built here, outside the main actor.
    nonisolated static func addVideo(_ url: URL) async throws {
        try await PHPhotoLibrary.shared().performChanges(changeBlock(for: url))
    }

    nonisolated static func changeBlock(for url: URL) -> @Sendable () -> Void {
        { _ = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url) }
    }
}
#endif
