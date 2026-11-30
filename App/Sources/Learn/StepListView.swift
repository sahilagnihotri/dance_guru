import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// The bundled steps. Kept off the main actor: it is plain data, and View types are main-actor isolated.
enum StepCatalog {
    static let library: [Step] = (try? StepLibrary.loadBundled()) ?? []

    static func steps(style: Style, level: Level, in library: [Step] = library) -> [Step] {
        library.filter { $0.style == style && $0.level <= level }
            .sorted { ($0.level, $0.name) < ($1.level, $1.name) }
    }
}

/// The steps for the chosen style, up to the chosen level, each opening the couple preview.
struct StepListView: View {
    @Bindable var settings: UserSettings

    var body: some View {
        NavigationStack {
            let steps = StepCatalog.steps(style: settings.style, level: settings.level)
            List(steps) { step in
                NavigationLink {
                    CouplePreview(step: step, me: settings.role ?? .leader)
                } label: {
                    VStack(alignment: .leading) {
                        Text(step.name)
                        Text("\(Int(step.durationCounts)) counts").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("step.\(step.id)")
            }
            .overlay {
                if steps.isEmpty {
                    ContentUnavailableView("No steps yet", systemImage: "figure.dance",
                                           description: Text("Pick another style or level in Settings."))
                }
            }
            .navigationTitle("Learn")
        }
    }
}
