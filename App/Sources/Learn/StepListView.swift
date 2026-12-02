import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// The bundled steps. Kept off the main actor: it is plain data, and View types are main-actor isolated.
enum StepCatalog {
    static let library: [Step] = (try? StepLibrary.loadBundled()) ?? []

    /// The figures for `style` up to `level`, easiest first. Lessons are listed separately.
    static func steps(style: Style, level: Level, in library: [Step] = library) -> [Step] {
        library.filter { !$0.isLesson && $0.style == style && $0.level <= level }
            .sorted { ($0.level, $0.name) < ($1.level, $1.name) }
    }

    /// The order lessons are taught in: the embraces, close first, then the walks, tango first.
    static let lessonOrder = ["tango.lesson.embrace.close", "tango.lesson.embrace.open", "tango.lesson.embrace.v",
                              "tango.lesson.walk", "milonga.lesson.walk", "vals.lesson.walk"]

    /// Every lesson, whatever the style and level, since the embrace and the walk are the same in all three
    /// styles and a beginner needs them first. In teaching order; any lesson not in that order comes last by name.
    static func lessons(in library: [Step] = library) -> [Step] {
        func rank(_ s: Step) -> Int { lessonOrder.firstIndex(of: s.id) ?? lessonOrder.count }
        return library.filter(\.isLesson).sorted { (rank($0), $0.name) < (rank($1), $1.name) }
    }
}

/// The steps for the chosen style, up to the chosen level, each opening the Learn screen.
struct StepListView: View {
    @Bindable var settings: UserSettings

    /// "1 count", "4 counts".
    nonisolated static func countsLabel(_ counts: Double) -> String {
        let n = Int(counts)
        return n == 1 ? "1 count" : "\(n) counts"
    }

    /// "Lesson, 5 counts" for a lesson, "4 counts" for a figure.
    nonisolated static func subtitle(_ step: Step) -> String {
        step.isLesson ? "Lesson, \(countsLabel(step.durationCounts))" : countsLabel(step.durationCounts)
    }

    /// The "No steps yet" overlay covers the whole list, so it shows only when there is nothing to list: a style
    /// with lessons but no figures still has its Technique section to show.
    nonisolated static func showsEmptyState(steps: Int, lessons: Int) -> Bool { steps == 0 && lessons == 0 }

    var body: some View {
        NavigationStack {
            let steps = StepCatalog.steps(style: settings.style, level: settings.level)
            let lessons = StepCatalog.lessons()
            List {
                if !lessons.isEmpty {
                    Section {
                        ForEach(lessons) { row($0) }
                    } header: {
                        Text("Technique").accessibilityIdentifier("steplist.lessons")
                    }
                }
                Section {
                    ForEach(steps) { row($0) }
                } header: {
                    Text("Steps").accessibilityIdentifier("steplist.steps")
                }
            }
            .overlay {
                if Self.showsEmptyState(steps: steps.count, lessons: lessons.count) {
                    ContentUnavailableView("No steps yet", systemImage: "figure.dance",
                                           description: Text("Pick another style or level in Settings."))
                }
            }
            .navigationTitle("Learn")
        }
    }

    private func row(_ step: Step) -> some View {
        NavigationLink {
            LearnView(step: step, role: settings.role ?? .leader)
        } label: {
            VStack(alignment: .leading) {
                Text(step.name)
                Text(Self.subtitle(step)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("step.\(step.id)")
    }
}
