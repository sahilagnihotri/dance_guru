import Testing
@testable import DanceGuruKit

/// Pickers list each dance with its own styles, by name, so a new style shows up without app changes.
struct StyleNamesTests {
    @Test func everyStyleBelongsToExactlyOneDanceAndHasAName() {
        let listed = Dance.allCases.flatMap(\.styles)
        #expect(listed.sorted { $0.rawValue < $1.rawValue } == Style.allCases.sorted { $0.rawValue < $1.rawValue })
        #expect(Dance.tango.styles == [.tango, .milonga, .vals])
        #expect(Dance.tango.displayName == "Argentine tango")
        #expect(Level.intermediate.displayName == "Intermediate")
    }

    /// Names are unique inside each dance's section of the menu. Across dances they may repeat: Argentine
    /// tango and Ballroom both have a "Tango" (DG-66), so the app tells them apart by raw value.
    @Test func styleNamesAreUniqueWithinEachDance() {
        for dance in Dance.allCases {
            let names = dance.styles.map(\.displayName)
            #expect(Set(names).count == names.count, "\(dance): \(names)")
        }
        #expect(Set(Style.allCases.map(\.rawValue)).count == Style.allCases.count)
        #expect(Style.tango.displayName == Style.ballroomTango.displayName)
    }

    /// DG-66: ballroom tango is its own dance, listed after Argentine tango, with one style.
    @Test func ballroomIsItsOwnDanceAfterArgentineTango() {
        #expect(Dance.allCases == [.tango, .ballroom])
        #expect(Dance.ballroom.displayName == "Ballroom")
        #expect(Dance.ballroom.styles == [.ballroomTango])
        #expect(Style.ballroomTango.rawValue == "ballroom.tango")
        #expect(Style.ballroomTango.displayName == "Tango")
        #expect(Style.ballroomTango.dance == .ballroom)
        #expect(Style.ballroomTango.stepsFolder == "ballroom")
        #expect(Style.allCases.filter { $0 != .ballroomTango }.allSatisfy { $0.stepsFolder == $0.rawValue })
    }

    /// Ballroom tango in app beats: one beat is one quick, a slow is one count of two beats, two slows to a
    /// bar (ISTD 2/4 and US 4/4 read the same music this way), 31 to 33 bars a minute.
    @Test func ballroomTangoMeterAndTempo() {
        let m = Style.ballroomTango.meter
        #expect(m.beatsPerBar == 4 && m.beatsPerCount == 2 && m.strongBeatsInBar == [0, 2])
        #expect(m.beatsPerPhrase == 16)
        #expect(Style.ballroomTango.tempoRangeBPM == 124...132)
        #expect(Style.tango.tempoRangeBPM == nil)
    }
}
