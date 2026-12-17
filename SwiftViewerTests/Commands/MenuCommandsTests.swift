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
            mockSettingsManager = SettingsManager.inMemory()

            // Create content view model with mock settings
            contentViewModel = ContentViewModel(settingsManager: mockSettingsManager)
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
        XCTAssertFalse(contentViewModel.isFullscreen)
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
    
    func test_contentViewModel_toggleFullscreen() {
        XCTAssertFalse(contentViewModel.isFullscreen)
        
        contentViewModel.toggleFullscreen()
        
        XCTAssertTrue(contentViewModel.isFullscreen)
        
        // Toggle again
        contentViewModel.toggleFullscreen()
        XCTAssertFalse(contentViewModel.isFullscreen)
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
        let newContentViewModel = ContentViewModel(settingsManager: mockSettingsManager)
        
        // Should initialize with the saved sort type
        XCTAssertEqual(newContentViewModel.currentSortType, .random)
    }

}
