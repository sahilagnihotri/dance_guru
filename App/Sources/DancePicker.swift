import SwiftUI
import DanceGuruKit
import DanceGuruStore

/// What the dance menu offers. Plain data built from `Dance.allCases`, `Dance.styles` and the step library,
/// so a new dance, style or level shows up with no change to the app.
enum DanceChoice {
    /// Every style grouped by its dance, in picker order. A dance with no styles has no section.
    static func sections(_ dances: [Dance] = Dance.allCases) -> [(dance: Dance, styles: [Style])] {
        dances.compactMap { dance in dance.styles.isEmpty ? nil : (dance, dance.styles) }
    }

    /// "Argentine tango: Milonga", or on a narrow screen the style's own name, "Milonga" or
    /// "Ballroom tango", so the two tangos still read differently.
    static func title(_ style: Style, compact: Bool) -> String {
        compact ? name(style) : "\(style.dance.displayName): \(style.displayName)"
    }

    /// The accessibility id of a style's menu item, unique across dances: "style.ballroom.tango".
    static func itemID(_ style: Style) -> String { "style.\(style.rawValue)" }

    /// The style on its own, for song and session tags: "Milonga", or "Ballroom tango" where the style's
    /// name alone would match a style of another dance. Argentine tango styles keep their short names.
    static func name(_ style: Style) -> String {
        style.dance == .tango ? style.displayName : "\(style.dance.displayName) \(style.displayName.lowercased())"
    }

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
}

/// The navigation bar control on Learn and Practice: one menu of every style grouped by dance and, on
/// Practice, a level menu beside it. Bound to `UserSettings`, so the choice is remembered and both screens
/// agree. The dance follows from the style.
struct DancePicker: View {
    @Bindable var settings: UserSettings
    /// The prefix of each menu's accessibility id: "steplist" gives "steplist.style".
    let idPrefix: String
    /// Practice builds its sequence from the level; Learn lists every level, so it has no level menu.
    var showsLevel = false
    var library: [Step] = StepCatalog.library
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var levels: [Level] { DanceChoice.levels(for: settings.style, in: library) }

    var body: some View {
        HStack(spacing: 8) {
            styleMenu
            if showsLevel { levelMenu }
        }
        .onChange(of: settings.style, initial: true) { clampLevel() }
    }

    private var styleMenu: some View {
        Menu {
            // Buttons, not a Picker, so each item can carry its own accessibility id. The system menu does not
            // expose that id to UI tests on iOS 26, so they pick by label and section order instead (DG-66).
            ForEach(DanceChoice.sections(), id: \.dance) { section in
                Section(section.dance.displayName) {
                    ForEach(section.styles, id: \.self) { style in
                        Button {
                            settings.style = style
                        } label: {
                            if style == settings.style {
                                Label(style.displayName, systemImage: "checkmark")
                            } else {
                                Text(style.displayName)
                            }
                        }
                        .accessibilityIdentifier(DanceChoice.itemID(style))
                    }
                }
            }
        } label: {
            menuLabel(DanceChoice.title(settings.style, compact: sizeClass != .regular))
        }
        .accessibilityLabel("Style")
        .accessibilityValue(DanceChoice.title(settings.style, compact: false))
        .accessibilityIdentifier("\(idPrefix).style")
    }

    private var levelMenu: some View {
        let shown = DanceChoice.level(settings.level, offered: levels) ?? settings.level
        return Menu {
            Picker("Level", selection: Binding(get: { shown }, set: { settings.level = $0 })) {
                ForEach(levels, id: \.self) { Text($0.displayName).tag($0) }
            }
        } label: {
            menuLabel(shown.displayName)
        }
        .accessibilityLabel("Level")
        .accessibilityValue(shown.displayName)
        .accessibilityIdentifier("\(idPrefix).level")
    }

    private func menuLabel(_ text: String) -> some View {
        HStack(spacing: 4) {
            Text(text).lineLimit(1)
            Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
        }
    }

    /// A level the new style has no figures for would leave the Level menu with nothing ticked.
    private func clampLevel() {
        guard showsLevel, let level = DanceChoice.level(settings.level, offered: levels),
              level != settings.level else { return }
        settings.level = level
    }
}
