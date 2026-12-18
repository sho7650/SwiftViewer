//
//  ControlsSettingsSection.swift
//  SwiftViewer
//

import SwiftUI

struct ControlsSettingsSection: View {
    @Bindable var settings: SettingsManager

    /// Fits a delay such as "60.0s".
    private static let valueWidth: CGFloat = 50

    var body: some View {
        Section {
            LabeledValueSlider(
                title: "Auto-hide Delay",
                value: $settings.autoHideDelay,
                range: SettingsRanges.autoHideDelay,
                step: 1.0,
                valueText: String(format: "%.1fs", settings.autoHideDelay),
                valueWidth: Self.valueWidth
            )
        } header: {
            Text("Controls")
        } footer: {
            Text("Time before controls automatically hide (\(SettingsRanges.describe(SettingsRanges.autoHideDelay, fractionDigits: 1)) seconds)")
        }
    }
}
