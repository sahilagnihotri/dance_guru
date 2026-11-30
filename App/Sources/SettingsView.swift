import SwiftUI
import DanceGuruKit
import DanceGuruStore

struct SettingsView: View {
    @Bindable var settings: UserSettings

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
                    Picker("Style", selection: $settings.style) {
                        Text("Tango").tag(Style.tango)
                        Text("Milonga").tag(Style.milonga)
                        Text("Vals").tag(Style.vals)
                    }
                }
                Section("Counting aids") {
                    Toggle("Spoken count", isOn: $settings.spokenCount)
                    Toggle("Haptic on strong beats", isOn: $settings.haptics)
                }
                Section {
                    LabeledContent("Version", value: Bundle.main.versionLabel)
                } footer: {
                    Text("Progress syncs through your private iCloud. Videos stay on this phone.")
                }
            }
            .navigationTitle("Settings")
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
