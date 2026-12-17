//
//  MenuCommandsTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/22.
//

import XCTest
import SwiftUI
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class MenuCommandsTests: XCTestCase, @unchecked Sendable {
    
    var contentViewModel: ContentViewModel!
    var mockSettingsManager: SettingsManager!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            // Create mock settings manager
            mockSettingsManager = makeIsolatedSettings()

            // Create content view model with mock settings
            contentViewModel = ContentViewModel(settingsManager: mockSettingsManager, windowController: FakeWindowController())
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            contentViewModel = nil
            mockSettingsManager = nil
        }
        super.tearDown()
    }
    
    // MARK: - Display Mode Tests
    
    func test_displayMode_enum_has_fit_and_fill_only() {
        XCTAssertEqual(DisplayMode.allCases, [.fit, .fill])
    }
    
    func test_displayMode_raw_values_are_stable_storage_keys() {
        XCTAssertEqual(DisplayMode.fit.rawValue, "fit")
        XCTAssertEqual(DisplayMode.fill.rawValue, "fill")
    }

    func test_displayMode_display_names() {
        XCTAssertEqual(DisplayMode.fit.displayName, "Fit to Window")
        XCTAssertEqual(DisplayMode.fill.displayName, "Fill Window")
    }
    
    // MARK: - ContentViewModel Tests
    
    func test_contentViewModel_initialization() {
        XCTAssertNotNil(contentViewModel)
        XCTAssertEqual(contentViewModel.currentDisplayMode, .fit)
    }
    
    func test_contentViewModel_updateSortType() {
        contentViewModel.updateSortType(.date(ascending: false))
        
        XCTAssertEqual(contentViewModel.currentSortType, .date(ascending: false))
        XCTAssertEqual(mockSettingsManager.sortType, .date(ascending: false))
    }
    
    func test_contentViewModel_updateDisplayMode() {
        contentViewModel.updateDisplayMode(.fill)
        
        XCTAssertEqual(contentViewModel.currentDisplayMode, .fill)
        XCTAssertEqual(mockSettingsManager.displayMode, .fill)
    }
    
    // MARK: - Sort Type Integration Tests
    
    func test_contentViewModel_sortType_persists_to_settings() {
        // Update sort type
        contentViewModel.updateSortType(.size(ascending: true))
        
        // Verify it was persisted to mock settings
        XCTAssertEqual(mockSettingsManager.sortType, .size(ascending: true))
    }
    
    func test_contentViewModel_initializes_with_saved_sortType() {
        // Set a sort type in mock settings
        mockSettingsManager.sortType = .random
        
        // Create new content view model
        let newContentViewModel = ContentViewModel(settingsManager: mockSettingsManager, windowController: FakeWindowController())
        
        // Should initialize with the saved sort type
        XCTAssertEqual(newContentViewModel.currentSortType, .random)
    }


    // MARK: - Menu Selection

    private final class Box<Value> {
        var value: Value
        init(_ value: Value) { self.value = value }
    }

    private func binding<Value>(_ box: Box<Value>) -> Binding<Value> {
        Binding(get: { box.value }, set: { box.value = $0 })
    }

    func test_menuSelection_isOnOnlyForSelectedValue() {
        let selection = binding(Box(SortType.random))

        XCTAssertTrue(MenuSelection.isSelected(SortType.random, in: selection).wrappedValue)
        XCTAssertFalse(MenuSelection.isSelected(SortType.name(ascending: true), in: selection).wrappedValue)
    }

    func test_menuSelection_choosingAnItem_selectsItsValue() {
        let box = Box(DisplayMode.fit)

        MenuSelection.isSelected(DisplayMode.fill, in: binding(box)).wrappedValue = true

        XCTAssertEqual(box.value, .fill)
    }

    func test_menuSelection_choosingTheSelectedItemAgain_keepsItSelected() {
        let box = Box(WindowPosition.alwaysOnTop)

        MenuSelection.isSelected(WindowPosition.alwaysOnTop, in: binding(box)).wrappedValue = false

        XCTAssertEqual(box.value, .alwaysOnTop)
    }

    func test_menuSelection_drivesViewModelWindowPosition() {
        let windowController = FakeWindowController()
        let viewModel = ContentViewModel(settingsManager: mockSettingsManager, windowController: windowController)
        let selection = Binding(
            get: { viewModel.currentWindowPosition },
            set: { viewModel.updateWindowPosition($0) }
        )

        MenuSelection.isSelected(WindowPosition.alwaysOnBottom, in: selection).wrappedValue = true

        XCTAssertEqual(mockSettingsManager.windowPosition, .alwaysOnBottom)
        XCTAssertEqual(windowController.levels.last, .alwaysOnBottom)
    }
}
