import Testing
@testable import DanceGuruKit

/// Pickers list each dance with its own styles, by name, so a new style shows up without app changes.
struct StyleNamesTests {
    @Test func everyStyleBelongsToExactlyOneDanceAndHasAName() {
        let listed = Dance.allCases.flatMap(\.styles)
        #expect(listed.sorted { $0.rawValue < $1.rawValue } == Style.allCases.sorted { $0.rawValue < $1.rawValue })
        #expect(Set(Style.allCases.map(\.displayName)).count == Style.allCases.count)
        #expect(Dance.tango.styles == [.tango, .milonga, .vals])
        #expect(Dance.tango.displayName == "Argentine tango")
        #expect(Level.intermediate.displayName == "Intermediate")
    }
}
