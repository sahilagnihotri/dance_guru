import DanceGuruKit
import DanceGuruStore
import SwiftData
import SwiftUI

/// Settings row text and the screen behind it: recordings on this device that the library does not list.
struct UnlistedRecordingsView: View {
    let settings: UserSettings
    /// Told after a delete or an add back, so the Settings row count is right on the way back.
    var changed: () -> Void = {}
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
                // A container keeps the buttons' own ids (unlisted.add, unlisted.delete) reachable; an id
                // on the plain stack would be taken by its children and hide theirs.
                .accessibilityElement(children: .contain)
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
            changed()
        }
    }

    private func delete(_ item: UnlistedRecording) {
        do {
            try UnlistedRecordings.delete(item, files: files, context: context)
            message = "The recording was deleted."
        } catch {
            message = error.localizedDescription
        }
        changed()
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

/// How many recordings in a folder no library record points to. A directory listing cannot be observed,
/// so the count is held here and taken again when asked: when the row appears, when the library changes,
/// and when the list reports a delete or an add back. The row holds it in state, and a test can hold the
/// same object and ask for a recount as the list does.
@MainActor
@Observable
final class UnlistedCount {
    let files: SongFiles
    private(set) var count = 0
    /// The library as last seen by the row, so a recount asked for by the list uses it.
    private var songs: [SavedSong] = []

    init(files: SongFiles) { self.files = files }

    /// The row's value: "None" or the number.
    var label: String { count == 0 ? "None" : "\(count)" }

    func recount(songs: [SavedSong]) {
        self.songs = songs
        recount()
    }

    func recount() { count = Self.count(files: files, songs: songs) }

    static func count(files: SongFiles, songs: [SavedSong]) -> Int {
        UnlistedRecordings.find(files: files, songs: songs).count
    }
}

/// The Settings row that opens the list, with how many there are. The count lives in an `UnlistedCount`
/// held in state, because SwiftUI cannot see a file appear or go.
struct UnlistedRecordingsRow: View {
    let settings: UserSettings
    @Query private var songs: [SavedSong]
    @State private var counter: UnlistedCount

    /// `files` is the folder counted, the app's own by default. A test passes `counter` to hold the count
    /// it reads and to ask for a recount as the list does.
    init(settings: UserSettings, files: SongFiles = MusicFactory.files(uiTesting: LaunchOptions.current.isUITesting),
         counter: UnlistedCount? = nil) {
        self.settings = settings
        _counter = State(initialValue: counter ?? UnlistedCount(files: files))
    }

    var body: some View {
        NavigationLink {
            UnlistedRecordingsView(settings: settings, changed: { counter.recount() })
        } label: {
            LabeledContent("Recordings not in the library", value: counter.label)
        }
        .accessibilityIdentifier("settings.unlisted")
        .onAppear { counter.recount(songs: songs) }
        .onChange(of: songs.map(\.audioFileName)) { counter.recount(songs: songs) }
    }
}
