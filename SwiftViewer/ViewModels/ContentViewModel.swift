//
//  ContentViewModel.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/26.
//

import SwiftUI
import Observation

/// The actions behind the menu bar, and the state its checkmarks show.
///
/// Persisted state (sort, display mode, window position, repeat) is owned by
/// `SettingsManager`; the properties here read it through so every view sees one value.
/// Full-screen state is not kept here: AppKit owns it, and `WindowController` follows it.
@MainActor
@Observable
final class ContentViewModel {

    // MARK: - State

    var currentSortType: SortType { settingsManager.sortType }
    var currentDisplayMode: DisplayMode { settingsManager.displayMode }
    var currentWindowPosition: WindowPosition { settingsManager.windowPosition }

    var isRepeatEnabled: Bool {
        get { settingsManager.repeatEnabled }
        set { settingsManager.repeatEnabled = newValue }
    }

    /// Set by the Open Folder command; the main window shows the folder picker and clears it.
    private(set) var isFolderPickerRequested = false

    // MARK: - Dependencies

    private let settingsManager: SettingsManager
    @ObservationIgnored private let windowController: WindowControlling
    @ObservationIgnored private let resortGallery: @MainActor () async -> Void

    // MARK: - Initialization

    /// - Parameter resortGallery: Re-orders the images already loaded after the sort type changes.
    init(
        settingsManager: SettingsManager,
        windowController: WindowControlling,
        resortGallery: @escaping @MainActor () async -> Void = {}
    ) {
        self.settingsManager = settingsManager
        self.windowController = windowController
        self.resortGallery = resortGallery
        windowController.setLevel(settingsManager.windowPosition)
    }

    // MARK: - Open Folder

    func requestOpenFolder() {
        isFolderPickerRequested = true
    }

    func folderPickerRequestHandled() {
        isFolderPickerRequested = false
    }

    // MARK: - Sort Management

    @discardableResult
    func updateSortType(_ sortType: SortType) -> Task<Void, Never> {
        settingsManager.sortType = sortType
        let resortGallery = self.resortGallery
        return Task { await resortGallery() }
    }

    // MARK: - Display Mode Management

    func updateDisplayMode(_ displayMode: DisplayMode) {
        settingsManager.displayMode = displayMode
    }

    // MARK: - Window

    func toggleFullScreen() {
        windowController.toggleFullScreen()
    }

    func updateWindowPosition(_ position: WindowPosition) {
        settingsManager.windowPosition = position
        windowController.setLevel(position)
    }
}
