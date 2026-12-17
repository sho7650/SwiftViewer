//
//  AutoHideControlsManagerTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/03/13.
//

import XCTest
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class AutoHideControlsManagerStandaloneTests: XCTestCase, @unchecked Sendable {

    var sut: AutoHideControlsManager!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            sut = AutoHideControlsManager(imageGalleryViewModel: nil)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut.cleanupTimer()
            sut = nil
        }
        super.tearDown()
    }

    // MARK: - Initial State

    func test_initialState_controlsAreVisible() {
        XCTAssertTrue(sut.areControlsVisible)
    }

    // MARK: - Show/Hide

    func test_hideControlsImmediately_hidesControls() {
        sut.hideControlsImmediately()

        XCTAssertFalse(sut.areControlsVisible)
    }

    func test_showControlsAndResetTimer_showsControls() {
        sut.hideControlsImmediately()
        XCTAssertFalse(sut.areControlsVisible)

        sut.showControlsAndResetTimer()

        XCTAssertTrue(sut.areControlsVisible)
    }

    // MARK: - Activity Registration

    func test_registerActivity_showsControls() {
        sut.hideControlsImmediately()

        sut.registerActivity()

        XCTAssertTrue(sut.areControlsVisible)
    }

    func test_registerActivity_updatesLastActivityTime() {
        let timeBefore = sut.lastActivityTime

        // Small delay to ensure different timestamp
        Thread.sleep(forTimeInterval: 0.01)
        sut.registerActivity()

        XCTAssertGreaterThan(sut.lastActivityTime, timeBefore)
    }

    // MARK: - Auto-Hide Conditions

    func test_shouldAllowAutoHide_noViewModels_returnsTrue() {
        let manager = AutoHideControlsManager(imageGalleryViewModel: nil)

        XCTAssertTrue(manager.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_galleryLoading_returnsFalse() {
        let mockDeps = MockDependencyContainer()
        let galleryVM = ImageGalleryViewModel(dependencies: mockDeps)
        galleryVM.isLoading = true

        let manager = AutoHideControlsManager(imageGalleryViewModel: galleryVM)

        XCTAssertFalse(manager.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_galleryHasError_returnsFalse() {
        let mockDeps = MockDependencyContainer()
        let galleryVM = ImageGalleryViewModel(dependencies: mockDeps)
        galleryVM.errorMessage = "Test error"

        let manager = AutoHideControlsManager(imageGalleryViewModel: galleryVM)

        XCTAssertFalse(manager.shouldAllowAutoHide())
    }

    // MARK: - Mock

    func test_mockAutoHide_tracksRegisterActivityCalls() {
        let mock = MockAutoHideControlsManager(imageGalleryViewModel: nil)

        mock.registerActivity()
        mock.registerActivity()
        mock.registerActivity()

        XCTAssertEqual(mock.registerActivityCallCount, 3)
    }

    func test_mockAutoHide_simulateTimerFire_hidesWhenAllowed() {
        let mock = MockAutoHideControlsManager(imageGalleryViewModel: nil)
        mock.mockShouldAllowAutoHide = true

        mock.simulateTimerFire()

        XCTAssertFalse(mock.areControlsVisible)
        XCTAssertEqual(mock.hideTimerFireCount, 1)
    }

    func test_mockAutoHide_simulateTimerFire_doesNotHideWhenDisallowed() {
        let mock = MockAutoHideControlsManager(imageGalleryViewModel: nil)
        mock.mockShouldAllowAutoHide = false

        mock.simulateTimerFire()

        XCTAssertTrue(mock.areControlsVisible)
    }

}
