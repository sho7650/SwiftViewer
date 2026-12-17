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
    var mockSettingsManager: MockSettingsManager!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            // Create mock settings manager
            mockSettingsManager = MockSettingsManager()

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
    
    func test_displayMode_enum_has_all_cases() {
        let allCases = DisplayMode.allCases
        XCTAssertEqual(allCases.count, 3)
        XCTAssertTrue(allCases.contains(.fit))
        XCTAssertTrue(allCases.contains(.fill))
        XCTAssertTrue(allCases.contains(.actualSize))
    }
    
    func test_displayMode_raw_values() {
        XCTAssertEqual(DisplayMode.fit.rawValue, "Fit to Window")
        XCTAssertEqual(DisplayMode.fill.rawValue, "Fill Window")
        XCTAssertEqual(DisplayMode.actualSize.rawValue, "Actual Size")
    }
    
    // MARK: - ContentViewModel Tests
    
    func test_contentViewModel_initialization() {
        XCTAssertNotNil(contentViewModel)
        XCTAssertEqual(contentViewModel.currentDisplayMode, .fit)
        XCTAssertFalse(contentViewModel.isFullscreen)
    }
    
    func test_contentViewModel_updateSortType() {
        let expectation = XCTestExpectation(description: "Sort type change notification")
        
        let observer = NotificationCenter.default.addObserver(
            forName: .sortTypeChanged,
            object: nil,
            queue: .main
        ) { notification in
            if let sortType = notification.object as? SortType {
                XCTAssertEqual(sortType, .date(ascending: false))
                expectation.fulfill()
            }
        }
        
        contentViewModel.updateSortType(.date(ascending: false))
        
        XCTAssertEqual(contentViewModel.currentSortType, .date(ascending: false))
        
        wait(for: [expectation], timeout: 1.0)
        NotificationCenter.default.removeObserver(observer)
    }
    
    func test_contentViewModel_updateDisplayMode() {
        let expectation = XCTestExpectation(description: "Display mode change notification")
        
        let observer = NotificationCenter.default.addObserver(
            forName: .displayModeChanged,
            object: nil,
            queue: .main
        ) { notification in
            if let mode = notification.object as? DisplayMode {
                XCTAssertEqual(mode, .fill)
                expectation.fulfill()
            }
        }
        
        contentViewModel.updateDisplayMode(.fill)
        
        XCTAssertEqual(contentViewModel.currentDisplayMode, .fill)
        
        wait(for: [expectation], timeout: 1.0)
        NotificationCenter.default.removeObserver(observer)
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
    
    // MARK: - Notification Tests
    
    func test_notification_names_are_unique() {
        let names: [Notification.Name] = [
            .sortTypeChanged,
            .displayModeChanged,
            .repeatModeChanged,
            .slideShowIntervalChanged
        ]
        
        let uniqueNames = Set(names.map { $0.rawValue })
        XCTAssertEqual(uniqueNames.count, names.count, "Notification names should be unique")
    }
}
