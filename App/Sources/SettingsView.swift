import SwiftUI
import DanceGuruKit
import DanceGuruStore

struct SettingsView: View {
    @Bindable var settings: UserSettings
    @State private var versionTaps = 0
    @State private var showAnnotate = false
    @AppStorage(Outfit.dressKey) private var dress = Outfit.standard.dress
    @AppStorage(Outfit.shoesKey) private var shoes = Outfit.standard.shoes

    /// Tapping the version this many times opens the hidden annotate tool.
    static let annotateTaps = 7

    private var role: Binding<Role> {
        Binding(get: { settings.role ?? .leader }, set: { settings.role = $0 })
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
                    Picker("Level", selection: $settings.level) {
                        Text("Beginner").tag(Level.beginner)
                        Text("Intermediate").tag(Level.intermediate)
                    }
                    .accessibilityIdentifier("settings.level")
                    Picker("Style", selection: $settings.style) {
                        Text("Tango").tag(Style.tango)
                        Text("Milonga").tag(Style.milonga)
                        Text("Vals").tag(Style.vals)
                    }
                    .accessibilityIdentifier("settings.style")
                    Picker("Figures", selection: $settings.humanFigures) {
                        Text("Human").tag(true)
                        Text("Mannequin").tag(false)
                    }
                    .accessibilityIdentifier("settings.figures")
                }
                Section {
                    Picker("Dress", selection: $dress) {
                        ForEach(Dress.allCases) { Text($0.title).tag($0) }
                    }
                    .accessibilityIdentifier("settings.dress")
                    Picker("Shoes", selection: $shoes) {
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
