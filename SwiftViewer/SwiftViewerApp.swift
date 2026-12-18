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
    @State private var windowController: WindowController

    private var settingsManager: SettingsManager { container.settingsManager }

    init() {
        let container = DependencyContainer()
        _container = State(initialValue: container)
        let windowController = WindowController()
        let session = ViewerSession(dependencies: container) {
            windowController.screenPixelSize ?? DecodeTarget.fallbackPixelSize
        }
        _session = State(initialValue: session)
        _windowController = State(initialValue: windowController)
        _contentViewModel = State(initialValue: ContentViewModel(
            settingsManager: container.settingsManager,
            windowController: windowController,
            resortGallery: { await session.gallery.refreshWithCurrentSort() }
        ))
        // One viewer window: without this, the tab bar's "+" would open a second window
        // that shares this session and steals the window controller.
        NSWindow.allowsAutomaticWindowTabbing = false
        // Wire the animation-duration provider to the settings once at launch.
        AnimationDurationProvider.configure(with: container.settingsManager)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(session: session, contentViewModel: contentViewModel)
                .windowFullScreenBehavior(.enabled)
                .background(WindowAccessor { windowController.attach($0) })
        }
        .windowStyle(.hiddenTitleBar)
        .windowManagerRole(.principal)
        .commands {
            MenuCommands(viewModel: contentViewModel)
        }

        Settings {
            SettingsView(settings: settingsManager)
        }
    }
}
