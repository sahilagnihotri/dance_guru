import Foundation

public enum StepIssue: Equatable, Sendable {
    case movementsNotContiguous(index: Int)
    case durationNotWholeCounts
    /// The movement's length is zero, negative, or not a multiple of half a beat.
    case durationNotHalfBeat(index: Int)
    case weightedFootMoved(role: Role, index: Int)
    case stepTooLong(role: Role, foot: Foot, index: Int, metres: Double)
    case notCollected(role: Role, atEnd: Bool)
    case duplicateId(String)
    /// Relative to the leader's centre, this dancer ends in a different place, facing or weight than at
    /// the start turned by the step's declared `endsTurnedBy` (none declared means no turn), so the next
    /// step in a sequence would make them jump.
    case endShapeDiffers(role: Role)
    /// The declared `endsTurnedBy` is not a multiple of 45 degrees.
    case turnNotMultipleOf45(declared: Double)
    /// The declared `endsTurnedBy` differs from the turn the leader's facing accumulates across the
    /// movements (counterclockwise positive), so a wrong sign or a missing or extra full turn is caught.
    case turnDiffersFromDanced(declared: Double, danced: Double)
    /// The leader's torso turns half a turn in this one movement with no `pivot` on his standing foot, so
    /// nothing in the content says which way round he went and a wrong declared direction could not be
    /// caught (DG-137). Authoring sets the pivot to the turn, signed counterclockwise positive.
    case halfTurnWithoutPivot(index: Int)
}

/// Checks that authored step content is physically and musically possible.
public enum StepValidator {
    public static let maxStepMetres = 0.9
    public static let collectedMetres = 0.15
    /// Authored positions are rounded to the millimetre, so shapes match within 2 mm and half a degree.
    static let shapeMetres = 0.002
    static let shapeDegrees = 0.5
    /// Below this, two positions or beat values count as equal (authoring rounding).
    static let tolerance = 1e-6

    public static func issues(in step: Step) -> [StepIssue] {
        var found: [StepIssue] = []
        let meter = step.style.meter

        var expectedStart = 0.0
        for (i, m) in step.movements.enumerated() {
            if abs(m.startBeat - expectedStart) > tolerance {
                found.append(.movementsNotContiguous(index: i))
            }
            if m.beats <= tolerance || !isMultiple(m.beats, of: 0.5) {
                found.append(.durationNotHalfBeat(index: i))
            }
            expectedStart = m.endBeat
        }

        let counts = step.durationBeats / meter.beatsPerCount
        if step.movements.isEmpty || counts < 1 - tolerance || !isMultiple(counts, of: 1) {
            found.append(.durationNotWholeCounts)
        }

        for role in Role.allCases {
            var before = step.start.pose(for: role)
            for (i, m) in step.movements.enumerated() {
                let after = m.end.pose(for: role)
                let standing = before.weight
                if distance(before.placement(standing).pos, after.placement(standing).pos) > tolerance {
                    found.append(.weightedFootMoved(role: role, index: i))
                }
                for foot in Foot.allCases {
                    let metres = distance(before.placement(foot).pos, after.placement(foot).pos)
                    if metres > maxStepMetres + tolerance {
                        found.append(.stepTooLong(role: role, foot: foot, index: i, metres: metres))
                    }
                }
                before = after
            }
            if !isCollected(step.start.pose(for: role)) {
                found.append(.notCollected(role: role, atEnd: false))
            }
            if !isCollected(step.end.pose(for: role)) {
                found.append(.notCollected(role: role, atEnd: true))
            }
        }
        for role in rolesWithDifferentShape(step.start, step.end, turnedBy: step.netTurn) {
            found.append(.endShapeDiffers(role: role))
        }
        var facing = step.start.leader.torso
        for (i, m) in step.movements.enumerated() {
            if abs(abs(wrapped(m.leader.torso - facing)) - 180) <= shapeDegrees, abs(m.leader.pivot) <= shapeDegrees {
                found.append(.halfTurnWithoutPivot(index: i))
            }
            facing = m.leader.torso
        }
        let declared = step.netTurn
        if !isMultiple(declared, of: 45) {
            found.append(.turnNotMultipleOf45(declared: declared))
        }
        // A figure that circles whole times ends in its own start shape, which is declared as no turn.
        let wholeTurns = declared == 0
        let danced = dancedTurn(step, declared: declared)
        if abs(danced - declared) > shapeDegrees,
           !(wholeTurns && isMultiple(danced, of: 360)) {
            found.append(.turnDiffersFromDanced(declared: declared, danced: danced))
        }
        return found
    }

    /// The leader's accumulated change of torso facing from the start through every movement
    /// (counterclockwise positive). A movement stores only where the torso ends, so its own turn is that
    /// difference wrapped, plus whole turns the leader's `pivot` (the degrees the standing foot turned)
    /// shows: the candidate turn, differing from the wrapped one by a multiple of 360, nearest the pivot
    /// wins, so a 270 degree movement reads as 270 and not as minus 90. A movement of exactly half a turn
    /// takes its direction from the pivot's sign. With no pivot it has no direction of its own, so it takes
    /// whichever of the two gives the total nearest `declared`; `issues` reports that movement as
    /// `halfTurnWithoutPivot`, so a wrong declared direction cannot pass unseen. A movement past half a turn
    /// with no pivot reads as its wrapped turn the short way round, since the content holds nothing else
    /// about it; a declared turn the long way round then differs from the danced one and is reported.
    static func dancedTurn(_ step: Step, declared: Double? = nil) -> Double {
        let want = declared ?? step.netTurn
        var totals = [0.0]
        var facing = step.start.leader.torso
        for m in step.movements {
            let shortest = wrapped(m.leader.torso - facing)
            let pivot = m.leader.pivot
            var options: [Double]
            if abs(abs(shortest) - 180) <= shapeDegrees {
                options = pivot > shapeDegrees ? [abs(shortest)] : (pivot < -shapeDegrees ? [-abs(shortest)] : [180, -180])
            } else if abs(pivot) > shapeDegrees {
                let nearest = [shortest - 360, shortest, shortest + 360].min { abs($0 - pivot) < abs($1 - pivot) }!
                options = [nearest]
            } else {
                options = [shortest]
            }
            totals = totals.flatMap { t in options.map { t + $0 } }
            facing = m.leader.torso
        }
        return totals.min { abs($0 - want) < abs($1 - want) }!
    }

    /// Roles whose pose differs between `a` turned `turnedBy` degrees counterclockwise and `b`, once both
    /// are measured from the leader's centre: foot positions, foot and torso angles (modulo a full turn)
    /// and the weighted foot. The turn is about the leader's centre, so travel never counts as a difference.
    static func rolesWithDifferentShape(_ a: CouplePose, _ b: CouplePose, turnedBy: Double = 0) -> [Role] {
        let a = a.rotated(by: turnedBy)
        let ca = (a.leader.left.pos + a.leader.right.pos) / 2
        let cb = (b.leader.left.pos + b.leader.right.pos) / 2
        return Role.allCases.filter { role in
            let pa = a.pose(for: role), pb = b.pose(for: role)
            if pa.weight != pb.weight || !sameAngle(pa.torso, pb.torso) { return true }
            return Foot.allCases.contains { foot in
                let fa = pa.placement(foot), fb = pb.placement(foot)
                return distance(fa.pos - ca, fb.pos - cb) > shapeMetres || !sameAngle(fa.angle, fb.angle)
            }
        }
    }

    /// `degrees` brought into (-180, 180].
    static func wrapped(_ degrees: Double) -> Double {
        let d = degrees.truncatingRemainder(dividingBy: 360)
        return d > 180 ? d - 360 : (d <= -180 ? d + 360 : d)
    }

    static func sameAngle(_ a: Double, _ b: Double) -> Bool {
        let d = (a - b).truncatingRemainder(dividingBy: 360)
        return min(abs(d), 360 - abs(d)) <= shapeDegrees
    }

    /// Issues in every step, plus any id used more than once (reported once per id, in first-seen order).
    public static func issues(in steps: [Step]) -> [StepIssue] {
        var found = steps.flatMap { issues(in: $0) }
        var seen = Set<String>()
        var reported = Set<String>()
        for step in steps {
            if !seen.insert(step.id).inserted, reported.insert(step.id).inserted {
                found.append(.duplicateId(step.id))
            }
        }
        return found
    }

    static func isCollected(_ pose: DancerPose) -> Bool {
        distance(pose.left.pos, pose.right.pos) <= collectedMetres + tolerance
    }

    static func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        let d = a - b
        return (d * d).sum().squareRoot()
    }

    static func isMultiple(_ value: Double, of unit: Double) -> Bool {
        let q = value / unit
        return abs(q - q.rounded()) < tolerance
    }
}
