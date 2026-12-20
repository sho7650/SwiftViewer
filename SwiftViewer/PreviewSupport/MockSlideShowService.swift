//
//  MockSlideShowService.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

@MainActor
final class MockSlideShowService: SlideShowServiceProtocol {
    var currentInterval: TimeInterval?
    /// How many times a timer was started successfully, so tests can see a restart.
    private(set) var startCount = 0

    /// Test helper: whether a timer is scheduled.
    var isRunning: Bool { mockAction != nil }

    private var mockAction: (@MainActor () -> Void)?
    private var shouldFailStart: Bool = false

    func startTimer(interval: TimeInterval, action: @escaping @MainActor () -> Void) -> Result<Void, SlideShowError> {
        guard !shouldFailStart else {
            return .failure(.invalidInterval(interval))
        }

        // Mirror the production validation so tests cannot rely on intervals the app rejects.
        guard SlideShowService.validIntervalRange.contains(interval) else {
            return .failure(.invalidInterval(interval))
        }

        startCount += 1
        currentInterval = interval
        mockAction = action
        return .success(())
    }
    
    func stopTimer() {
        currentInterval = nil
        mockAction = nil
    }
    
    // Test helpers
    func simulateTimerFire() {
        mockAction?()
    }
    
    func setShouldFailStart(_ shouldFail: Bool) {
        shouldFailStart = shouldFail
    }
}
#endif
