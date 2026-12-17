//
//  ContentViewMenuTests.swift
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
final class ContentViewMenuTests: XCTestCase, @unchecked Sendable {
    
    var contentView: ContentView!
    var contentViewModel: ContentViewModel!
    /// Real settings persisted to a test-only suite, never the app's standard defaults.
    var isolatedSettings: SettingsManager!

    private static let suiteName = "SwiftViewerTests.ContentViewMenuTests"
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            UserDefaults().removePersistentDomain(forName: Self.suiteName)
            isolatedSettings = SettingsManager(userDefaults: UserDefaults(suiteName: Self.suiteName)!)
            contentViewModel = ContentViewModel(settingsManager: isolatedSettings)
            contentView = ContentView(
                session: ViewerSession(dependencies: MockDependencyContainer(settingsManager: isolatedSettings)),
                contentViewModel: contentViewModel
            )
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            contentView = nil
            contentViewModel = nil
            isolatedSettings = nil
            UserDefaults().removePersistentDomain(forName: Self.suiteName)
        }
        super.tearDown()
    }
    
    // MARK: - Basic Tests
    
    func test_contentView_initialization() {
        XCTAssertNotNil(contentView)
        XCTAssertNotNil(contentView.body)
    }

    func test_contentView_usesTheInjectedDependencies() {
        XCTAssertTrue(contentView.contentViewModel === contentViewModel)
        XCTAssertTrue(contentView.session.settingsManager === isolatedSettings,
                      "the view must not reach for app-wide settings")
    }
    
    // MARK: - ContentViewModel Tests
    
    func test_updateSortType_updates_contentViewModel() {
        let initialSort = contentViewModel.currentSortType
        
        // Choose a different sort type than the initial one
        let newSort: SortType = switch initialSort {
        case .date(ascending: true):
            .name(ascending: false)
        case .name(ascending: false):
            .size(ascending: true)
        default:
            .date(ascending: false)
        }
        
        // This would be called from the menu
        contentViewModel.updateSortType(newSort)
        
        XCTAssertNotEqual(contentViewModel.currentSortType, initialSort)
        XCTAssertEqual(contentViewModel.currentSortType, newSort)
    }
    
    func test_handleDisplayModeChange_updates_contentViewModel() {
        let initialMode = contentViewModel.currentDisplayMode
        XCTAssertEqual(initialMode, .fit)
        
        contentViewModel.updateDisplayMode(.fill)
        
        XCTAssertNotEqual(contentViewModel.currentDisplayMode, initialMode)
        XCTAssertEqual(contentViewModel.currentDisplayMode, .fill)
    }
    
    func test_toggleFullscreen_updates_contentViewModel() {
        XCTAssertFalse(contentViewModel.isFullscreen)
        
        contentViewModel.toggleFullscreen()
        
        XCTAssertTrue(contentViewModel.isFullscreen)
        
        contentViewModel.toggleFullscreen()
        
        XCTAssertFalse(contentViewModel.isFullscreen)
    }
    
    // MARK: - File Import Tests
    
    func test_contentView_has_fileImporter_modifier() {
        // This is a structural test to ensure the file importer is configured
        let body = contentView.body
        XCTAssertNotNil(body)
        
        // The view should be configured with fileImporter
        // We can't directly test the modifier, but we ensure the view builds
    }
    
    // MARK: - Integration Tests
    
    func test_menu_sort_integration_with_settings() {
        // Get the settings manager
        let settingsManager: SettingsManager = isolatedSettings
        let initialSort = settingsManager.sortType
        
        // Update sort through content view model
        contentViewModel.updateSortType(.size(ascending: false))
        
        // Verify it's persisted in settings
        XCTAssertNotEqual(settingsManager.sortType, initialSort)
        XCTAssertEqual(settingsManager.sortType, .size(ascending: false))
    }
    
    func test_multiple_sort_changes() {
        let sortTypes: [SortType] = [
            .name(ascending: true),
            .name(ascending: false),
            .date(ascending: true),
            .date(ascending: false),
            .size(ascending: true),
            .size(ascending: false),
            .random
        ]
        
        for sortType in sortTypes {
            contentViewModel.updateSortType(sortType)
            XCTAssertEqual(contentViewModel.currentSortType, sortType)
            
            // Verify persistence
            let settingsManager: SettingsManager = isolatedSettings
            XCTAssertEqual(settingsManager.sortType, sortType)
        }
    }
    
    func test_display_mode_changes() {
        let modes: [DisplayMode] = [.fit, .fill]
        
        for mode in modes {
            contentViewModel.updateDisplayMode(mode)
            XCTAssertEqual(contentViewModel.currentDisplayMode, mode)
        }
    }
}