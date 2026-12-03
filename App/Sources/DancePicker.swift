import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// What the dance header offers. Plain data built from `Dance.allCases`, `Dance.styles` and the step library,
/// so a new dance, style or level shows up here with no change to the app.
enum DanceChoice {
    /// The dances to choose from, in picker order.
    static func dances(_ all: [Dance] = Dance.allCases) -> [Dance] { all }

    /// A row with a single option is no choice, so it hides.
    static func shows<T>(_ options: [T]) -> Bool { options.count > 1 }

    /// The styles of `dance`, in picker order.
    static func styles(of dance: Dance) -> [Style] { dance.styles }

    /// The levels that have at least one figure of `style`, easiest first. Lessons do not count: Practice
    /// builds its sequence from figures, so a level with only lessons has nothing to practise.
    static func levels(for style: Style, in library: [Step] = StepCatalog.library) -> [Level] {
        Level.allCases.filter { level in
            library.contains { !$0.isLesson && $0.style == style && $0.level == level }
        }
    }

    /// The level to show for a stored `level`: itself when offered, else the hardest offered level below it,
    /// else the easiest offered one. Nil when nothing is offered.
    static func level(_ level: Level, offered: [Level]) -> Level? {
        if offered.contains(level) { return level }
        return offered.last { $0 < level } ?? offered.first
    }

    /// The style after the dancer picks `dance`: the current style when it already belongs to that dance,
    /// otherwise the dance's first style.
    static func style(afterChoosing dance: Dance, current: Style) -> Style {
        style(afterChoosing: dance, current: current, danceOf: \.dance, stylesOf: \.styles) ?? current
    }

    /// The rule behind `style(afterChoosing:current:)`, generic so it can be tested before a second dance
    /// exists. Nil when the chosen dance has no styles.
    static func style<D: Equatable, S>(afterChoosing dance: D, current: S,
                                       danceOf: (S) -> D, stylesOf: (D) -> [S]) -> S? {
        danceOf(current) == dance ? current : stylesOf(dance).first
    }
}

/// The header at the top of Learn and Practice: which dance, which style and, on Practice, which level.
/// Bound to `UserSettings`, so the choice is remembered and both screens agree.
struct DancePicker: View {
    @Bindable var settings: UserSettings
    /// The prefix of each control's accessibility id: "steplist" gives "steplist.style".
    let idPrefix: String
    /// Practice builds its sequence from the level; Learn lists every level, so it has no level row.
    var showsLevel = false
    var library: [Step] = StepCatalog.library

    private var dances: [Dance] { DanceChoice.dances() }
    private var styles: [Style] { DanceChoice.styles(of: settings.style.dance) }
    private var levels: [Level] { DanceChoice.levels(for: settings.style, in: library) }

    var body: some View {
        // One row where it fits; on a narrow phone with every row shown, it wraps to two.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: settings.style, initial: true) { clampLevel() }
    }

    @ViewBuilder private var chips: some View {
        if DanceChoice.shows(dances) {
            chip("Dance", value: settings.style.dance.displayName, id: "dance",
                 selection: Binding(get: { settings.style.dance },
                                    set: { settings.style = DanceChoice.style(afterChoosing: $0, current: settings.style) }),
                 options: dances, name: \.displayName)
        }
        if DanceChoice.shows(styles) {
            chip("Style", value: settings.style.displayName, id: "style",
                 selection: $settings.style, options: styles, name: \.displayName)
        }
        if showsLevel, DanceChoice.shows(levels) {
            let shown = DanceChoice.level(settings.level, offered: levels) ?? settings.level
            chip("Level", value: shown.displayName, id: "level",
                 selection: Binding(get: { shown }, set: { settings.level = $0 }),
                 options: levels, name: \.displayName)
        }
    }

    /// A level the new style has no figures for would leave the Level menu with nothing ticked.
    private func clampLevel() {
        guard showsLevel, let level = DanceChoice.level(settings.level, offered: levels),
              level != settings.level else { return }
        settings.level = level
    }

    /// A compact capsule that opens a menu of the options: "Style  Milonga".
    private func chip<T: Hashable>(_ title: String, value: String, id: String, selection: Binding<T>,
                                   options: [T], name: @escaping (T) -> String) -> some View {
        Menu {
            Picker(title, selection: selection) {
                ForEach(options, id: \.self) { Text(name($0)).tag($0) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(title).foregroundStyle(.secondary)
                Text(value).fontWeight(.semibold).foregroundStyle(.primary)
                Image(systemName: "chevron.up.chevron.down").font(.caption2).foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.fill.tertiary, in: Capsule())
            .contentShape(Capsule())
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier("\(idPrefix).\(id)")
    }
}
