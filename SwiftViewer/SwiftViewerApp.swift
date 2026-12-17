//
//  SwiftViewerApp.swift
//  SwiftViewer
//
//  Created by sho kisaragi on 2025/08/21.
//

import SwiftUI

/// The composition root: the only place that creates services and view models.
/// Everything below receives its dependencies through initialisers.
///
/// The app shows one viewer window (the New Window command is replaced in `MenuCommands`),
/// so one `ViewerSession` serves it.
@main
struct SwiftViewerApp: App {
    @State private var container: DependencyContainer
    @State private var session: ViewerSession
    @State private var contentViewModel: ContentViewModel

    private var settingsManager: SettingsManager { container.settingsManager }

    init() {
        let container = DependencyContainer()
        _container = State(initialValue: container)
        _session = State(initialValue: ViewerSession(dependencies: container))
        _contentViewModel = State(initialValue: ContentViewModel(settingsManager: container.settingsManager))
        // Wire the animation-duration provider to the settings once at launch.
        AnimationDurationProvider.configure(with: container.settingsManager)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(session: session, contentViewModel: contentViewModel)
                .windowFullScreenBehavior(.enabled)
                .onAppear {
                    // Establish window reference and initialize window position
                    DispatchQueue.main.async {
                        if let window = NSApp.keyWindow ?? NSApp.windows.first {
                            WindowController.shared.setWindow(window)
                            let savedPosition = settingsManager.windowPosition
                            WindowController.shared.setWindowLevel(savedPosition)
                            Logger.shared.info("[SwiftViewerApp] Window initialized with position: \(savedPosition)")
                        } else {
                            Logger.shared.warning("[SwiftViewerApp] No window available on startup")
                        }
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowManagerRole(.principal)
        .commands {
            MenuCommands()
        }

        Settings {
            SettingsView(settings: settingsManager)
        }
    }
}
