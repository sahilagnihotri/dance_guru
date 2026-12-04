import SwiftData
import SwiftUI
import DanceGuruKit
import DanceGuruStore

struct SettingsView: View {
    @Bindable var settings: UserSettings
    @State private var versionTaps = 0
    @State private var showAnnotate = false
    @Query private var songs: [SavedSong]
    @Environment(\.modelContext) private var context
    /// Where an outfit chosen before DG-75 was kept. Tests pass a defaults suite of their own.
    var legacyDefaults: UserDefaults = .standard

    /// Tapping the version this many times opens the hidden annotate tool.
    static let annotateTaps = 7

    private var role: Binding<Role> {
        Binding(get: { settings.role ?? .leader }, set: { settings.role = $0 })
    }

    /// The follower outfit, kept in the synced settings (DG-75).
    private var outfit: Binding<Outfit> {
        Binding(get: { Outfit(settings: settings) }, set: { $0.save(to: settings) })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Dancing") {
                    Picker("Role", selection: role) {
                        Text("Leader").tag(Role.leader)
                        Text("Follower").tag(Role.follower)
                    }
                    .accessibilityIdentifier("settings.role")
                    Picker("Figures", selection: $settings.humanFigures) {
                        Text("Human").tag(true)
                        Text("Mannequin").tag(false)
                    }
                    .accessibilityIdentifier("settings.figures")
                }
                Section {
                    Picker("Dress", selection: outfit.dress) {
                        ForEach(Dress.allCases) { Text($0.title).tag($0) }
                    }
                    .accessibilityIdentifier("settings.dress")
                    Picker("Shoes", selection: outfit.shoes) {
                        ForEach(Shoes.allCases) { Text($0.title).tag($0) }
                    }
                    .accessibilityIdentifier("settings.shoes")
                } header: {
                    Text("Follower outfit")
                } footer: {
                    Text("What the human follower wears on the Learn and Practice stages.")
                }
                Section("Counting aids") {
                    Toggle("Spoken count", isOn: $settings.spokenCount)
                    Toggle("Haptic on strong beats", isOn: $settings.haptics)
                }
                Section {
                    UnlistedRecordingsRow(settings: settings)
                } header: {
                    Text("Music")
                }
                Section {
                    LabeledContent("Version", value: Bundle.main.versionLabel)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            versionTaps += 1
                            if versionTaps >= Self.annotateTaps {
                                versionTaps = 0
                                showAnnotate = true
                            }
                        }
                        .accessibilityIdentifier("settings.version")
                } footer: {
                    Text("Progress syncs through your private iCloud. Videos stay on this phone.")
                }
            }
            .navigationTitle("Settings")
            // A choice made before the outfit moved into the synced settings is carried over once.
            .onAppear { Outfit.migrate(from: legacyDefaults, into: settings) }
            // A recording added back here can later meet its old record from iCloud: one record per file (DG-54).
            .task(id: songs.map(\.audioFileName)) { _ = try? SongStore.mergeDuplicates(in: context) }
            .navigationDestination(isPresented: $showAnnotate) { AnnotateView() }
        }
    }
}

extension Bundle {
    var versionLabel: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}
