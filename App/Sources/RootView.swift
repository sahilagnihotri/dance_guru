import SwiftData
import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// Asks for the role on first launch, then shows the tabs.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \UserSettings.createdAt) private var allSettings: [UserSettings]
    @Query private var songs: [SavedSong]
    /// Where an outfit chosen before DG-75 was kept. Tests pass a defaults suite of their own.
    var legacyDefaults: UserDefaults = .standard

    var body: some View {
        Group {
            if let settings = allSettings.first {
                if settings.role == nil {
                    RoleChoiceView(settings: settings)
                } else {
                    MainTabs(settings: settings)
                }
            } else {
                ProgressView()
            }
        }
        .task {
            if allSettings.isEmpty { _ = try? SettingsStore.current(in: context) }
        }
        // A follower outfit chosen before it moved into the synced settings is carried over once (DG-75),
        // here and only here, before any screen reads it.
        .task(id: allSettings.first?.persistentModelID) {
            if let settings = allSettings.first { Outfit.migrate(from: legacyDefaults, into: settings) }
        }
        // One record per recording file (DG-54, DG-128). A record iCloud delivers late for a file that was
        // added back is merged here, whichever screen is open, not only while Settings is.
        .task(id: songs.map(\.audioFileName)) { _ = try? SongStore.mergeDuplicates(in: context) }
    }
}

struct RoleChoiceView: View {
    @Bindable var settings: UserSettings

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Dance Guru").font(.largeTitle.bold())
            Text("Which role do you dance? You can change it later in Settings.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(spacing: 12) {
                roleButton(.leader, title: "I lead")
                roleButton(.follower, title: "I follow")
            }
            Spacer()
        }
        .padding(32)
    }

    private func roleButton(_ role: Role, title: String) -> some View {
        Button {
            settings.role = role
        } label: {
            Text(title).font(.title3.weight(.semibold)).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .accessibilityIdentifier("role.\(role.rawValue)")
    }
}

/// The tab shown, and a song another screen asked the Practice tab to play.
@MainActor
@Observable
final class AppNavigation {
    enum TabID: Hashable { case learn, practice, library, settings }
    var tab: TabID = .learn
    /// Set by a song's Practise button; the Practice tab plays it and clears it.
    var practiseSong: UUID?
    /// Set by "Practise by listening" on an Apple Music song; the Practice tab starts Listen to music and
    /// clears it.
    var listenRequested = false

    func practise(_ song: UUID) {
        practiseSong = song
        tab = .practice
    }

    /// Opens the Practice tab and asks it to start Listen to music straight away.
    func listenToMusic() {
        listenRequested = true
        tab = .practice
    }

    /// Reads and clears the listen request: true once per request.
    func takeListenRequest() -> Bool {
        defer { listenRequested = false }
        return listenRequested
    }
}

struct MainTabs: View {
    @Bindable var settings: UserSettings
    @State private var navigation = AppNavigation()

    var body: some View {
        TabView(selection: $navigation.tab) {
            Tab("Learn", systemImage: "figure.dance", value: AppNavigation.TabID.learn) {
                StepListView(settings: settings)
            }
            Tab("Practice", systemImage: "metronome", value: AppNavigation.TabID.practice) {
                PracticeView(settings: settings)
            }
            Tab("Library", systemImage: "books.vertical", value: AppNavigation.TabID.library) {
                LibraryView()
            }
            Tab("Settings", systemImage: "gearshape", value: AppNavigation.TabID.settings) {
                SettingsView(settings: settings)
            }
        }
        .environment(navigation)
        .environment(\.humanFigures, settings.humanFigures)
    }
}

struct ComingSoon: View {
    let title: String
    let detail: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView(title, systemImage: "hourglass", description: Text(detail))
                .navigationTitle(title)
        }
    }
}
