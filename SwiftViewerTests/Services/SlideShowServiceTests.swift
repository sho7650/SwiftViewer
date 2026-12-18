//
//  SlideShowServiceTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/21.
//

import XCTest
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
// The service sleeps through a ManualSleeper, so no test waits real time: each tick is
// released explicitly with `releaseNext()`.
@MainActor
final class SlideShowServiceTests: XCTestCase, @unchecked Sendable {

    var sleeper: ManualSleeper!
    var sut: SlideShowService!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            sleeper = ManualSleeper()
            sut = SlideShowService(sleep: sleeper.sleepFunction)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut.stopTimer()
            sut = nil
            sleeper = nil
        }
        super.tearDown()
    }

    // MARK: - Ticking

    func test_startTimer_callsActionOncePerElapsedInterval() async {
        var callCount = 0
        let result = sut.startTimer(interval: 1.0) { callCount += 1 }
        XCTAssertTrue(result.isSuccess)

        await sleeper.waitForSleepCount(1)
        XCTAssertEqual(callCount, 0, "action must not run before the first interval elapses")

        sleeper.releaseNext()
        await sleeper.waitForSleepCount(2)
        XCTAssertEqual(callCount, 1)

        sleeper.releaseNext()
        await sleeper.waitForSleepCount(3)
        XCTAssertEqual(callCount, 2)
    }

    func test_startTimer_sleepsForTheSpecifiedInterval() async {
        _ = sut.startTimer(interval: 2.5) {}

        await sleeper.waitForSleepCount(1)
        sleeper.releaseNext()
        await sleeper.waitForSleepCount(2)

        XCTAssertEqual(sleeper.requestedDurations, [.seconds(2.5), .seconds(2.5)])
    }

    func test_startTimer_replacesExistingTimer() async {
        var firstTimerCalls = 0
        var secondTimerCalls = 0

        XCTAssertTrue(sut.startTimer(interval: 5.0) { firstTimerCalls += 1 }.isSuccess)
        await sleeper.waitForSleepCount(1)

        XCTAssertTrue(sut.startTimer(interval: 1.0) { secondTimerCalls += 1 }.isSuccess)
        XCTAssertTrue(sut.isRunning)
        XCTAssertEqual(sut.currentInterval, 1.0)

        await sleeper.waitForCancellationCount(1)
        await sleeper.waitForSleepCount(2)
        XCTAssertEqual(sleeper.pendingCount, 1, "only the new timer should still be sleeping")
        XCTAssertEqual(sleeper.requestedDurations.last, .seconds(1.0))

        sleeper.releaseNext()
        await sleeper.waitForSleepCount(3)
        XCTAssertEqual(firstTimerCalls, 0, "the replaced timer must never fire")
        XCTAssertEqual(secondTimerCalls, 1)
    }

    // MARK: - Stopping

    func test_stopTimer_cancelsPendingTick() async {
        var callCount = 0
        _ = sut.startTimer(interval: 1.0) { callCount += 1 }
        await sleeper.waitForSleepCount(1)

        sut.stopTimer()

        await sleeper.waitForCancellationCount(1)
        XCTAssertEqual(sleeper.pendingCount, 0)
        XCTAssertEqual(sleeper.sleepCount, 1, "a stopped timer must not sleep again")
        XCTAssertEqual(callCount, 0)
        XCTAssertFalse(sut.isRunning)
    }

    func test_stopTimer_afterSleepReturns_skipsTheAction() async {
        var callCount = 0
        _ = sut.startTimer(interval: 1.0) { callCount += 1 }
        await sleeper.waitForSleepCount(1)

        // The sleep has returned but the loop has not resumed yet when stop arrives.
        sleeper.releaseNext()
        sut.stopTimer()
        await sleeper.waitForCancellationCount(1)
        for _ in 0..<10 { await Task.yield() }

        XCTAssertEqual(callCount, 0)
        XCTAssertEqual(sleeper.sleepCount, 1)
    }

    func test_stopTimer_canBeCalledWhenNotRunning() {
        sut.stopTimer()
        XCTAssertFalse(sut.isRunning)

        XCTAssertTrue(sut.startTimer(interval: 1.0) {}.isSuccess)
        sut.stopTimer()
        sut.stopTimer()

        XCTAssertFalse(sut.isRunning)
        XCTAssertNil(sut.currentInterval)
    }

    // MARK: - State

    func test_isRunning_returnsCorrectState() {
        XCTAssertFalse(sut.isRunning)

        XCTAssertTrue(sut.startTimer(interval: 1.0) {}.isSuccess)
        XCTAssertTrue(sut.isRunning)

        sut.stopTimer()
        XCTAssertFalse(sut.isRunning)
    }

    func test_currentInterval_returnsCorrectValue() {
        XCTAssertNil(sut.currentInterval)

        XCTAssertTrue(sut.startTimer(interval: 2.5) {}.isSuccess)
        XCTAssertEqual(sut.currentInterval, 2.5)

        sut.stopTimer()
        XCTAssertNil(sut.currentInterval)
    }

    // MARK: - Validation

    func test_startTimer_rejectsIntervalsOutsideValidRange() {
        for interval: TimeInterval in [-1.0, 0, 0.5, 1800.5, 2000.0] {
            let result = sut.startTimer(interval: interval) {}

            guard case .failure(let error) = result else {
                XCTFail("interval \(interval) should be rejected")
                continue
            }
            XCTAssertEqual(error, .invalidInterval(interval))
            XCTAssertFalse(sut.isRunning)
            XCTAssertNil(sut.currentInterval)
        }
        XCTAssertEqual(sleeper.sleepCount, 0)
    }

    func test_startTimer_rejectedInterval_keepsRunningTimer() {
        XCTAssertTrue(sut.startTimer(interval: 3.0) {}.isSuccess)

        XCTAssertFalse(sut.startTimer(interval: 0) {}.isSuccess)

        XCTAssertTrue(sut.isRunning)
        XCTAssertEqual(sut.currentInterval, 3.0)
    }

    func test_startTimer_acceptsValidIntervalRange() {
        for interval: TimeInterval in [1.0, 60.0, 1800.0] {
            XCTAssertTrue(sut.startTimer(interval: interval) {}.isSuccess, "\(interval)s should be valid")
            XCTAssertEqual(sut.currentInterval, interval)
            sut.stopTimer()
        }
    }

    // MARK: - Memory Management

    func test_deinit_cancelsPendingTick() async {
        var callCount = 0
        var service: SlideShowService? = SlideShowService(sleep: sleeper.sleepFunction)
        XCTAssertTrue(service?.startTimer(interval: 1.0) { callCount += 1 }.isSuccess == true)
        await sleeper.waitForSleepCount(1)

        service = nil

        await sleeper.waitForCancellationCount(1)
        XCTAssertNil(service)
        XCTAssertEqual(sleeper.pendingCount, 0)
        XCTAssertEqual(callCount, 0)
    }

    // MARK: - Real clock smoke test

    func test_defaultSleep_firesWithRealClock() async {
        let realService = SlideShowService()
        let fired = expectation(description: "action fired on the real clock")

        _ = realService.startTimer(interval: SlideShowService.validIntervalRange.lowerBound) {
            fired.fulfill()
        }

        await fulfillment(of: [fired], timeout: 3.0)
        realService.stopTimer()
    }
}

// MARK: - Result Extension for Tests

private extension Result {
    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}
