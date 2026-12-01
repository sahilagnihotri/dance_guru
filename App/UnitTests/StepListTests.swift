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

    @Test func oneCountIsSingular() {
        #expect(StepListView.countsLabel(1) == "1 count")
        #expect(StepListView.countsLabel(4) == "4 counts")
    }
}
