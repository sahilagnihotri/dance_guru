import Testing
import DanceGuruKit
@testable import DanceGuru

/// DG-71: the dance header on Learn and Practice.
struct DancePickerTests {
    /// Every style sits under exactly one dance, in the enum's order, so a new style appears on its own.
    @Test func eachDanceListsItsStylesAndEveryStyleIsListedOnce() {
        let listed = Dance.allCases.flatMap(DanceChoice.styles(of:))
        #expect(listed == Style.allCases)
        #expect(DanceChoice.styles(of: .tango) == [.tango, .milonga, .vals])
        #expect(DanceChoice.styles(of: .tango).map(\.displayName) == ["Tango", "Milonga", "Vals"])
    }

    /// A row with one option hides: one dance today means no Dance row, three tango styles mean a Style row.
    @Test func rowsWithOneOptionHide() {
        #expect(!DanceChoice.shows([Dance.tango]))
        #expect(DanceChoice.shows(DanceChoice.dances()) == (Dance.allCases.count > 1))
        #expect(DanceChoice.shows(DanceChoice.styles(of: .tango)))
        #expect(!DanceChoice.shows([Style.tango]), "a dance with a single style shows no Style row")
        #expect(!DanceChoice.shows([Level]()))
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

    /// Changing the dance selects its first style; picking the dance already chosen keeps the style.
    /// Strings stand in for a second dance until ballroom (DG-66) adds one to the enum.
    @Test func changingTheDanceResetsTheStyle() {
        let dances = ["argentine": ["tango", "milonga", "vals"], "ballroom": ["ballroom.tango"]]
        func danceOf(_ style: String) -> String { dances.first { $0.value.contains(style) }!.key }
        #expect(DanceChoice.style(afterChoosing: "ballroom", current: "milonga",
                                  danceOf: danceOf, stylesOf: { dances[$0]! }) == "ballroom.tango")
        #expect(DanceChoice.style(afterChoosing: "argentine", current: "ballroom.tango",
                                  danceOf: danceOf, stylesOf: { dances[$0]! }) == "tango")
        #expect(DanceChoice.style(afterChoosing: "argentine", current: "vals",
                                  danceOf: danceOf, stylesOf: { dances[$0]! }) == "vals")
        // The real enums, through the concrete wrapper.
        for style in Style.allCases {
            #expect(DanceChoice.style(afterChoosing: style.dance, current: style) == style)
        }
        for dance in Dance.allCases {
            for style in Style.allCases where style.dance != dance {
                #expect(DanceChoice.style(afterChoosing: dance, current: style) == dance.styles.first)
            }
        }
    }

    /// Practice shows the header only while choosing, never over the running figures.
    @Test func practiceShowsThePickerOnlyWhileChoosing() {
        #expect(PracticeView.showsPicker(.choosing))
        #expect(PracticeView.showsPicker(.micDenied))
        #expect(!PracticeView.showsPicker(nil))
        for phase: PracticePhase in [.listening, .locked, .paused, .builtIn, .song(title: "x")] {
            #expect(!PracticeView.showsPicker(phase), "\(phase)")
        }
    }
}
