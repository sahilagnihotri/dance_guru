import DanceGuruKit

/// The counts, beats and step lengths of one step, laid out on its beat axis. The count bar view draws
/// this; `text` renders it as a grid so tests can compare it with a written snapshot.
struct CountBarLayout: Equatable {
    struct Count: Equatable {
        var number: Int
        var startBeat: Double
    }

    struct Beat: Equatable {
        var index: Int
        var strong: Bool
    }

    /// One movement: S when it lasts a slow step or more, Q when it is quicker.
    struct Mark: Equatable {
        var startBeat: Double
        var beats: Double
        var label: String
    }

    var totalBeats: Double
    var counts: [Count]
    var beats: [Beat]
    var marks: [Mark]

    init(step: Step) {
        let meter = step.style.meter
        totalBeats = step.durationBeats
        let countTotal = LearnSession.counts(in: step)
        counts = (0..<countTotal).map {
            Count(number: $0 % meter.countsPerPhrase + 1, startBeat: Double($0) * meter.beatsPerCount)
        }
        beats = (0..<Int(totalBeats.rounded(.up))).map { Beat(index: $0, strong: meter.isStrong(beatIndex: $0)) }
        marks = step.movements.map {
            Mark(startBeat: $0.startBeat, beats: $0.beats,
                 label: $0.beats >= Self.slowBeats(step.style) - 1e-9 ? "S" : "Q")
        }
    }

    /// Beats in one slow step. Tango and vals take a whole count. Milonga's content walks on every beat
    /// and writes traspie as half, half, one beat (quick, quick, slow), so its slow step is one beat,
    /// half its 2 beat count. Revisit with the milonga count question (DG-5).
    static func slowBeats(_ style: Style) -> Double {
        style == .milonga ? 1 : style.meter.beatsPerCount
    }

    /// Three rows, one column per half beat: count numbers, beats (B strong, b weak), and each
    /// movement's label followed by dashes for the rest of its length.
    var text: String {
        let columns = Int((totalBeats * 2).rounded(.up))
        func column(_ beat: Double) -> Int { Int((beat * 2).rounded()) }
        var countRow = Array(repeating: Character(" "), count: columns)
        var beatRow = countRow, markRow = countRow
        for c in counts where column(c.startBeat) < columns {
            countRow[column(c.startBeat)] = Character(String(c.number))
        }
        for b in beats { beatRow[b.index * 2] = b.strong ? "B" : "b" }
        for m in marks {
            let start = column(m.startBeat), end = min(columns, column(m.startBeat + m.beats))
            guard start < end else { continue }
            markRow[start] = Character(m.label)
            for i in (start + 1)..<end { markRow[i] = "-" }
        }
        return [countRow, beatRow, markRow]
            .map { String($0).replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression) }
            .joined(separator: "\n")
    }
}
