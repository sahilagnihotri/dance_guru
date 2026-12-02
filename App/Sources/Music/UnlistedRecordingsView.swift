import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI

/// Settings row text and the screen behind it: recordings on this device that the library does not list.
struct UnlistedRecordingsView: View {
    let settings: UserSettings
    @Query private var songs: [SavedSong]
    @Environment(\.modelContext) private var context
    @State private var model = MusicFactory.recordingModel(uiTesting: LaunchOptions.current.isUITesting)
    @State private var deleting: UnlistedRecording?
    @State private var working: String?
    @State private var message: String?

    private var files: SongFiles { model.files }
    private var items: [UnlistedRecording] { UnlistedRecordings.find(files: files, songs: songs) }

    var body: some View {
        let found = items
        List {
            if found.isEmpty {
                Text("Every recording on this device is in your library.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("unlisted.none")
            }
            ForEach(found) { item in
                VStack(alignment: .leading, spacing: 8) {
                    Text(Self.label(item)).font(.body)
                    Text(Self.detail(item)).font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("Add back to library") { addBack(item) }
                            .disabled(working != nil)
                            .accessibilityIdentifier("unlisted.add")
                        Spacer()
                        Button("Delete", role: .destructive) { deleting = item }
                            .disabled(working != nil)
                            .accessibilityIdentifier("unlisted.delete")
                    }
                    .buttonStyle(.borderless)
                    if working == item.name { ProgressView() }
                }
                .padding(.vertical, 4)
                .accessibilityIdentifier("unlisted.row")
            }
            if let message { Text(message).accessibilityIdentifier("unlisted.message") }
            Section {} footer: {
                Text("These recordings are on this phone but no song in your library points to them, for instance after the song was removed on another device. After restoring a phone they can appear here for a while before your library has finished syncing, so nothing is deleted for you. Wait for your library to sync before deleting.")
            }
        }
        .navigationTitle("Recordings not in the library")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this recording?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { item in
            Button("Delete recording", role: .destructive) { delete(item) }
                .accessibilityIdentifier("unlisted.confirmDelete")
        } message: { item in
            Text("\(Self.label(item)) is deleted from this phone. It cannot be made again.")
        }
    }

    private func addBack(_ item: UnlistedRecording) {
        message = nil
        working = item.name
        Task {
            do {
                let song = try UnlistedRecordings.addBack(item, style: settings.style, files: files, context: context)
                await model.analyseAndName(song, context: context)
                message = "Added \(song.title) back to your library."
                model.reset()
            } catch {
                message = error.localizedDescription
            }
            working = nil
        }
    }

    private func delete(_ item: UnlistedRecording) {
        do {
            try UnlistedRecordings.delete(item, files: files, context: context)
            message = "The recording was deleted."
        } catch {
            message = error.localizedDescription
        }
    }

    static func label(_ item: UnlistedRecording) -> String {
        let date = item.created == .distantPast ? "unknown date" : item.created.formatted(date: .abbreviated, time: .shortened)
        return "Recording from \(date)"
    }

    static func detail(_ item: UnlistedRecording) -> String {
        let s = Int(item.duration.rounded())
        let size = ByteCountFormatter.string(fromByteCount: item.bytes, countStyle: .file)
        return "\(s / 60):" + String(format: "%02d", s % 60) + ", \(size), \(item.name)"
    }
}

/// The Settings row that opens the list, with how many there are.
struct UnlistedRecordingsRow: View {
    let settings: UserSettings
    @Query private var songs: [SavedSong]

    var body: some View {
        let count = UnlistedRecordings.find(files: MusicFactory.files(uiTesting: LaunchOptions.current.isUITesting), songs: songs).count
        NavigationLink {
            UnlistedRecordingsView(settings: settings)
        } label: {
            LabeledContent("Recordings not in the library", value: count == 0 ? "None" : "\(count)")
        }
        .accessibilityIdentifier("settings.unlisted")
    }
}
