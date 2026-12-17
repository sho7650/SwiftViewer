//
//  SettingsManagerObservationTests.swift
//  SwiftViewerTests
//
//  SwiftUI re-renders only when an observed property changes, so these tests pin
//  that settings changes are visible to observation and survive a new instance.
//

import XCTest
import Observation
import Synchronization
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
// Synchronous setUp/tearDown: the async variants add ~0.2 s per test.
@MainActor
final class SettingsManagerObservationTests: XCTestCase, @unchecked Sendable {

    /// Fixed so test runs reuse one plist instead of leaving a new one each time.
    private static let suiteName = "SwiftViewerTests.SettingsManagerObservationTests"
    private var userDefaults: UserDefaults!
    private var sut: SettingsManager!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            UserDefaults().removePersistentDomain(forName: Self.suiteName)
            userDefaults = UserDefaults(suiteName: Self.suiteName)!
            sut = SettingsManager(userDefaults: userDefaults)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            userDefaults.removePersistentDomain(forName: Self.suiteName)
            sut = nil
            userDefaults = nil
        }
        super.tearDown()
    }

    /// Returns true when `change` mutates something `read` accessed.
    private func changeIsObserved(read: () -> Void, change: () -> Void) -> Bool {
        let observed = Mutex(false)
        withObservationTracking(read, onChange: { observed.withLock { $0 = true } })
        change()
        return observed.withLock { $0 }
    }

    // MARK: - Observation

    func test_blurRadius_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.blurRadius }, change: { sut.blurRadius = 7 })

        XCTAssertTrue(observed)
    }

    func test_blurOpacity_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.blurOpacity }, change: { sut.blurOpacity = 0.8 })

        XCTAssertTrue(observed)
    }

    func test_transitionType_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.transitionType }, change: { sut.transitionType = .zoomIn })

        XCTAssertTrue(observed)
    }

    func test_debugLoggingEnabled_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(
            read: { _ = sut.debugLoggingEnabled },
            change: { sut.debugLoggingEnabled.toggle() }
        )

        XCTAssertTrue(observed)
    }

    func test_slideShowInterval_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.slideShowInterval }, change: { sut.slideShowInterval = 30 })

        XCTAssertTrue(observed)
    }

    func test_displayMode_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.displayMode }, change: { sut.displayMode = .fill })

        XCTAssertTrue(observed)
    }

    func test_repeatEnabled_notifiesObservers_whenChanged() {
        let observed = changeIsObserved(read: { _ = sut.repeatEnabled }, change: { sut.repeatEnabled.toggle() })

        XCTAssertTrue(observed)
    }

    func test_unrelatedSetting_doesNotNotifyBlurRadiusObservers() {
        let observed = changeIsObserved(read: { _ = sut.blurRadius }, change: { sut.autoHideDelay = 9 })

        XCTAssertFalse(observed)
    }

    // MARK: - Persistence round-trip

    func test_changedSettings_areReadBack_byNewInstanceOnSameSuite() {
        sut.blurRadius = 12
        sut.blurOpacity = 0
        sut.transitionType = .blurReplace
        sut.debugLoggingEnabled = true
        sut.slideShowInterval = 60
        sut.sortType = .size(ascending: false)
        sut.animationDurations = [.transition: 1.5]

        let reloaded = SettingsManager(userDefaults: userDefaults)

        XCTAssertEqual(reloaded.blurRadius, 12)
        XCTAssertEqual(reloaded.blurOpacity, 0, "An explicit 0 must not fall back to the default")
        XCTAssertEqual(reloaded.transitionType, .blurReplace)
        XCTAssertTrue(reloaded.debugLoggingEnabled)
        XCTAssertEqual(reloaded.slideShowInterval, 60)
        XCTAssertEqual(reloaded.sortType, .size(ascending: false))
        XCTAssertEqual(reloaded.animationDurations[.transition], 1.5)
    }

    // MARK: - Clamping

    func test_outOfRangeValue_isClampedInMemoryAndInStorage() {
        sut.blurRadius = 500
        sut.cacheCountLimit = 1

        XCTAssertEqual(sut.blurRadius, SettingsRanges.blurRadius.upperBound)
        XCTAssertEqual(userDefaults.double(forKey: SettingsKeys.blurRadius), SettingsRanges.blurRadius.upperBound)
        XCTAssertEqual(sut.cacheCountLimit, SettingsRanges.cacheCountLimit.lowerBound)
        XCTAssertEqual(userDefaults.integer(forKey: SettingsKeys.cacheCountLimit), SettingsRanges.cacheCountLimit.lowerBound)
    }

    func test_outOfRangeStoredValue_isClampedOnLoad() {
        userDefaults.set(999.0, forKey: SettingsKeys.blurRadius)
        userDefaults.set(true, forKey: SettingsKeys.blurRadiusSet)

        let reloaded = SettingsManager(userDefaults: userDefaults)

        XCTAssertEqual(reloaded.blurRadius, SettingsRanges.blurRadius.upperBound)
    }

    func test_clampedValue_isWhatObserversSee() {
        var seen: Double?
        withObservationTracking({ _ = sut.blurRadius }, onChange: {})
        sut.blurRadius = -10
        seen = sut.blurRadius

        XCTAssertEqual(seen, SettingsRanges.blurRadius.lowerBound)
    }

    // MARK: - In-memory helper

    func test_inMemory_startsFromDefaults_andIsIsolatedPerSuite() {
        let first = makeIsolatedSettings(tag: ".first")
        let second = makeIsolatedSettings(tag: ".second")

        first.blurRadius = 3

        XCTAssertEqual(second.blurRadius, SettingsDefaults.blurRadius)
    }

    func test_inMemory_resetsValuesLeftInTheSuite() {
        let suiteName = "SwiftViewerTests.SettingsManagerObservationTests.reset"
        SettingsManager.inMemory(suiteName: suiteName).blurRadius = 3

        let fresh = SettingsManager.inMemory(suiteName: suiteName)

        XCTAssertEqual(fresh.blurRadius, SettingsDefaults.blurRadius)
        SettingsManager.removeInMemoryStore(suiteName: suiteName)
    }
}
