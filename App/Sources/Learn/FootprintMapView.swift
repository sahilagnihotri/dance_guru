import SwiftUI
import DanceGuruKit

/// The floor seen from above for one role: numbered prints where each foot lands, and the live feet with
/// a dot on the one holding the weight. Forward on the floor plan is up on screen.
struct FootprintMapView: View {
    let prints: [FootprintLayout.Print]
    let live: FootprintLayout.Live

    static let leftColour = Color.blue
    static let rightColour = Color.orange

    var body: some View {
        Canvas { context, size in
            let box = FootprintLayout.bounds(prints + [
                .init(number: 0, foot: .left, pos: live.left, angle: 0),
                .init(number: 0, foot: .right, pos: live.right, angle: 0),
            ])
            let span = box.max - box.min
            let scale = min(size.width / span.x, size.height / span.y)
            let offset = CGPoint(x: (size.width - span.x * scale) / 2, y: (size.height - span.y * scale) / 2)
            func screen(_ p: SIMD2<Double>) -> CGPoint {
                CGPoint(x: offset.x + (p.x - box.min.x) * scale, y: offset.y + (box.max.y - p.y) * scale)
            }
            func foot(_ pos: SIMD2<Double>, angle: Double, colour: Color, filled: Bool) {
                var c = context
                c.translateBy(x: screen(pos).x, y: screen(pos).y)
                // The floor plan turns counterclockwise; with screen y pointing down that is a negative angle.
                c.rotate(by: .degrees(-angle))
                let shape = Path(roundedRect: CGRect(x: -0.045 * scale, y: -0.18 * scale, width: 0.09 * scale,
                                                     height: 0.22 * scale), cornerRadius: 0.04 * scale)
                if filled { c.fill(shape, with: .color(colour.opacity(0.25))) }
                c.stroke(shape, with: .color(colour), lineWidth: filled ? 1 : 2.5)
            }
            for p in prints {
                let colour = p.foot == .left ? Self.leftColour : Self.rightColour
                foot(p.pos, angle: p.angle, colour: colour, filled: true)
                context.draw(Text(p.number == 0 ? "S" : "\(p.number)").font(.caption2.weight(.bold)),
                             at: screen(p.pos))
            }
            foot(live.left, angle: live.leftAngle, colour: Self.leftColour, filled: false)
            foot(live.right, angle: live.rightAngle, colour: Self.rightColour, filled: false)
            let weighted = screen(live.weighted == .left ? live.left : live.right)
            context.fill(Path(ellipseIn: CGRect(x: weighted.x - 6, y: weighted.y - 6, width: 12, height: 12)),
                         with: .color(.primary))
        }
        .accessibilityElement()
        .accessibilityLabel("Footprints")
        .accessibilityValue("Weight on the \(live.weighted == .left ? "left" : "right") foot")
        .accessibilityIdentifier("learn.footprints")
    }
}
