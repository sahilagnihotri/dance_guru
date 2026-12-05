import Testing
import DanceGuruKit
@testable import DanceGuru

/// DG-71: the dance menu on Learn and Practice.
struct DancePickerTests {
    /// The menu lists every style once, grouped under its own dance, in the enums' order, so a new dance or
    /// style appears on its own.
    @Test func menuGroupsEveryStyleUnderItsDance() {
        let sections = DanceChoice.sections()
        #expect(sections.map(\.dance) == Dance.allCases.filter { !$0.styles.isEmpty })
        #expect(sections.flatMap(\.styles) == Style.allCases)
        for section in sections {
            #expect(section.styles.allSatisfy { $0.dance == section.dance }, "\(section.dance)")
        }
        let tango = sections.first { $0.dance == .tango }
        #expect(tango?.styles.map(\.displayName) == ["Tango", "Milonga", "Vals"])
        #expect(Dance.tango.displayName == "Argentine tango")
    }

    /// DG-66: ballroom tango has its own section after Argentine tango. Both dances have a "Tango", so the
    /// menu items, labels and tags must tell them apart.
    @Test func ballroomTangoHasItsOwnSectionAndDistinctNames() throws {
        let sections = DanceChoice.sections()
        #expect(sections.map(\.dance) == [.tango, .ballroom])
        let ballroom = try #require(sections.last)
        #expect(ballroom.dance.displayName == "Ballroom")
        #expect(ballroom.styles == [.ballroomTango])
        #expect(ballroom.styles.map(\.displayName) == ["Tango"])
        #expect(DanceChoice.title(.ballroomTango, compact: false) == "Ballroom: Tango")
        #expect(DanceChoice.title(.tango, compact: false) == "Argentine tango: Tango")
        #expect(DanceChoice.itemID(.ballroomTango) == "style.ballroom.tango")
        #expect(DanceChoice.itemID(.tango) == "style.tango")
        let ids = Style.allCases.map(DanceChoice.itemID)
        #expect(Set(ids).count == ids.count, "menu item ids must be unique: \(ids)")
        #expect(DanceChoice.name(.ballroomTango) == "Ballroom tango")
        #expect(DanceChoice.name(.tango) == "Tango")
        #expect(DanceChoice.name(.milonga) == "Milonga")
        let names = Style.allCases.map(DanceChoice.name)
        #expect(Set(names).count == names.count, "song tags must be unique: \(names)")
        #expect(DanceChoice.levels(for: .ballroomTango) == [.beginner, .intermediate, .advanced],
                "the five step is bundled as ballroom's first Advanced figure (DG-123, DG-160)")
    }

    /// The label names the dance with the style, and just the style when the screen is narrow.
    @Test func labelNamesTheDanceUnlessNarrow() {
        #expect(DanceChoice.title(.milonga, compact: false) == "Argentine tango: Milonga")
        #expect(DanceChoice.title(.milonga, compact: true) == "Milonga")
        #expect(DanceChoice.title(.ballroomTango, compact: true) == "Ballroom tango")
        for style in Style.allCases {
            #expect(DanceChoice.title(style, compact: false) == "\(style.dance.displayName): \(style.displayName)")
        }
        // A phone shows the compact label, so it alone has to tell every style apart.
        let compact = Style.allCases.map { DanceChoice.title($0, compact: true) }
        #expect(Set(compact).count == compact.count, "compact labels repeat: \(compact)")
    }

    /// Only levels with figures are offered. Advanced content may ship (DG-160): ballroom has the five step,
    /// so it offers Advanced; the Argentine styles have no advanced figure yet, so they do not.
    @Test func levelsOfferedAreThoseWithFigures() {
        for style in Style.allCases {
            let offered = DanceChoice.levels(for: style)
            let withFigures = Set(StepCatalog.library.filter { !$0.isLesson && $0.style == style }.map(\.level))
            #expect(Set(offered) == withFigures, "\(style)")
            #expect(offered == offered.sorted(), "\(style) levels out of order")
        }
        #expect(DanceChoice.levels(for: .tango) == [.beginner, .intermediate])
        #expect(DanceChoice.levels(for: .ballroomTango).contains(.advanced), "ballroom has the five step")
        for style in Style.allCases where style.dance == .tango {
            #expect(!DanceChoice.levels(for: style).contains(.advanced), "\(style) has no advanced figure")
        }
    }

    /// One advanced figure is enough to offer Advanced for its own style, and only for that style.
    @Test func anAdvancedFigureOffersAdvancedForItsStyleOnly() throws {
        var advanced = try #require(StepCatalog.library.first { !$0.isLesson && $0.style == .ballroomTango })
        advanced.level = .advanced
        let basics = StepCatalog.library.filter { !$0.isLesson && $0.level == .beginner }
        let library = basics + [advanced]
        #expect(DanceChoice.levels(for: .ballroomTango, in: library) == [.beginner, .advanced])
        for style in Style.allCases where style != .ballroomTango {
            #expect(!DanceChoice.levels(for: style, in: library).contains(.advanced), "\(style)")
        }
        #expect(!DanceChoice.levels(for: .ballroomTango, in: basics).contains(.advanced),
                "without the advanced figure Advanced is not offered")
    }

    /// A level that has only lessons offers nothing to practise, so it is not offered.
    @Test func lessonsDoNotMakeALevelOffered() throws {
        var lesson = try #require(StepCatalog.library.first { $0.isLesson })
        lesson.level = .advanced
        lesson.style = .vals
        var figure = try #require(StepCatalog.library.first { !$0.isLesson && $0.style == .vals })
        figure.level = .beginner
        #expect(DanceChoice.levels(for: .vals, in: [lesson, figure]) == [.beginner])
    }

    /// A stored level the style does not offer shows as the hardest offered level below it.
    @Test func aLevelNotOfferedFallsBackToTheNearestEasierOne() {
        #expect(DanceChoice.level(.intermediate, offered: [.beginner, .intermediate]) == .intermediate)
        #expect(DanceChoice.level(.advanced, offered: [.beginner, .intermediate]) == .intermediate)
        #expect(DanceChoice.level(.beginner, offered: [.intermediate, .advanced]) == .intermediate)
        #expect(DanceChoice.level(.beginner, offered: []) == nil)
    }

    /// Practice lets the dancer choose only before starting, never over the running figures.
    @Test func practiceAllowsChoosingOnlyBeforeStarting() {
        #expect(PracticeView.canChoose(.choosing))
        #expect(PracticeView.canChoose(.micDenied))
        #expect(!PracticeView.canChoose(nil))
        for phase: PracticePhase in [.listening, .locked, .paused, .builtIn, .song(title: "x")] {
            #expect(!PracticeView.canChoose(phase), "\(phase)")
        }
    }
}
