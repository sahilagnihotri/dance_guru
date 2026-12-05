import Testing
import DanceGuruKit
@testable import DanceGuru

struct StepListTests {
    @Test func bundledLibraryLoadsInTheApp() {
        #expect(StepCatalog.library.count >= 10)
    }

    @Test func beginnerTangoListsOnlyBeginnerTango() {
        let steps = StepCatalog.steps(style: .tango, level: .beginner)
        #expect(steps.contains { $0.id == "tango.basic8" })
        #expect(steps.allSatisfy { $0.style == .tango && $0.level == .beginner })
    }

    @Test func intermediateAlsoListsBeginnerStepsFirst() {
        let steps = StepCatalog.steps(style: .tango, level: .intermediate)
        #expect(steps.contains { $0.level == .intermediate } && steps.contains { $0.level == .beginner })
        #expect(steps.map(\.level) == steps.map(\.level).sorted())
    }

    /// Learn lists every figure of the style whatever level Settings has: Sahil could not find the giro, the
    /// ochos and the ocho cortado because a Beginner setting hid every Intermediate figure.
    @Test func learnListsEveryFigureOfTheStyleGroupedByLevel() {
        for style in Style.allCases {
            let sections = StepCatalog.sections(style: style)
            let listed = sections.flatMap(\.steps).map(\.id)
            let figures = StepCatalog.library.filter { !$0.isLesson && $0.style == style }.map(\.id)
            #expect(Set(listed) == Set(figures), "\(style)")
            #expect(listed.count == figures.count, "\(style) lists a figure twice")
            #expect(sections.map(\.level) == sections.map(\.level).sorted(), "\(style) levels out of order")
            for section in sections {
                #expect(section.steps.allSatisfy { $0.level == section.level })
                #expect(section.steps.map(\.name) == section.steps.map(\.name).sorted())
            }
        }
        let tango = Set(StepCatalog.sections(style: .tango).flatMap(\.steps).map(\.id))
        #expect(tango.isSuperset(of: ["tango.giro.left", "tango.ochos.forward", "tango.ochos.back",
                                      "tango.ocho.cortado", "tango.rebote", "tango.cruzada", "tango.pause"]))
        let milonga = Set(StepCatalog.sections(style: .milonga).flatMap(\.steps).map(\.id))
        #expect(milonga.contains("milonga.traspie"))
        #expect(StepListView.sectionTitle(.intermediate) == "Intermediate steps")
    }

    /// DG-160, DG-123: Learn lists ballroom's five step under its own Advanced section, after the others;
    /// the Argentine styles have no advanced figure, so no such section.
    @Test func ballroomListsAnAdvancedSection() throws {
        let ballroom = StepCatalog.sections(style: .ballroomTango)
        #expect(ballroom.map(\.level) == [.beginner, .intermediate, .advanced])
        let advanced = try #require(ballroom.last)
        #expect(advanced.steps.allSatisfy { $0.style == .ballroomTango && $0.level == .advanced })
        #expect(StepListView.sectionTitle(.advanced) == "Advanced steps")
        for style in Style.allCases where style.dance == .tango {
            #expect(!StepCatalog.sections(style: style).contains { $0.level == .advanced }, "\(style)")
        }
    }

    /// Lessons have their own section, in teaching order, for every style and level; the figure list never
    /// shows one.
    @Test func lessonsAreListedSeparatelyForEveryStyle() {
        #expect(StepCatalog.lessons().map(\.id) == ["tango.lesson.embrace.close", "tango.lesson.embrace.open",
                                                     "tango.lesson.embrace.v", "tango.lesson.walk",
                                                     "milonga.lesson.walk", "vals.lesson.walk"])
        for style in Style.allCases {
            for level in Level.allCases {
                let steps = StepCatalog.steps(style: style, level: level)
                #expect(steps.filter(\.isLesson).isEmpty, "\(style) \(level) lists a lesson as a step")
            }
        }
        #expect(!StepCatalog.steps(style: .tango, level: .beginner).isEmpty)
    }

    @Test func lessonsWithoutAKnownPlaceComeLastByName() {
        func lesson(_ id: String, _ name: String) -> Step {
            var s = StepCatalog.library.first { $0.id == "tango.lesson.walk" }!
            s.id = id
            s.name = name
            return s
        }
        let library = [lesson("x.b", "Bravo"), lesson("x.a", "Alpha"), lesson("tango.lesson.walk", "Walk")]
        #expect(StepCatalog.lessons(in: library).map(\.id) == ["tango.lesson.walk", "x.a", "x.b"])
    }

    @Test func lessonRowsSayLessonAndLearnNamesTheEmbrace() throws {
        let walk = try #require(StepCatalog.library.first { $0.id == "tango.lesson.walk" })
        let basic = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        #expect(StepListView.subtitle(walk) == "Lesson, 7 counts")
        #expect(StepListView.subtitle(basic) == StepListView.countsLabel(basic.durationCounts))
        #expect(LearnView.embraceName(.close) == "Close embrace")
        #expect(LearnView.embraceName(.open) == "Open embrace")
        #expect(LearnView.embraceName(.v) == "V embrace")
    }

    /// The overlay hides the list, so lessons alone must keep it away.
    @Test func emptyStateShowsOnlyWithNeitherStepsNorLessons() {
        #expect(StepListView.showsEmptyState(steps: 0, lessons: 0))
        #expect(!StepListView.showsEmptyState(steps: 0, lessons: 3), "lessons without figures would be covered")
        #expect(!StepListView.showsEmptyState(steps: 5, lessons: 0))
        #expect(!StepListView.showsEmptyState(steps: 5, lessons: 3))
    }

    @Test func oneCountIsSingular() {
        #expect(StepListView.countsLabel(1) == "1 count")
        #expect(StepListView.countsLabel(4) == "4 counts")
    }
}
