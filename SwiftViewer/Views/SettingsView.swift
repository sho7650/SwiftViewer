//
//  SettingsView.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import SwiftUI

/// Content of the app's Settings window. Controls bind straight to `SettingsManager`,
/// which persists each change and lets every observing view update at once.
struct SettingsView: View {
    @Bindable var settings: SettingsManager

    var body: some View {
        Form {
            slideshowSection
            transitionSection
            visualEffectsSection
            controlsSection
            debugSection
        }
        .formStyle(.grouped)
        .frame(width: 600, height: 500)
    }

    // MARK: - Slideshow Section

    private var slideshowSection: some View {
        Section {
            HStack {
                Slider(
                    value: slideShowIntervalIndex,
                    in: 0.0...Double(SlideshowIntervalHelper.intervals.count - 1),
                    step: 1.0
                ) {
                    Text("Slideshow Interval")
                }

                Text(SlideshowIntervalHelper.formatInterval(settings.slideShowInterval))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 60, alignment: .trailing)
            }

            Toggle("Repeat slideshow", isOn: Binding(
                get: { settings.repeatEnabled },
                set: { newValue in
                    settings.repeatEnabled = newValue
                    // Notify SlideShowViewModel of the change
                    NotificationCenter.default.post(name: .repeatModeChanged, object: newValue)
                }
            ))
        } header: {
            Text("Slideshow")
        } footer: {
            Text("Time between images during slideshow (\(SettingsRanges.describe(SettingsRanges.slideshowInterval, fractionDigits: 0)) seconds)")
        }
    }

    // MARK: - Transition Section

    private var transitionSection: some View {
        Section {
            Picker("Transition Effect", selection: $settings.transitionType) {
                ForEach(TransitionType.allCases, id: \.self) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .pickerStyle(.menu)
        } header: {
            Text("Image Transitions")
        } footer: {
            Text("Animation effect used when changing images manually or during slideshow")
        }
    }

    // MARK: - Visual Effects Section

    private var visualEffectsSection: some View {
        Section {
            valueSlider("Blur Radius", value: $settings.blurRadius, in: SettingsRanges.blurRadius,
                        step: 1.0, format: "%.0f", labelWidth: 30)
            valueSlider("Blur Opacity", value: $settings.blurOpacity, in: SettingsRanges.blurOpacity,
                        step: 0.1, format: "%.1f", labelWidth: 30)

            ForEach(AnimationType.allCases.filter { $0.isConfigurable }, id: \.self) { type in
                valueSlider("\(type.displayName) Duration", value: animationDurationBinding(for: type),
                            in: type.configurableRange ?? SettingsRanges.animationDuration,
                            step: 0.1, format: "%.1fs", labelWidth: 40)
            }
        } header: {
            Text("Visual Effects")
        } footer: {
            Text("Only transition duration is configurable (\(SettingsRanges.describe(SettingsRanges.animationDuration, fractionDigits: 1)) seconds)")
        }
    }

    // MARK: - Controls Section

    private var controlsSection: some View {
        Section {
            valueSlider("Auto-hide Delay", value: $settings.autoHideDelay, in: SettingsRanges.autoHideDelay,
                        step: 1.0, format: "%.1fs", labelWidth: 50)
        } header: {
            Text("Controls")
        } footer: {
            Text("Time before controls automatically hide (\(SettingsRanges.describe(SettingsRanges.autoHideDelay, fractionDigits: 1)) seconds)")
        }
    }

    // MARK: - Debug Section

    private var debugSection: some View {
        Section("Debug") {
            Picker("Logging Level", selection: $settings.loggingLevel) {
                Text("Debug").tag(LogLevel.debug)
                Text("Info").tag(LogLevel.info)
                Text("Warning").tag(LogLevel.warning)
                Text("Error").tag(LogLevel.error)
            }
            .pickerStyle(.segmented)

            Toggle("Enable debug overlay", isOn: $settings.debugLoggingEnabled)
        }
    }

    // MARK: - Helpers

    /// A slider with its current value shown to the right.
    private func valueSlider(
        _ title: String,
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double,
        format: String,
        labelWidth: CGFloat
    ) -> some View {
        HStack {
            Slider(value: value, in: range, step: step) {
                Text(title)
            }

            Text(String(format: format, value.wrappedValue))
                .font(.system(.caption, design: .monospaced))
                .frame(width: labelWidth, alignment: .trailing)
        }
    }

    /// The slideshow slider moves over preset positions; this maps a position to its interval.
    private var slideShowIntervalIndex: Binding<Double> {
        Binding(
            get: { Double(SlideshowIntervalHelper.indexForInterval(settings.slideShowInterval)) },
            set: { newIndex in
                settings.slideShowInterval = SlideshowIntervalHelper.intervalForIndex(Int(newIndex.rounded()))
            }
        )
    }

    private func animationDurationBinding(for type: AnimationType) -> Binding<Double> {
        Binding(
            get: { settings.animationDuration(for: type) },
            set: { newValue in
                settings.animationDurations = settings.animationDurations.merging([type: newValue]) { _, new in new }
            }
        )
    }
}

#if DEBUG
#Preview {
    SettingsView(settings: .inMemory())
}
#endif
