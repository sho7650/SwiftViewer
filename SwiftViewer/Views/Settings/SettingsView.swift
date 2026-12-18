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

    private static let windowSize = CGSize(width: 600, height: 500)

    var body: some View {
        Form {
            SlideshowSettingsSection(settings: settings)
            TransitionSettingsSection(settings: settings)
            VisualEffectsSettingsSection(settings: settings)
            ControlsSettingsSection(settings: settings)
            DebugSettingsSection(settings: settings)
        }
        .formStyle(.grouped)
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
    }
}

#if DEBUG
#Preview {
    SettingsView(settings: .inMemory())
}
#endif
