import SwiftUI

/// A label with minus and plus buttons, used in place of SwiftUI's `Stepper`.
///
/// On a Mac running the iPhone app (Designed for iPhone), `Stepper` sends SwiftUI into endless
/// recursion while it builds the control's style, and the app dies of a stack overflow as soon as
/// the screen opens. Plain buttons do not go through that path.
struct CountStepper<Value: Strideable & Comparable>: View where Value.Stride: SignedNumeric {
    let title: String
    @Binding var value: Value
    let range: ClosedRange<Value>
    var step: Value.Stride = 1

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Button {
                value = Self.stepped(value, by: -step, in: range)
            } label: {
                Image(systemName: "minus").frame(width: 28, height: 20)
            }
            .disabled(value <= range.lowerBound)
            .accessibilityLabel("Decrement")
            Button {
                value = Self.stepped(value, by: step, in: range)
            } label: {
                Image(systemName: "plus").frame(width: 28, height: 20)
            }
            .disabled(value >= range.upperBound)
            .accessibilityLabel("Increment")
        }
        .buttonStyle(.bordered)
        .accessibilityElement(children: .contain)
    }

    /// One step up or down, kept inside the range.
    nonisolated static func stepped(_ value: Value, by step: Value.Stride, in range: ClosedRange<Value>) -> Value {
        min(range.upperBound, max(range.lowerBound, value.advanced(by: step)))
    }
}
