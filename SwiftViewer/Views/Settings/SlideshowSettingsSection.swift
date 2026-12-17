//
//  SlideshowSettingsSection.swift
//  SwiftViewer
//

import SwiftUI

struct SlideshowSettingsSection: View {
    @Bindable var settings: SettingsManager

    /// Fits the longest interval label, e.g. "30 min".
    private static let valueWidth: CGFloat = 60

    var body: some View {
        Section {
            LabeledValueSlider(
                title: "Slideshow Interval",
                value: intervalIndex,
                range: 0.0...Double(SlideshowIntervalHelper.intervals.count - 1),
                step: 1.0,
                valueText: SlideshowIntervalHelper.formatInterval(settings.slideShowInterval),
                valueWidth: Self.valueWidth,
                valueStyle: .secondary
            )

            Toggle("Repeat slideshow", isOn: $settings.repeatEnabled)
        } header: {
            Text("Slideshow")
        } footer: {
            Text("Time between images during slideshow (\(SettingsRanges.describe(SettingsRanges.slideshowInterval, fractionDigits: 0)) seconds)")
        }
    }

    /// The slider moves over preset positions; this maps a position to its interval.
    private var intervalIndex: Binding<Double> {
        Binding(
            get: { Double(SlideshowIntervalHelper.indexForInterval(settings.slideShowInterval)) },
            set: { newIndex in
                settings.slideShowInterval = SlideshowIntervalHelper.intervalForIndex(Int(newIndex.rounded()))
            }
        )
    }
}
