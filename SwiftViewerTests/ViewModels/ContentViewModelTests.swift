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
    var windowController: FakeWindowController!
    var resortCount = 0

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockSettings = makeIsolatedSettings()
            windowController = FakeWindowController()
            resortCount = 0
            sut = makeSUT()
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut = nil
            windowController = nil
            mockSettings = nil
        }
        super.tearDown()
    }

    private func makeSUT() -> ContentViewModel {
        ContentViewModel(
            settingsManager: mockSettings,
            windowController: windowController,
            resortGallery: { [unowned self] in self.resortCount += 1 }
        )
    }

    // MARK: - Initialization

    func test_init_loadsSortTypeFromSettings() {
        mockSettings.sortType = .date(ascending: false)
        let vm = makeSUT()

        XCTAssertEqual(vm.currentSortType, .date(ascending: false))
    }

    func test_init_loadsRepeatFromSettings() {
        mockSettings.repeatEnabled = true
        let vm = makeSUT()

        XCTAssertTrue(vm.isRepeatEnabled)
    }

    func test_init_loadsWindowPositionFromSettings() {
        mockSettings.windowPosition = .alwaysOnTop
        let vm = makeSUT()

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
        let vm = makeSUT()

        XCTAssertEqual(vm.currentDisplayMode, .fill)
    }

    // MARK: - Fullscreen Management

    func test_toggleFullScreen_asksTheWindowToToggle() {
        sut.toggleFullScreen()

        XCTAssertEqual(windowController.fullScreenToggleCount, 1)
    }

    // MARK: - Repeat Management

    func test_isRepeatEnabled_set_persistsToSettings() {
        sut.isRepeatEnabled = true

        XCTAssertTrue(mockSettings.repeatEnabled)
        XCTAssertTrue(sut.isRepeatEnabled)
    }

    func test_isRepeatEnabled_reflectsSettingsWrittenElsewhere() {
        mockSettings.repeatEnabled = true

        XCTAssertTrue(sut.isRepeatEnabled)
    }

    // MARK: - Sort Refresh

    func test_updateSortType_resortsTheLoadedGallery() async {
        await sut.updateSortType(.random).value

        XCTAssertEqual(resortCount, 1)
    }

    // MARK: - Open Folder Request

    func test_requestOpenFolder_raisesRequestUntilHandled() {
        XCTAssertFalse(sut.isFolderPickerRequested)

        sut.requestOpenFolder()
        XCTAssertTrue(sut.isFolderPickerRequested)

        sut.folderPickerRequestHandled()
        XCTAssertFalse(sut.isFolderPickerRequested)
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

    func test_init_appliesSavedWindowPosition() {
        mockSettings.windowPosition = .alwaysOnBottom

        _ = makeSUT()

        XCTAssertEqual(windowController.levels.last, .alwaysOnBottom)
    }

    func test_updateWindowPosition_setsWindowLevel() {
        sut.updateWindowPosition(.alwaysOnTop)

        XCTAssertEqual(windowController.levels.last, .alwaysOnTop)
    }
}
