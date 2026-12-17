//
//  ContentViewModelTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/03/13.
//

import XCTest
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class ContentViewModelTests: XCTestCase, @unchecked Sendable {

    var sut: ContentViewModel!
    var mockSettings: SettingsManager!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockSettings = SettingsManager.inMemory()
            sut = ContentViewModel(settingsManager: mockSettings)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut = nil
            mockSettings = nil
        }
        super.tearDown()
    }

    // MARK: - Initialization

    func test_init_loadsSortTypeFromSettings() {
        mockSettings.sortType = .date(ascending: false)
        let vm = ContentViewModel(settingsManager: mockSettings)

        XCTAssertEqual(vm.currentSortType, .date(ascending: false))
    }

    func test_init_loadsRepeatFromSettings() {
        mockSettings.repeatEnabled = true
        let vm = ContentViewModel(settingsManager: mockSettings)

        XCTAssertTrue(vm.isRepeatEnabled)
    }

    func test_init_loadsWindowPositionFromSettings() {
        mockSettings.windowPosition = .alwaysOnTop
        let vm = ContentViewModel(settingsManager: mockSettings)

        XCTAssertEqual(vm.currentWindowPosition, .alwaysOnTop)
    }

    // MARK: - Sort Management

    func test_updateSortType_updatesProperty() {
        sut.updateSortType(.size(ascending: true))

        XCTAssertEqual(sut.currentSortType, .size(ascending: true))
    }

    func test_updateSortType_persistsToSettings() {
        sut.updateSortType(.date(ascending: false))

        XCTAssertEqual(mockSettings.sortType, .date(ascending: false))
    }

    func test_currentSortType_reflectsSettingsWrittenElsewhere() {
        mockSettings.sortType = .random

        XCTAssertEqual(sut.currentSortType, .random)
    }

    // MARK: - Display Mode Management

    func test_updateDisplayMode_updatesProperty() {
        sut.updateDisplayMode(.fill)

        XCTAssertEqual(sut.currentDisplayMode, .fill)
    }

    func test_updateDisplayMode_persistsToSettings() {
        sut.updateDisplayMode(.fill)

        XCTAssertEqual(mockSettings.displayMode, .fill)
    }

    func test_init_loadsDisplayModeFromSettings() {
        mockSettings.displayMode = .fill
        let vm = ContentViewModel(settingsManager: mockSettings)

        XCTAssertEqual(vm.currentDisplayMode, .fill)
    }

    // MARK: - Fullscreen Management

    func test_toggleFullscreen_togglesState() {
        XCTAssertFalse(sut.isFullscreen)

        sut.toggleFullscreen()
        XCTAssertTrue(sut.isFullscreen)

        sut.toggleFullscreen()
        XCTAssertFalse(sut.isFullscreen)
    }

    // MARK: - Repeat Management

    func test_toggleRepeat_togglesState() {
        XCTAssertFalse(sut.isRepeatEnabled)

        sut.toggleRepeat()
        XCTAssertTrue(sut.isRepeatEnabled)

        sut.toggleRepeat()
        XCTAssertFalse(sut.isRepeatEnabled)
    }

    func test_toggleRepeat_persistsToSettings() {
        sut.toggleRepeat()

        XCTAssertTrue(mockSettings.repeatEnabled)
    }

    func test_toggleRepeat_afterSettingsChangedElsewhere_flipsCurrentValue() {
        mockSettings.repeatEnabled = true

        sut.toggleRepeat()

        XCTAssertFalse(mockSettings.repeatEnabled)
        XCTAssertFalse(sut.isRepeatEnabled)
    }

    // MARK: - Window Position Management

    func test_updateWindowPosition_updatesProperty() {
        sut.updateWindowPosition(.alwaysOnTop)

        XCTAssertEqual(sut.currentWindowPosition, .alwaysOnTop)
    }

    func test_updateWindowPosition_persistsToSettings() {
        sut.updateWindowPosition(.alwaysOnBottom)

        XCTAssertEqual(mockSettings.windowPosition, .alwaysOnBottom)
    }
}
