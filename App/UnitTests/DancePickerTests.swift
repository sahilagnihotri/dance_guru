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

    /// The label names the dance with the style, and just the style when the screen is narrow.
    @Test func labelNamesTheDanceUnlessNarrow() {
        #expect(DanceChoice.title(.milonga, compact: false) == "Argentine tango: Milonga")
        #expect(DanceChoice.title(.milonga, compact: true) == "Milonga")
        for style in Style.allCases {
            #expect(DanceChoice.title(style, compact: false) == "\(style.dance.displayName): \(style.displayName)")
        }
    }

    /// Only levels with figures are offered: no style has an advanced figure, so Advanced is never offered.
    @Test func levelsOfferedAreThoseWithFigures() {
        for style in Style.allCases {
            let offered = DanceChoice.levels(for: style)
            let withFigures = Set(StepCatalog.library.filter { !$0.isLesson && $0.style == style }.map(\.level))
            #expect(Set(offered) == withFigures, "\(style)")
            #expect(offered == offered.sorted(), "\(style) levels out of order")
        }
        #expect(DanceChoice.levels(for: .tango) == [.beginner, .intermediate])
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
