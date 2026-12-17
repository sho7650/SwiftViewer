//
//  ImagePipelineTests.swift
//  SwiftViewerTests
//

import XCTest
import ImageIO
import UniformTypeIdentifiers
import CoreGraphics
@testable import SwiftViewer

final class ImagePipelineTests: XCTestCase {

    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ImagePipelineTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
        tempDir = nil
    }

    // MARK: - Helpers

    /// Writes a solid-colour JPEG of the given pixel dimensions and returns its URL.
    @discardableResult
    private func writeJPEG(width: Int, height: Int, name: String) throws -> URL {
        let url = tempDir.appendingPathComponent(name)
        let context = CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let cgImage = context.makeImage()!

        let dest = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.jpeg.identifier as CFString, 1, nil
        )!
        CGImageDestinationAddImage(dest, cgImage, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }

    /// Writes a JPEG whose header carries an EXIF orientation.
    private func writeJPEG(width: Int, height: Int, orientation: CGImagePropertyOrientation, name: String) throws -> URL {
        let plain = try writeJPEG(width: width, height: height, name: "plain-" + name)
        let source = CGImageSourceCreateWithURL(plain as CFURL, nil)!
        let url = tempDir.appendingPathComponent(name)
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
        let properties = [kCGImagePropertyOrientation: orientation.rawValue] as CFDictionary
        CGImageDestinationAddImageFromSource(dest, source, 0, properties)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }

    private func makePipeline() -> ImagePipeline {
        ImagePipeline(memoryLimitPercentage: 15, countLimit: 100)
    }

    // MARK: - Downsampling

    func test_image_downsamplesToMaxPixelSize() async throws {
        let url = try writeJPEG(width: 4000, height: 2000, name: "large.jpg")
        let pipeline = makePipeline()

        let decoded = try await pipeline.image(for: url, target: .square(512))

        XCTAssertLessThanOrEqual(decoded.pixelWidth, 512)
        XCTAssertLessThanOrEqual(decoded.pixelHeight, 512)
        // Aspect ratio preserved: the long edge should be the one bounded to 512.
        XCTAssertEqual(decoded.pixelWidth, 512)
    }

    // MARK: - Caching

    func test_image_servesFromCache_afterFileDeleted() async throws {
        let url = try writeJPEG(width: 800, height: 600, name: "cached.jpg")
        let pipeline = makePipeline()

        _ = try await pipeline.image(for: url, target: .square(256))
        // Deleting the file proves the second read comes from cache, not disk.
        try FileManager.default.removeItem(at: url)

        let decoded = try await pipeline.image(for: url, target: .square(256))
        XCTAssertGreaterThan(decoded.pixelWidth, 0)
    }

    func test_reset_clearsCache() async throws {
        let url = try writeJPEG(width: 800, height: 600, name: "reset.jpg")
        let pipeline = makePipeline()

        _ = try await pipeline.image(for: url, target: .square(256))
        await pipeline.reset()
        try FileManager.default.removeItem(at: url)

        // After reset the cache is empty, so a missing file must now throw.
        do {
            _ = try await pipeline.image(for: url, target: .square(256))
            XCTFail("Expected fileNotFound after reset with the file removed")
        } catch let error as ImagePipelineError {
            XCTAssertEqual(error, .fileNotFound)
        }
    }

    // MARK: - Errors

    func test_image_throwsFileNotFound_forMissingFile() async {
        let url = tempDir.appendingPathComponent("missing.jpg")
        let pipeline = makePipeline()

        do {
            _ = try await pipeline.image(for: url, target: .square(256))
            XCTFail("Expected fileNotFound")
        } catch let error as ImagePipelineError {
            XCTAssertEqual(error, .fileNotFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_image_throwsInvalidImage_forCorruptFile() async throws {
        let url = tempDir.appendingPathComponent("corrupt.jpg")
        try Data("not an image".utf8).write(to: url)
        let pipeline = makePipeline()

        do {
            _ = try await pipeline.image(for: url, target: .square(256))
            XCTFail("Expected invalidImage")
        } catch let error as ImagePipelineError {
            XCTAssertEqual(error, .invalidImage)
        }
    }

    // MARK: - Preloading

    func test_preload_populatesNeighbours() async throws {
        let urls = try (0..<3).map { try writeJPEG(width: 400, height: 300, name: "p\($0).jpg") }
        let pipeline = makePipeline()

        await pipeline.preload(urls, target: .square(256))

        // Deleting the files proves the subsequent reads are served from the warm cache.
        for url in urls { try FileManager.default.removeItem(at: url) }
        for url in urls {
            let decoded = try await pipeline.image(for: url, target: .square(256))
            XCTAssertGreaterThan(decoded.pixelWidth, 0)
        }
    }

    // MARK: - Right-sized decoding

    func test_image_portraitImageOnLandscapeTarget_decodesAtFittedSize() async throws {
        let url = try writeJPEG(width: 1000, height: 2000, name: "portrait.jpg")
        let target = DecodeTarget(pixelSize: CGSize(width: 1600, height: 1000), displayMode: .fit)

        let decoded = try await makePipeline().image(for: url, target: target)

        // Fitted into 1600×1000 the portrait image is 500×1000, not 800×1600 (the target's long edge).
        XCTAssertEqual(decoded.pixelHeight, 1000)
        XCTAssertEqual(decoded.pixelWidth, 500)
    }

    func test_image_fillMode_decodesAtCoveringSize() async throws {
        let url = try writeJPEG(width: 1000, height: 2000, name: "portrait-fill.jpg")
        let target = DecodeTarget(pixelSize: CGSize(width: 800, height: 500), displayMode: .fill)

        let decoded = try await makePipeline().image(for: url, target: target)

        XCTAssertEqual(decoded.pixelWidth, 800, "Fill covers the target's width")
        XCTAssertEqual(decoded.pixelHeight, 1600)
    }

    func test_orientedPixelSize_swapsAxes_forRotatedOrientation() throws {
        let url = try writeJPEG(width: 400, height: 300, orientation: .right, name: "rotated.jpg")
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))

        XCTAssertEqual(ImageDownsampler.orientedPixelSize(of: source), CGSize(width: 300, height: 400))
    }

    func test_image_largerTarget_isNotServedTheSmallerCachedDecode() async throws {
        let url = try writeJPEG(width: 2000, height: 1000, name: "two-sizes.jpg")
        let pipeline = makePipeline()

        let small = try await pipeline.image(for: url, target: .square(256))
        let large = try await pipeline.image(for: url, target: .square(1024))

        XCTAssertEqual(small.pixelWidth, 256)
        XCTAssertEqual(large.pixelWidth, 1024)
    }

    // MARK: - Cancellation

    func test_rapidRequests_cancellingEachPrevious_completeOnlyTheLastDecode() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let urls = (0..<30).map { tempDir.appendingPathComponent("rapid\($0).jpg") }

        // Simulates a held arrow key: every new request cancels the one before it.
        var tasks: [Task<DecodedImage, Error>] = []
        for url in urls {
            tasks.last?.cancel()
            tasks.append(Task { try await pipeline.image(for: url, target: .square(256)) })
            await Task.yield()
        }

        for task in tasks.dropLast() {
            let result = await task.result
            XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError) }
        }
        try await waitUntil { await pipeline.inFlightDecodeCount == 1 }

        await probe.open()
        _ = try await tasks.last!.value

        let counts = await probe.counts
        XCTAssertEqual(counts.completed, 1, "Only the image still wanted is decoded to the end")
        XCTAssertEqual(counts.started - counts.cancelled, 1)
        let drained = await pipeline.inFlightDecodeCount
        XCTAssertEqual(drained, 0)
    }

    func test_rapidRequests_withUnstoppableDecodes_runAtMostTwoDisplayDecodes() async throws {
        let probe = DecoderProbe(ignoresCancellation: true)
        let pipeline = makePipeline(probe: probe)
        let urls = (0..<30).map { tempDir.appendingPathComponent("held\($0).jpg") }

        var tasks: [Task<DecodedImage, Error>] = []
        for url in urls {
            tasks.last?.cancel()
            tasks.append(Task { try await pipeline.image(for: url, target: .square(256)) })
            await Task.yield()
        }
        for task in tasks.dropLast() { _ = await task.result }
        try await waitUntil { await pipeline.inFlightDecodeCount == 1 }

        // Decodes that cannot be stopped keep their slot until they end, and only two
        // display slots exist, so the images passed in between are never decoded at all.
        let running = await pipeline.runningDecodeCount
        XCTAssertLessThanOrEqual(running, 2)

        await probe.open()
        _ = try await tasks.last!.value

        let started = await probe.counts.started
        XCTAssertLessThanOrEqual(started, 3, "Not one decode per image passed")
        let startedURLs = await probe.startedURLs
        XCTAssertEqual(startedURLs.last, urls.last, "The image still wanted is decoded last")
    }

    func test_displayRequest_startsWhilePreloadsFillTheirSlots() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let neighbours = (0..<4).map { tempDir.appendingPathComponent("n\($0).jpg") }
        let current = tempDir.appendingPathComponent("current.jpg")

        let preload = Task { await pipeline.preload(neighbours, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 3 }
        let display = Task { try await pipeline.image(for: current, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 4 }

        let startedURLs = await probe.startedURLs
        XCTAssertEqual(startedURLs.last, current, "Display jumps the fourth queued preload")
        await probe.open()
        _ = try await display.value
        await preload.value
    }

    func test_cancelledRequest_stopsItsDecode_andALaterRequestStillWorks() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let url = tempDir.appendingPathComponent("again.jpg")

        let first = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 1 }
        first.cancel()
        let firstResult = await first.result
        XCTAssertThrowsError(try firstResult.get()) { XCTAssertTrue($0 is CancellationError) }
        try await waitUntil { await probe.counts.cancelled == 1 }
        let inFlight = await pipeline.inFlightDecodeCount
        XCTAssertEqual(inFlight, 0)

        await probe.open()
        let decoded = try await pipeline.image(for: url, target: .square(256))

        XCTAssertEqual(decoded.pixelWidth, 2, "The second decode's image")
        let started = await probe.counts.started
        XCTAssertEqual(started, 2)
    }

    func test_secondWaiter_keepsSharedDecodeAlive_whenFirstIsCancelled() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let url = tempDir.appendingPathComponent("shared.jpg")

        let first = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 1 }
        let second = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await pipeline.waiterCount == 2 }
        first.cancel()
        let firstResult = await first.result
        XCTAssertThrowsError(try firstResult.get()) { XCTAssertTrue($0 is CancellationError) }

        await probe.open()
        let decoded = try await second.value

        XCTAssertEqual(decoded.pixelWidth, 1)
        let counts = await probe.counts
        XCTAssertEqual(counts.started, 1, "Both callers shared one decode")
        XCTAssertEqual(counts.cancelled, 0)
    }

    func test_cancellingPreload_cancelsItsDecodes() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let urls = (0..<3).map { tempDir.appendingPathComponent("pre\($0).jpg") }

        let preload = Task { await pipeline.preload(urls, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 3 }
        preload.cancel()
        await preload.value

        try await waitUntil { await probe.counts.cancelled == 3 }
        let inFlight = await pipeline.inFlightDecodeCount
        XCTAssertEqual(inFlight, 0)
    }

    func test_displayRequest_joinsInFlightPreloadDecode() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let url = tempDir.appendingPathComponent("joined.jpg")

        let preload = Task { await pipeline.preload([url], target: .square(256)) }
        try await waitUntil { await probe.counts.started == 1 }
        let display = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await pipeline.waiterCount == 2 }
        await probe.open()

        _ = try await display.value
        await preload.value
        let started = await probe.counts.started
        XCTAssertEqual(started, 1)
    }

    // MARK: - Reset during a decode

    func test_reset_duringDecode_doesNotCacheStaleResult_orDropNewerRequest() async throws {
        let probe = DecoderProbe()
        let pipeline = makePipeline(probe: probe)
        let url = tempDir.appendingPathComponent("reset-race.jpg")

        let stale = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 1 }
        await pipeline.reset()
        let staleResult = await stale.result
        XCTAssertThrowsError(try staleResult.get()) { XCTAssertTrue($0 is CancellationError) }

        let fresh = Task { try await pipeline.image(for: url, target: .square(256)) }
        try await waitUntil { await probe.counts.started == 2 }
        await probe.open()
        let freshImage = try await fresh.value
        XCTAssertEqual(freshImage.pixelWidth, 2, "The request after reset gets its own decode")

        // Served from the cache: the fresh result, and no third decode.
        let cached = try await pipeline.image(for: url, target: .square(256))
        XCTAssertEqual(cached.pixelWidth, 2)
        let started = await probe.counts.started
        XCTAssertEqual(started, 2)
    }

    // MARK: - Helpers (decoder control)

    private func makePipeline(probe: DecoderProbe) -> ImagePipeline {
        ImagePipeline(memoryLimitPercentage: 15, countLimit: 100, decoder: probe.decoder)
    }

    /// Polls `condition` until it holds, failing after `timeout`.
    private func waitUntil(
        timeout: Duration = .seconds(5),
        _ condition: @Sendable () async -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = ContinuousClock.now + timeout
        while await !condition() {
            guard ContinuousClock.now < deadline else {
                XCTFail("Condition not met within \(timeout)", file: file, line: line)
                return
            }
            try await Task.sleep(for: .milliseconds(2))
        }
    }
}

private extension DecodeTarget {
    static func square(_ side: CGFloat) -> DecodeTarget {
        DecodeTarget(pixelSize: CGSize(width: side, height: side), displayMode: .fit)
    }
}

/// A decoder that blocks until opened and counts what happens to each decode.
/// Decode number n returns an n×1 image, so a test can tell which decode produced a result.
private actor DecoderProbe {
    struct Counts {
        var started = 0
        var completed = 0
        var cancelled = 0
    }

    private(set) var counts = Counts()
    private(set) var startedURLs: [URL] = []
    private var isOpen = false
    /// Like an ImageIO decode, which cannot be stopped once it has begun.
    private let ignoresCancellation: Bool

    init(ignoresCancellation: Bool = false) {
        self.ignoresCancellation = ignoresCancellation
    }

    func open() { isOpen = true }

    nonisolated var decoder: ImageDecoder {
        { [self] url, _ in try await self.decode(url) }
    }

    private func decode(_ url: URL) async throws -> DecodedImage {
        counts.started += 1
        startedURLs.append(url)
        let number = counts.started
        do {
            while !isOpen {
                if ignoresCancellation {
                    await Task.yield()
                } else {
                    try await Task.sleep(for: .milliseconds(1))
                }
            }
        } catch {
            counts.cancelled += 1
            throw error
        }
        counts.completed += 1
        return DecodedImage(cgImage: Self.image(width: number))
    }

    private static func image(width: Int) -> CGImage {
        CGContext(
            data: nil, width: width, height: 1,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!.makeImage()!
    }
}
