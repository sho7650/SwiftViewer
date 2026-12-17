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
// The hide delay sleeps through a ManualSleeper, so no test waits real time.
@MainActor
final class AutoHideControlsManagerTests: XCTestCase, @unchecked Sendable {

    var settings: SettingsManager!
    var sleeper: ManualSleeper!
    var sut: AutoHideControlsManager!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            settings = makeIsolatedSettings()
            sleeper = ManualSleeper()
            sut = makeManager(gallery: nil)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut.cleanupTimer()
            sut = nil
            sleeper = nil
            settings = nil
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

    // MARK: - Hide Timer

    func test_controlsHide_afterTheConfiguredDelayElapses() async {
        settings.autoHideDelay = 7

        sut.showControlsAndResetTimer()
        await sleeper.waitForSleepCount(1)
        XCTAssertTrue(sut.areControlsVisible, "controls stay visible until the delay elapses")
        XCTAssertEqual(sleeper.requestedDurations, [.seconds(7)])

        sleeper.releaseNext()
        await waitUntil { !self.sut.areControlsVisible }

        XCTAssertFalse(sut.areControlsVisible)
    }

    func test_registerActivity_restartsTheDelay() async {
        sut.showControlsAndResetTimer()
        await sleeper.waitForSleepCount(1)

        sut.registerActivity()

        await sleeper.waitForCancellationCount(1)
        await sleeper.waitForSleepCount(2)
        XCTAssertEqual(sleeper.pendingCount, 1, "only the new delay should still be running")
        XCTAssertTrue(sut.areControlsVisible)
    }

    func test_cleanupTimer_cancelsThePendingHide() async {
        sut.showControlsAndResetTimer()
        await sleeper.waitForSleepCount(1)

        sut.cleanupTimer()

        await sleeper.waitForCancellationCount(1)
        XCTAssertEqual(sleeper.pendingCount, 0)
        XCTAssertTrue(sut.areControlsVisible)
    }

    func test_noDelayStarts_whileGalleryIsLoading() async {
        let gallery = makeGallery()
        gallery.isLoading = true
        let manager = makeManager(gallery: gallery)

        manager.showControlsAndResetTimer()
        await settle()

        XCTAssertEqual(sleeper.sleepCount, 0)
        XCTAssertTrue(manager.areControlsVisible)
    }

    func test_controlsStayVisible_whenGalleryStartsLoadingDuringTheDelay() async {
        let gallery = makeGallery()
        let manager = makeManager(gallery: gallery)
        manager.showControlsAndResetTimer()
        await sleeper.waitForSleepCount(1)

        gallery.isLoading = true
        sleeper.releaseNext()
        await settle()

        XCTAssertTrue(manager.areControlsVisible)
    }

    // MARK: - Auto-Hide Conditions

    func test_shouldAllowAutoHide_noViewModels_returnsTrue() {
        XCTAssertTrue(sut.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_galleryLoading_returnsFalse() {
        let galleryVM = makeGallery()
        galleryVM.isLoading = true

        let manager = makeManager(gallery: galleryVM)

        XCTAssertFalse(manager.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_galleryHasError_returnsFalse() {
        let galleryVM = makeGallery()
        galleryVM.errorMessage = "Test error"

        let manager = makeManager(gallery: galleryVM)

        XCTAssertFalse(manager.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_galleryInNormalState_returnsTrue() {
        let manager = makeManager(gallery: makeGallery())

        XCTAssertTrue(manager.shouldAllowAutoHide())
    }

    func test_shouldAllowAutoHide_followsLiveGalleryState() {
        let galleryVM = makeGallery()
        let manager = makeManager(gallery: galleryVM)
        XCTAssertTrue(manager.shouldAllowAutoHide())

        galleryVM.isLoading = true
        XCTAssertFalse(manager.shouldAllowAutoHide(), "loading blocks auto-hide")

        galleryVM.isLoading = false
        galleryVM.errorMessage = "Error"
        XCTAssertFalse(manager.shouldAllowAutoHide(), "an error blocks auto-hide")

        galleryVM.errorMessage = nil
        XCTAssertTrue(manager.shouldAllowAutoHide())
    }

    // MARK: - Hide If Allowed

    func test_hideControlsIfAllowed_hidesControls_whenAllowed() {
        sut.showControlsAndResetTimer()

        sut.hideControlsIfAllowed()

        XCTAssertFalse(sut.areControlsVisible)
    }

    func test_hideControlsIfAllowed_keepsControlsVisible_whenNotAllowed() {
        let galleryVM = makeGallery()
        galleryVM.isLoading = true
        let manager = makeManager(gallery: galleryVM)
        manager.showControlsAndResetTimer()

        manager.hideControlsIfAllowed()

        XCTAssertTrue(manager.areControlsVisible)
    }

    // MARK: - Helpers

    private func makeManager(gallery: ImageGalleryViewModel?) -> AutoHideControlsManager {
        AutoHideControlsManager(
            imageGalleryViewModel: gallery,
            settingsManager: settings,
            sleep: sleeper.sleepFunction
        )
    }

    private func makeGallery() -> ImageGalleryViewModel {
        ImageGalleryViewModel(dependencies: MockDependencyContainer(settingsManager: settings))
    }

    private static let maxYieldTurns = 1_000

    /// Gives every task already queued on the main actor a chance to run to completion.
    private func settle() async {
        for _ in 0..<Self.maxYieldTurns / 10 {
            await Task.yield()
        }
    }

    /// Yields to the main actor until `condition` holds, failing after a bounded number of turns.
    private func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        var turns = 0
        while !condition() && turns < Self.maxYieldTurns {
            await Task.yield()
            turns += 1
        }
        XCTAssertTrue(condition(), "condition not met", file: file, line: line)
    }
}
