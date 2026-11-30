import SwiftData
import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// Asks for the role on first launch, then shows the tabs.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \UserSettings.createdAt) private var allSettings: [UserSettings]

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

struct MainTabs: View {
    @Bindable var settings: UserSettings

    var body: some View {
        TabView {
            Tab("Learn", systemImage: "figure.dance") {
                ComingSoon(title: "Learn", detail: "Step figures arrive in the next build.")
            }
            Tab("Practice", systemImage: "metronome") {
                ComingSoon(title: "Practice", detail: "Listening to music arrives in a later build.")
            }
            Tab("Library", systemImage: "film.stack") {
                ComingSoon(title: "Library", detail: "Saved practice videos will appear here.")
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsView(settings: settings)
            }
        }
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
