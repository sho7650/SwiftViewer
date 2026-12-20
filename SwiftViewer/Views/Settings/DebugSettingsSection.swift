//
//  DebugSettingsSection.swift
//  SwiftViewer
//

import SwiftUI

struct DebugSettingsSection: View {
    @Bindable var settings: SettingsManager

    var body: some View {
        Section("Debug") {
            Picker("Logging Level", selection: $settings.loggingLevel) {
                ForEach(LogLevel.allCases, id: \.self) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Enable debug overlay", isOn: $settings.debugLoggingEnabled)
        }
    }
}
