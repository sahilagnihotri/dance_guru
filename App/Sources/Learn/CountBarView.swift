import SwiftUI
import DanceGuruKit

/// Counts on top, beats in the middle (strong beats bold), S and Q step lengths below, and a playhead.
struct CountBarView: View {
    let layout: CountBarLayout
    let beat: Double

    var body: some View {
        Canvas { context, size in
            guard layout.totalBeats > 0 else { return }
            let perBeat = size.width / layout.totalBeats
            func x(_ b: Double) -> CGFloat { CGFloat(b) * perBeat }
            let row = size.height / 3

            for count in layout.counts {
                context.draw(Text("\(count.number)").font(.headline.monospacedDigit()),
                             at: CGPoint(x: x(count.startBeat) + 4, y: row * 0.5), anchor: .leading)
                var line = Path()
                line.move(to: CGPoint(x: x(count.startBeat), y: 0))
                line.addLine(to: CGPoint(x: x(count.startBeat), y: row * 2))
                context.stroke(line, with: .color(.secondary.opacity(0.4)), lineWidth: 1)
            }
            for b in layout.beats {
                let r: CGFloat = b.strong ? 5 : 3
                let dot = Path(ellipseIn: CGRect(x: x(Double(b.index)) + 4 - r, y: row * 1.5 - r, width: r * 2, height: r * 2))
                context.fill(dot, with: .color(b.strong ? .primary : .secondary))
            }
            for mark in layout.marks {
                let box = CGRect(x: x(mark.startBeat) + 1, y: row * 2 + 2, width: max(x(mark.beats) - 2, 2), height: row - 4)
                context.fill(Path(roundedRect: box, cornerRadius: 4),
                             with: .color(mark.label == "S" ? .orange.opacity(0.35) : .teal.opacity(0.35)))
                context.draw(Text(mark.label).font(.caption.weight(.bold)), at: CGPoint(x: box.midX, y: box.midY))
            }
            var head = Path()
            head.move(to: CGPoint(x: x(beat), y: 0))
            head.addLine(to: CGPoint(x: x(beat), y: size.height))
            context.stroke(head, with: .color(.accentColor), lineWidth: 2)
        }
        .frame(height: 72)
        .accessibilityElement()
        .accessibilityLabel("Count bar")
        .accessibilityValue(layout.marks.map(\.label).joined(separator: " "))
        .accessibilityIdentifier("learn.countBar")
    }
}
