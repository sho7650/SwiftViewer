//
//  ImagePipeline.swift
//  SwiftViewer
//
//  Actor-isolated image cache + preloader over ImageIO downsampling.
//

import Foundation
import CoreGraphics

/// Decodes one image for a target. Injected so tests can control timing and count decodes.
typealias ImageDecoder = @Sendable (URL, DecodeTarget) async throws -> DecodedImage

/// Boxes a `CGImage` so it can be stored in `NSCache`, which requires class values.
private final class CGImageBox {
    let image: CGImage
    let cost: Int

    init(_ image: CGImage) {
        self.image = image
        self.cost = image.width * image.height * 4 // bytes for RGBA
    }
}

/// Caches decoded images and shares one decode between concurrent requests for the same image.
///
/// Cancellation: each caller waits on its own continuation, so a cancelled caller returns
/// at once with `CancellationError`. When the last caller waiting on a decode is cancelled,
/// the decode is dropped: taken out of the queue if it has not started, cancelled if it has,
/// and its result, if it still arrives, is discarded rather than cached.
///
/// Scheduling: at most `maxConcurrentDecodes` decodes run at once, display requests at most
/// `maxDisplayDecodes` of them and preloads at most `maxPreloadDecodes`, so a preload can never
/// take the last slot from the image on screen. Waiting display requests start newest first.
/// A slot is freed only when its decode really ends (ImageIO cannot stop a decode midway),
/// so a held arrow key keeps at most a couple of decodes busy instead of one per image passed.
actor ImagePipeline: ImagePipelineProtocol {
    /// One wanted decode, queued or running, and the callers waiting for it.
    private struct Request {
        let id: Int
        let url: URL
        let target: DecodeTarget
        var priority: TaskPriority
        /// `nil` while queued.
        var task: Task<Void, Never>?
        var waiters: [Int: CheckedContinuation<DecodedImage, Error>] = [:]
    }

    static let imageIODecoder: ImageDecoder = { url, target in
        try Task.checkCancellation()
        return DecodedImage(cgImage: try ImageDownsampler.downsample(url: url, target: target))
    }

    private static let displayPriority = TaskPriority.userInitiated
    private static let preloadPriority = TaskPriority.utility

    private let maxConcurrentDecodes = 4
    private let maxDisplayDecodes = 2
    private let maxPreloadDecodes = 3
    /// Preload requests handed to the decode queue at a time.
    private let preloadBatchSize = 4

    private let cache = NSCache<NSString, CGImageBox>()
    private let decode: ImageDecoder
    /// Wanted decodes by cache key.
    private var requests: [String: Request] = [:]
    /// Decodes whose task is still running, by request id, with the priority they started at.
    /// Includes decodes nobody wants any more until they actually finish.
    private var runningDecodes: [Int: TaskPriority] = [:]
    private var nextID = 0

    /// - Parameters:
    ///   - memoryLimitPercentage: share of physical memory the cache may use (1–50).
    ///   - countLimit: maximum number of cached images.
    ///   - decoder: decodes one image; production uses ImageIO.
    init(memoryLimitPercentage: Double, countLimit: Int, decoder: @escaping ImageDecoder = imageIODecoder) {
        let fraction = max(1.0, min(50.0, memoryLimitPercentage)) / 100.0
        cache.totalCostLimit = Int(Double(ProcessInfo.processInfo.physicalMemory) * fraction)
        cache.countLimit = max(1, countLimit)
        self.decode = decoder
    }

    // MARK: - Diagnostics (used by tests)

    /// Decodes still wanted by someone, queued or running.
    var inFlightDecodeCount: Int { requests.count }

    /// Decode tasks actually running, wanted or not.
    var runningDecodeCount: Int { runningDecodes.count }

    /// Callers waiting on in-flight decodes.
    var waiterCount: Int { requests.values.reduce(0) { $0 + $1.waiters.count } }

    // MARK: - ImagePipelineProtocol

    func image(for url: URL, target: DecodeTarget) async throws -> DecodedImage {
        try await image(for: url, target: target, priority: Self.displayPriority)
    }

    func preload(_ urls: [URL], target: DecodeTarget) async {
        let pending = urls.filter { cache.object(forKey: Self.cacheKey(url: $0, target: target) as NSString) == nil }
        guard !pending.isEmpty else { return }

        for batch in pending.chunked(into: preloadBatchSize) {
            if Task.isCancelled { return }
            await withTaskGroup(of: Void.self) { group in
                for url in batch {
                    group.addTask {
                        // A failed preload is not an error yet: it is reported if the user navigates there.
                        _ = try? await self.image(for: url, target: target, priority: Self.preloadPriority)
                    }
                }
            }
        }
    }

    func reset() {
        let dropped = requests.values
        requests.removeAll()
        for request in dropped {
            request.task?.cancel()
            for waiter in request.waiters.values {
                waiter.resume(throwing: CancellationError())
            }
        }
        cache.removeAllObjects()
    }

    // MARK: - Requests

    private func image(for url: URL, target: DecodeTarget, priority: TaskPriority) async throws -> DecodedImage {
        let key = Self.cacheKey(url: url, target: target)
        if let cached = cache.object(forKey: key as NSString) {
            return DecodedImage(cgImage: cached.image)
        }
        try Task.checkCancellation()

        let waiterID = makeID()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                addWaiter(continuation, id: waiterID, key: key, url: url, target: target, priority: priority)
            }
        } onCancel: {
            Task { await self.cancelWaiter(waiterID, key: key) }
        }
    }

    private func addWaiter(
        _ continuation: CheckedContinuation<DecodedImage, Error>,
        id waiterID: Int,
        key: String,
        url: URL,
        target: DecodeTarget,
        priority: TaskPriority
    ) {
        // Cancelled between the cache check and here: never register, so nothing can leak.
        guard !Task.isCancelled else {
            continuation.resume(throwing: CancellationError())
            return
        }
        var request = requests[key] ?? Request(id: makeID(), url: url, target: target, priority: priority)
        if priority > request.priority {
            // A display request joined a preload: queue it, or let it run, at display priority.
            request.priority = priority
            request.task?.escalatePriority(to: priority)
        }
        request.waiters[waiterID] = continuation
        requests[key] = request
        startQueuedDecodes()
    }

    private func cancelWaiter(_ waiterID: Int, key: String) {
        guard var request = requests[key],
              let waiter = request.waiters.removeValue(forKey: waiterID) else { return }
        waiter.resume(throwing: CancellationError())

        if request.waiters.isEmpty {
            request.task?.cancel()
            requests[key] = nil
            startQueuedDecodes()
        } else {
            requests[key] = request
        }
    }

    // MARK: - Decoding

    /// Starts queued decodes while slots are free: display before preload, newest first.
    private func startQueuedDecodes() {
        while let key = nextStartableKey() {
            startDecode(forKey: key)
        }
    }

    private func nextStartableKey() -> String? {
        guard runningDecodes.count < maxConcurrentDecodes else { return nil }
        return requests
            .filter { $0.value.task == nil && hasFreeSlot(for: $0.value.priority) }
            .max { lhs, rhs in
                (lhs.value.priority, lhs.value.id) < (rhs.value.priority, rhs.value.id)
            }?
            .key
    }

    private func hasFreeSlot(for priority: TaskPriority) -> Bool {
        let isDisplay = priority >= Self.displayPriority
        let running = runningDecodes.values.filter { ($0 >= Self.displayPriority) == isDisplay }.count
        return running < (isDisplay ? maxDisplayDecodes : maxPreloadDecodes)
    }

    private func startDecode(forKey key: String) {
        guard var request = requests[key] else { return }
        let requestID = request.id
        let url = request.url
        let target = request.target
        let decode = self.decode
        request.task = Task.detached(priority: request.priority) { [weak self] in
            let result: Result<DecodedImage, Error>
            do {
                try Task.checkCancellation()
                let image = try await decode(url, target)
                try Task.checkCancellation()
                result = .success(image)
            } catch {
                result = .failure(error)
            }
            await self?.finish(key: key, requestID: requestID, result: result)
        }
        runningDecodes[requestID] = request.priority
        requests[key] = request
    }

    private func finish(key: String, requestID: Int, result: Result<DecodedImage, Error>) {
        runningDecodes[requestID] = nil
        defer { startQueuedDecodes() }

        // Not ours any more: every waiter was cancelled, or `reset()` cleared it (and a newer
        // request may own the key now). Discard the result so a stale decode is never cached.
        guard let request = requests[key], request.id == requestID else { return }
        requests[key] = nil

        if case .success(let image) = result {
            let box = CGImageBox(image.cgImage)
            // The cost is what makes `totalCostLimit` (the memory setting) evict anything.
            cache.setObject(box, forKey: key as NSString, cost: box.cost)
        }
        for waiter in request.waiters.values {
            waiter.resume(with: result)
        }
    }

    private func makeID() -> Int {
        nextID += 1
        return nextID
    }

    /// The same image decoded for a different target (another screen or display mode) is a separate entry.
    private static func cacheKey(url: URL, target: DecodeTarget) -> String {
        "\(url.absoluteString)#\(target.cacheKeySuffix)"
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}
