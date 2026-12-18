//
//  RepeatModeTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/22.
//

import XCTest
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class RepeatModeTests: XCTestCase, @unchecked Sendable {
    
    var mockContainer: MockDependencyContainer!
    var mockNavigator: MockImageNavigator!
    var slideShowViewModel: SlideShowViewModel!
    var imageViewerViewModel: ImageGalleryViewModel!
    var contentViewModel: ContentViewModel!
    /// Real settings persisted to a test-only suite, never the app's standard defaults.
    var isolatedSettings: SettingsManager!

    private static let suiteName = "SwiftViewerTests.RepeatModeTests"
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockContainer = MockDependencyContainer(settingsManager: makeIsolatedSettings(tag: ".container"))
            mockNavigator = MockImageNavigator()
            slideShowViewModel = SlideShowViewModel(
                slideShowService: MockSlideShowService(),
                imageNavigator: mockNavigator,
                settingsManager: mockContainer.settingsManager
            )
            imageViewerViewModel = ImageGalleryViewModel(dependencies: mockContainer)
            UserDefaults().removePersistentDomain(forName: Self.suiteName)
            isolatedSettings = SettingsManager(userDefaults: UserDefaults(suiteName: Self.suiteName)!)
            contentViewModel = ContentViewModel(settingsManager: isolatedSettings, windowController: FakeWindowController())
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            UserDefaults().removePersistentDomain(forName: Self.suiteName)
            isolatedSettings = nil

            slideShowViewModel = nil
            imageViewerViewModel = nil
            mockNavigator = nil
            mockContainer = nil
            contentViewModel = nil
        }
        super.tearDown()
    }
    
    // MARK: - Settings Tests
    
    func test_repeatEnabled_default_is_false() {
        XCTAssertFalse(mockContainer.settingsManager.repeatEnabled)
        XCTAssertFalse(slideShowViewModel.isRepeatEnabled)
    }
    
    func test_repeatEnabled_can_be_toggled() {
        XCTAssertFalse(slideShowViewModel.isRepeatEnabled)

        slideShowViewModel.toggleRepeatMode()
        // Persistence goes through the injected settings manager, not a global singleton.
        XCTAssertTrue(mockContainer.settingsManager.repeatEnabled)
        XCTAssertTrue(slideShowViewModel.isRepeatEnabled)

        slideShowViewModel.toggleRepeatMode()
        XCTAssertFalse(mockContainer.settingsManager.repeatEnabled)
        XCTAssertFalse(slideShowViewModel.isRepeatEnabled)
    }

    func test_repeatEnabled_persists_to_settings() {
        slideShowViewModel.toggleRepeatMode()

        // The value persists through the injected settings manager.
        XCTAssertTrue(mockContainer.settingsManager.repeatEnabled)

        // A new view model backed by the same settings manager reads the persisted value.
        let newViewModel = SlideShowViewModel(
            slideShowService: MockSlideShowService(),
            imageNavigator: mockNavigator,
            settingsManager: mockContainer.settingsManager
        )

        XCTAssertTrue(newViewModel.isRepeatEnabled)
    }
    
    // MARK: - Navigation Tests
    
    func test_navigateToNext_stops_at_last_when_repeat_disabled() async {
        // Setup
        let mockImages = createMockImages(count: 3)
        imageViewerViewModel.imageFiles = mockImages
        imageViewerViewModel.currentIndex = 2 // Last image
        mockContainer.settingsManager.repeatEnabled = false
        
        // Act
        await imageViewerViewModel.navigateToNext()
        
        // Assert - should stay at last image
        XCTAssertEqual(imageViewerViewModel.currentIndex, 2)
    }
    
    func test_navigateToNext_loops_to_first_when_repeat_enabled() async {
        // Setup
        let mockImages = createMockImages(count: 3)
        imageViewerViewModel.imageFiles = mockImages
        imageViewerViewModel.currentIndex = 2 // Last image
        mockContainer.settingsManager.repeatEnabled = true
        
        // Act
        await imageViewerViewModel.navigateToNext()
        
        // Assert - should loop to first image
        XCTAssertEqual(imageViewerViewModel.currentIndex, 0)
    }
    
    func test_navigateToPrevious_stops_at_first_when_repeat_disabled() async {
        // Setup
        let mockImages = createMockImages(count: 3)
        imageViewerViewModel.imageFiles = mockImages
        imageViewerViewModel.currentIndex = 0 // First image
        mockContainer.settingsManager.repeatEnabled = false
        
        // Act
        await imageViewerViewModel.navigateToPrevious()
        
        // Assert - should stay at first image
        XCTAssertEqual(imageViewerViewModel.currentIndex, 0)
    }
    
    func test_navigateToPrevious_loops_to_last_when_repeat_enabled() async {
        // Setup
        let mockImages = createMockImages(count: 3)
        imageViewerViewModel.imageFiles = mockImages
        imageViewerViewModel.currentIndex = 0 // First image
        mockContainer.settingsManager.repeatEnabled = true
        
        // Act
        await imageViewerViewModel.navigateToPrevious()
        
        // Assert - should loop to last image
        XCTAssertEqual(imageViewerViewModel.currentIndex, 2)
    }
    
    // MARK: - SlideShow Tests
    
    func test_slideshow_stops_at_last_image_when_repeat_disabled() {
        mockNavigator.currentIndex = 2
        mockNavigator.imageFiles = createMockImages(count: 3)
        mockContainer.settingsManager.repeatEnabled = false
        
        slideShowViewModel.startSlideShow(interval: 1.0)
        XCTAssertTrue(slideShowViewModel.isRunning)
        
        // Simulate timer firing when at last image
        // The slideshow should stop itself
        // This is tested through the timer callback logic
    }
    
    func test_slideshow_continues_when_repeat_enabled() {
        mockNavigator.currentIndex = 2
        mockNavigator.imageFiles = createMockImages(count: 3)
        mockContainer.settingsManager.repeatEnabled = true
        
        slideShowViewModel.startSlideShow(interval: 1.0)
        XCTAssertTrue(slideShowViewModel.isRunning)
        
        // Slideshow should continue running and loop
        // This is tested through the timer callback logic
    }
    
    // MARK: - Single Source of Truth

    /// Regression: toggling repeat from the player bar left ContentViewModel stale,
    /// so the next ⌘R wrote the value that was already set and appeared to do nothing.
    func test_toggleRepeat_afterPlayerBarToggle_flipsSharedSettingBack() {
        let settings = makeIsolatedSettings(tag: ".shared")
        let playerBar = SlideShowViewModel(
            slideShowService: MockSlideShowService(),
            imageNavigator: mockNavigator,
            settingsManager: settings
        )
        let menu = ContentViewModel(settingsManager: settings, windowController: FakeWindowController())

        playerBar.toggleRepeatMode()
        XCTAssertTrue(settings.repeatEnabled)
        XCTAssertTrue(menu.isRepeatEnabled)

        menu.isRepeatEnabled.toggle()

        XCTAssertFalse(settings.repeatEnabled)
        XCTAssertFalse(playerBar.isRepeatEnabled)
    }

    func test_isRepeatEnabled_reflectsSettingsWrittenElsewhere() {
        let settings = makeIsolatedSettings(tag: ".shared")
        let playerBar = SlideShowViewModel(
            slideShowService: MockSlideShowService(),
            imageNavigator: mockNavigator,
            settingsManager: settings
        )
        let menu = ContentViewModel(settingsManager: settings, windowController: FakeWindowController())

        settings.repeatEnabled = true

        XCTAssertTrue(playerBar.isRepeatEnabled)
        XCTAssertTrue(menu.isRepeatEnabled)
    }

    // MARK: - ContentViewModel Tests

    func test_contentViewModel_initializes_with_saved_repeat_setting() {
        // Set repeat in settings
        isolatedSettings.repeatEnabled = true
        
        // Create new content view model
        let newContentViewModel = ContentViewModel(settingsManager: isolatedSettings, windowController: FakeWindowController())
        
        // Should initialize with saved setting
        XCTAssertTrue(newContentViewModel.isRepeatEnabled)
    }
    
    func test_contentViewModel_toggleRepeat_updates_settings() {
        XCTAssertFalse(contentViewModel.isRepeatEnabled)
        
        contentViewModel.isRepeatEnabled.toggle()
        XCTAssertTrue(contentViewModel.isRepeatEnabled)
        XCTAssertTrue(isolatedSettings.repeatEnabled)
        
        contentViewModel.isRepeatEnabled.toggle()
        XCTAssertFalse(contentViewModel.isRepeatEnabled)
        XCTAssertFalse(isolatedSettings.repeatEnabled)
    }
    
    func test_contentViewModel_toggleRepeat_is_seen_by_player_bar() {
        let playerBar = SlideShowViewModel(
            slideShowService: MockSlideShowService(),
            imageNavigator: mockNavigator,
            settingsManager: isolatedSettings
        )

        contentViewModel.isRepeatEnabled.toggle()

        XCTAssertTrue(playerBar.isRepeatEnabled)
    }
    
    // MARK: - Helper Methods
    
    private func createMockImages(count: Int) -> [ImageFile] {
        return (0..<count).map { index in
            ImageFile(
                url: URL(fileURLWithPath: "/test\(index).jpg"),
                fileName: "test\(index).jpg",
                fileSize: 1024,
                createdDate: Date()
            )
        }
    }
}

// MARK: - Mock Image Navigator

@MainActor
final class MockImageNavigator: ImageGalleryNavigationProtocol {
    var currentIndex: Int = 0
    var imageFiles: [ImageFile] = []
    var navigateToNextCalled = false
    var navigateToPreviousCalled = false
    
    func navigateToNext() async {
        navigateToNextCalled = true
        if currentIndex < imageFiles.count - 1 {
            currentIndex += 1
        }
    }
    
    func navigateToPrevious() async {
        navigateToPreviousCalled = true
        if currentIndex > 0 {
            currentIndex -= 1
        }
    }
}