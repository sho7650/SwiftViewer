//
//  SlideShowService.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import Foundation

@MainActor
protocol SlideShowServiceProtocol {
    var isRunning: Bool { get }
    var currentInterval: TimeInterval? { get }
    
    func startTimer(interval: TimeInterval, action: @escaping @MainActor () -> Void) -> Result<Void, SlideShowError>
    func stopTimer()
}

enum SlideShowError: LocalizedError, Equatable {
    case invalidInterval(TimeInterval)

    var errorDescription: String? {
        switch self {
        case .invalidInterval(let interval):
            let range = SettingsRanges.slideshowInterval
            return "Invalid slideshow interval: \(interval) seconds. "
                + "Please use a value between \(Int(range.lowerBound)) and \(Int(range.upperBound)) seconds."
        }
    }
}

/// Runs the slideshow tick loop.
///
/// The loop is a Task that sleeps for the interval and then runs the action on the main
/// actor. Unlike a default-mode `Timer`, it keeps ticking while a menu is open or the
/// window is being resized. The sleep function is injected so tests can drive ticks
/// without waiting real time.
@MainActor
final class SlideShowService: SlideShowServiceProtocol {

    typealias SleepFunction = @Sendable (Duration) async throws -> Void

    // MARK: - Properties

    /// Accepted timer intervals, shared with the slideshow interval setting.
    static let validIntervalRange: ClosedRange<TimeInterval> = SettingsRanges.slideshowInterval

    private let sleep: SleepFunction
    private var tickTask: Task<Void, Never>?
    private(set) var currentInterval: TimeInterval?
    private let logger = Logger.shared

    var isRunning: Bool {
        tickTask != nil
    }

    // MARK: - Initialization

    init(sleep: @escaping SleepFunction = { try await Task.sleep(for: $0) }) {
        self.sleep = sleep
        logger.debug("SlideShowService initialized")
    }

    isolated deinit {
        tickTask?.cancel()
        logger.debug("SlideShowService deinitialized")
    }

    // MARK: - Public Methods

    func startTimer(interval: TimeInterval, action: @escaping @MainActor () -> Void) -> Result<Void, SlideShowError> {
        guard Self.validIntervalRange.contains(interval) else {
            logger.error("Invalid timer interval: \(interval). \(SlideShowError.invalidInterval(interval).localizedDescription)")
            return .failure(.invalidInterval(interval))
        }

        logger.info("Starting slideshow timer with interval: \(interval)s")
        stopTimer()

        currentInterval = interval
        tickTask = Self.makeTickTask(interval: .seconds(interval), sleep: sleep, action: action)
        return .success(())
    }

    func stopTimer() {
        guard let tickTask else {
            logger.debug("No active timer to stop")
            return
        }

        logger.info("Stopping slideshow timer")
        tickTask.cancel()
        self.tickTask = nil
        currentInterval = nil
    }

    // MARK: - Private Methods

    /// The task captures only the sleep function and the action, never `self`,
    /// so releasing the service runs `deinit`, which cancels the task.
    private static func makeTickTask(
        interval: Duration,
        sleep: @escaping SleepFunction,
        action: @escaping @MainActor () -> Void
    ) -> Task<Void, Never> {
        Task { @MainActor in
            while !Task.isCancelled {
                do {
                    try await sleep(interval)
                } catch {
                    break
                }
                guard !Task.isCancelled else { break }
                Logger.shared.debug("SlideShow timer fired")
                action()
            }
        }
    }
}
