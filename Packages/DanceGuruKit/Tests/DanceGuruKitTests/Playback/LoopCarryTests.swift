import Testing
import Foundation
@testable import DanceGuruKit

struct LoopCarryTests {
    static func step(_ id: String) throws -> Step {
        try #require((try StepLibrary.loadBundled()).first { $0.id == id })
    }

    static func wrap(_ d: Double) -> Double {
        var x = d.truncatingRemainder(dividingBy: 360)
        if x > 180 { x -= 360 }
        if x < -180 { x += 360 }
        return x
    }

    /// Largest joint gap in metres and yaw gap in degrees between the pose at the end of repeat `n` and
    /// the start of repeat `n + 1`, both partners.
    static func seam(_ carry: LoopCarry, loop n: Int) -> (metres: Double, degrees: Double) {
        let solver = CouplePoseSolver()
        let end = carry.sequence(atLoop: n), start = carry.sequence(atLoop: n + 1)
        var metres = 0.0, degrees = 0.0
        for role in Role.allCases {
            let a = solver.pose(sequence: end, atBeat: end.durationBeats, role: role)
            let b = solver.pose(sequence: start, atBeat: 0, role: role)
            for (p, q) in [(a.pelvis, b.pelvis), (a.leftFoot, b.leftFoot), (a.rightFoot, b.rightFoot),
                           (a.leftKnee, b.leftKnee), (a.rightKnee, b.rightKnee)] {
                metres = max(metres, ((p - q) * (p - q)).sum().squareRoot())
            }
            degrees = max(degrees, abs(wrap(a.torsoYaw - b.torsoYaw)), abs(wrap(a.leftFootYaw - b.leftFootYaw)),
                          abs(wrap(a.rightFootYaw - b.rightFootYaw)))
        }
        return (metres, degrees)
    }

    @Test(arguments: ["ballroom.tango.open.reverse.turn", "ballroom.tango.back.corte"])
    func nextRepeatStartsWhereTheLastEnded(id: String) throws {
        let carry = LoopCarry(step: try Self.step(id))
        #expect(carry.step.netTurn != 0)
        for n in 0..<6 {
            let s = Self.seam(carry, loop: n)
            #expect(s.metres < 0.01, "\(id) loop \(n) gap \(s.metres) m")
            #expect(s.degrees < 1, "\(id) loop \(n) gap \(s.degrees) deg")
        }
    }

    @Test(arguments: [("ballroom.tango.open.reverse.turn", 1.0), ("ballroom.tango.back.corte", 0.5)])
    func carriedFigureStaysNearTheOrigin(id: String, limit: Double) throws {
        let carry = LoopCarry(step: try Self.step(id))
        for n in 0..<40 {
            let p = carry.placed(atLoop: n)
            let c = p.world(SequenceGenerator.centre(p.step.start))
            #expect((c * c).sum().squareRoot() < limit, "\(id) loop \(n)")
        }
    }

    @Test func unturnedFigureLoopsFromItsOwnStart() throws {
        let basic = try #require((try StepLibrary.loadBundled()).first { $0.netTurn == 0 && $0.style == .ballroomTango })
        let carry = LoopCarry(step: basic)
        #expect(!carry.carries)
        #expect(carry.placed(atLoop: 5) == carry.placed(atLoop: 0))
    }
}
