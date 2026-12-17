//
//  LabeledValueSlider.swift
//  SwiftViewer
//
//  A settings slider with its current value shown to the right.
//

import SwiftUI

struct LabeledValueSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    /// The value as shown, e.g. "3.0s".
    let valueText: String
    /// Fixed so the slider does not shift as the value's text changes length.
    let valueWidth: CGFloat
    var valueStyle: HierarchicalShapeStyle = .primary

    var body: some View {
        HStack {
            Slider(value: $value, in: range, step: step) {
                Text(title)
            }

            Text(valueText)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(valueStyle)
                .frame(width: valueWidth, alignment: .trailing)
        }
    }
}
