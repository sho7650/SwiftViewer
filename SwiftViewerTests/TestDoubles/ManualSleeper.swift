//
//  ManualSleeper.swift
//  SwiftViewerTests
//
//  A sleep function for SlideShowService that never waits real time: each call
//  suspends until the test releases it with `releaseNext()`, or until the
//  sleeping task is cancelled (then it throws CancellationError, like Task.sleep).
//

import Foundation

@MainActor
final class ManualSleeper {

    /// Durations passed to `sleep(for:)`, in call order.
    private(set) var requestedDurations: [Duration] = []
    /// How many sleeps ended because their task was cancelled.
    private(set) var cancellationCount = 0

    private var pending: [(id: Int, continuation: CheckedContinuation<Void, Error>)] = []
    private var nextID = 0
    private var conditionWaiters: [(condition: () -> Bool, continuation: CheckedContinuation<Void, Never>)] = []

    var sleepCount: Int { requestedDurations.count }
    var pendingCount: Int { pending.count }

    /// The function to inject into `SlideShowService(sleep:)`.
    nonisolated var sleepFunction: @Sendable (Duration) async throws -> Void {
        { [self] duration in try await self.sleep(for: duration) }
    }

    func sleep(for duration: Duration) async throws {
        let id = nextID
        nextID += 1
        requestedDurations.append(duration)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pending.append((id, continuation))
                notifyWaiters()
            }
        } onCancel: {
            Task { @MainActor in self.cancel(id: id) }
        }
    }

    /// Lets the oldest pending sleep return normally.
    func releaseNext() {
        guard !pending.isEmpty else {
            preconditionFailure("releaseNext() called with no pending sleep")
        }
        pending.removeFirst().continuation.resume()
    }

    /// Suspends until `sleepCount` reaches `count`.
    func waitForSleepCount(_ count: Int) async {
        await waitUntil { self.sleepCount >= count }
    }

    /// Suspends until `cancellationCount` reaches `count`.
    func waitForCancellationCount(_ count: Int) async {
        await waitUntil { self.cancellationCount >= count }
    }

    // MARK: - Private

    private func cancel(id: Int) {
        cancellationCount += 1
        if let index = pending.firstIndex(where: { $0.id == id }) {
            pending.remove(at: index).continuation.resume(throwing: CancellationError())
        }
        notifyWaiters()
    }

    private func waitUntil(_ condition: @escaping () -> Bool) async {
        guard !condition() else { return }
        await withCheckedContinuation { continuation in
            conditionWaiters.append((condition, continuation))
        }
    }

    private func notifyWaiters() {
        let met = conditionWaiters.filter { $0.condition() }
        conditionWaiters = conditionWaiters.filter { !$0.condition() }
        met.forEach { $0.continuation.resume() }
    }
}
