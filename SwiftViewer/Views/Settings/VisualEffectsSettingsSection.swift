//
//  VisualEffectsSettingsSection.swift
//  SwiftViewer
//

import SwiftUI

struct VisualEffectsSettingsSection: View {
    @Bindable var settings: SettingsManager

    /// Fits a blur value such as "50" or "0.3".
    private static let blurValueWidth: CGFloat = 30
    /// Fits a duration such as "2.5s".
    private static let durationValueWidth: CGFloat = 40

    var body: some View {
        Section {
            LabeledValueSlider(
                title: "Blur Radius",
                value: $settings.blurRadius,
                range: SettingsRanges.blurRadius,
                step: 1.0,
                valueText: String(format: "%.0f", settings.blurRadius),
                valueWidth: Self.blurValueWidth
            )
            LabeledValueSlider(
                title: "Blur Opacity",
                value: $settings.blurOpacity,
                range: SettingsRanges.blurOpacity,
                step: 0.1,
                valueText: String(format: "%.1f", settings.blurOpacity),
                valueWidth: Self.blurValueWidth
            )

            ForEach(AnimationType.allCases.filter(\.isConfigurable), id: \.self) { type in
                LabeledValueSlider(
                    title: "\(type.displayName) Duration",
                    value: durationBinding(for: type),
                    range: type.configurableRange ?? SettingsRanges.animationDuration,
                    step: 0.1,
                    valueText: String(format: "%.1fs", settings.animationDuration(for: type)),
                    valueWidth: Self.durationValueWidth
                )
            }
        } header: {
            Text("Visual Effects")
        } footer: {
            Text("Only transition duration is configurable (\(SettingsRanges.describe(SettingsRanges.animationDuration, fractionDigits: 1)) seconds)")
        }
    }

    private func durationBinding(for type: AnimationType) -> Binding<Double> {
        Binding(
            get: { settings.animationDuration(for: type) },
            set: { newValue in
                settings.animationDurations = settings.animationDurations.merging([type: newValue]) { _, new in new }
            }
        )
    }
}
