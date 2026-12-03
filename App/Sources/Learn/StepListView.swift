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

    /// Every figure of `style`, one group per level, easiest level first and each group by name. Learn lists
    /// them all whatever level Settings has, so a dancer can see and try the harder figures; the level only
    /// decides what Practice puts into a sequence. Levels with no figure are left out.
    static func sections(style: Style, in library: [Step] = library) -> [(level: Level, steps: [Step])] {
        Level.allCases.compactMap { level in
            let steps = library.filter { !$0.isLesson && $0.style == style && $0.level == level }
                .sorted { $0.name < $1.name }
            return steps.isEmpty ? nil : (level, steps)
        }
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

/// Every step of the chosen style, grouped by level, each opening the Learn screen.
struct StepListView: View {
    @Bindable var settings: UserSettings

    /// "1 count", "4 counts".
    nonisolated static func countsLabel(_ counts: Double) -> String {
        let n = Int(counts)
        return n == 1 ? "1 count" : "\(n) counts"
    }

    /// "Beginner steps", "Intermediate steps".
    nonisolated static func sectionTitle(_ level: Level) -> String {
        switch level {
        case .beginner: "Beginner steps"
        case .intermediate: "Intermediate steps"
        case .advanced: "Advanced steps"
        }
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
            let sections = StepCatalog.sections(style: settings.style)
            let lessons = StepCatalog.lessons()
            List {
                Section {
                    Picker("Style", selection: $settings.style) {
                        Text("Tango").tag(Style.tango)
                        Text("Milonga").tag(Style.milonga)
                        Text("Vals").tag(Style.vals)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("steplist.style")
                }
                if !lessons.isEmpty {
                    Section {
                        ForEach(lessons) { row($0) }
                    } header: {
                        Text("Technique").accessibilityIdentifier("steplist.lessons")
                    }
                }
                ForEach(sections, id: \.level) { section in
                    Section {
                        ForEach(section.steps) { row($0) }
                    } header: {
                        Text(Self.sectionTitle(section.level))
                            .accessibilityIdentifier("steplist.steps.\(section.level.rawValue)")
                    }
                }
            }
            .overlay {
                if Self.showsEmptyState(steps: sections.count, lessons: lessons.count) {
                    ContentUnavailableView("No steps yet", systemImage: "figure.dance",
                                           description: Text("Pick another style."))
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
