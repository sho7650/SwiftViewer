//
//  ContentViewModel.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/26.
//

import SwiftUI
import Observation

/// Handles menu commands for the main window.
///
/// Persisted state (sort, display mode, window position, repeat) is owned by
/// `SettingsManager`; the properties here read it through so every view sees one value.
@MainActor
@Observable
final class ContentViewModel {

    // MARK: - State

    var isFullscreen: Bool = false

    var currentSortType: SortType { settingsManager.sortType }
    var currentDisplayMode: DisplayMode { settingsManager.displayMode }
    var currentWindowPosition: WindowPosition { settingsManager.windowPosition }
    var isRepeatEnabled: Bool { settingsManager.repeatEnabled }

    // MARK: - Dependencies

    private let settingsManager: SettingsManager

    // MARK: - Initialization

    init(settingsManager: SettingsManager = DependencyContainer.shared.settingsManager) {
        self.settingsManager = settingsManager
    }

    // MARK: - Sort Management

    func updateSortType(_ sortType: SortType) {
        settingsManager.sortType = sortType
    }

    // MARK: - Display Mode Management

    func updateDisplayMode(_ displayMode: DisplayMode) {
        settingsManager.displayMode = displayMode
    }

    // MARK: - Fullscreen Management

    func toggleFullscreen() {
        isFullscreen.toggle()
    }

    // MARK: - Repeat Management

    func toggleRepeat() {
        settingsManager.repeatEnabled.toggle()
    }

    // MARK: - Window Position Management

    func updateWindowPosition(_ position: WindowPosition) {
        settingsManager.windowPosition = position

        // Apply window level change immediately
        WindowController.shared.setWindowLevel(position)
    }
}
