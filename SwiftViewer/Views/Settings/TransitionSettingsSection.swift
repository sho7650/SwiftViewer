//
//  TransitionSettingsSection.swift
//  SwiftViewer
//

import SwiftUI

struct TransitionSettingsSection: View {
    @Bindable var settings: SettingsManager

    var body: some View {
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
}
