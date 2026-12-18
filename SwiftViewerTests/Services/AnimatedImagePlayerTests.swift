//
//  AnimatedImagePlayerTests.swift
//  SwiftViewerTests
//

import XCTest
import ImageIO
import UniformTypeIdentifiers
@testable import SwiftViewer

@MainActor
final class AnimatedImagePlayerTests: XCTestCase {

    /// XCTest creates a fresh instance per test, so each test gets its own directory.
    private let tempDirectory = FileManager.default.temporaryDirectory
        .appendingPathComponent("AnimatedImagePlayerTests-\(UUID().uuidString)")

    override func setUpWithError() throws {
        try super.setUpWithError()
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDirectory)
        try super.tearDownWithError()
    }

    // MARK: - Playback with a scripted animator

    func test_play_deliversFramesToCurrentFrame_whenAnimated() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 10, pixelHeight: 10))
        let url = URL(fileURLWithPath: "/tmp/a.gif")

        await player.play(url: url)
        let keepGoing = animator.deliver(frame: Self.solidImage(), to: 0)

        XCTAssertEqual(animator.requestedURLs, [url])
        XCTAssertTrue(keepGoing)
        XCTAssertEqual(player.state, .playing)
        XCTAssertNotNil(player.currentFrame)
    }

    func test_stop_ignoresFramesDeliveredAfterwards_andAsksImageIOToStop() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 10, pixelHeight: 10))

        await player.play(url: URL(fileURLWithPath: "/tmp/a.gif"))
        player.stop()
        let keepGoing = animator.deliver(frame: Self.solidImage(), to: 0)

        XCTAssertFalse(keepGoing)
        XCTAssertNil(player.currentFrame)
        XCTAssertEqual(player.state, .idle)
    }

    func test_play_newURL_resetsFrame_andStopsThePreviousAnimation() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 10, pixelHeight: 10))

        await player.play(url: URL(fileURLWithPath: "/tmp/a.gif"))
        _ = animator.deliver(frame: Self.solidImage(), to: 0)
        await player.play(url: URL(fileURLWithPath: "/tmp/b.gif"))

        XCTAssertNil(player.currentFrame, "A new URL must not keep showing the old animation")
        XCTAssertFalse(animator.deliver(frame: Self.solidImage(), to: 0), "The old animation is told to stop")
        XCTAssertNil(player.currentFrame)
        XCTAssertTrue(animator.deliver(frame: Self.solidImage(), to: 1))
        XCTAssertNotNil(player.currentFrame)
    }

    func test_play_singleFrame_doesNotAnimate() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 1, pixelWidth: 10, pixelHeight: 10))

        await player.play(url: URL(fileURLWithPath: "/tmp/still.gif"))

        XCTAssertTrue(animator.requestedURLs.isEmpty)
        XCTAssertEqual(player.state, .still)
        XCTAssertNil(player.currentFrame)
    }

    func test_play_unreadableFile_doesNotAnimate() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: nil)

        await player.play(url: URL(fileURLWithPath: "/tmp/broken.gif"))

        XCTAssertTrue(animator.requestedURLs.isEmpty)
        XCTAssertEqual(player.state, .still)
    }

    func test_play_framesLargerThanTheAreaBudget_doNotAnimate() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 100_000, pixelHeight: 100_000))

        await player.play(url: URL(fileURLWithPath: "/tmp/huge.gif"))

        XCTAssertTrue(animator.requestedURLs.isEmpty)
        XCTAssertEqual(player.state, .still)
    }

    func test_play_framesLongerThanTheDecodeCeiling_doNotAnimate() async {
        let animator = ScriptedAnimator()
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 20_000, pixelHeight: 10))

        await player.play(url: URL(fileURLWithPath: "/tmp/strip.gif"))

        XCTAssertTrue(animator.requestedURLs.isEmpty)
        XCTAssertEqual(player.state, .still)
    }

    func test_play_animatorFailure_fallsBackToStill() async {
        let animator = ScriptedAnimator(status: -22141)
        let player = makePlayer(animator: animator, info: .init(frameCount: 3, pixelWidth: 10, pixelHeight: 10))

        await player.play(url: URL(fileURLWithPath: "/tmp/corrupt.gif"))

        XCTAssertEqual(player.state, .failed)
        XCTAssertNil(player.currentFrame)
    }

    // MARK: - Real files

    func test_animatedImageInfo_readsFrameCountAndSize() throws {
        let animated = try makeGIF(frameCount: 3)
        let still = try makeGIF(frameCount: 1)

        XCTAssertEqual(AnimatedImageInfo.read(from: animated), .init(frameCount: 3, pixelWidth: 8, pixelHeight: 6))
        XCTAssertEqual(AnimatedImageInfo.read(from: still)?.frameCount, 1)
    }

    func test_animatedImageInfo_isNil_forNonImageFile() throws {
        let url = tempDirectory.appendingPathComponent("not-an-image.gif")
        try Data("hello".utf8).write(to: url)

        XCTAssertNil(AnimatedImageInfo.read(from: url))
    }

    func test_imageIOAnimator_deliversFramesOnTheMainQueue_andStops() async throws {
        let url = try makeGIF(frameCount: 3)
        let player = AnimatedImagePlayer()

        await player.play(url: url)
        try await waitUntil { player.currentFrame != nil }

        XCTAssertEqual(player.state, .playing)
        player.stop()
        XCTAssertNil(player.currentFrame)
    }

    func test_play_readsTheFileHeaderOffTheMainThread() async {
        let calledOnMain = LockedBox<Bool?>(nil)
        let player = AnimatedImagePlayer(
            animator: { _, _ in noErr },
            inspector: { _ in
                calledOnMain.set(Thread.isMainThread)
                return AnimatedImageInfo(frameCount: 1, pixelWidth: 10, pixelHeight: 10)
            }
        )

        await player.play(url: URL(fileURLWithPath: "/tmp/big.gif"))

        XCTAssertEqual(calledOnMain.value, false, "Counting GIF frames scans the file; keep it off the main actor")
        XCTAssertEqual(player.state, .still)
    }

    // MARK: - Helpers

    private func makePlayer(animator: ScriptedAnimator, info: AnimatedImageInfo?) -> AnimatedImagePlayer {
        AnimatedImagePlayer(
            animator: { url, sink in animator.start(url: url, sink: sink) },
            inspector: { _ in info }
        )
    }

    private func waitUntil(timeout: Duration = .seconds(5), _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + timeout
        while !condition() {
            guard ContinuousClock.now < deadline else {
                XCTFail("Condition not met within \(timeout)")
                return
            }
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    private func makeGIF(frameCount: Int) throws -> URL {
        let url = tempDirectory.appendingPathComponent("fixture-\(frameCount)-\(UUID().uuidString).gif")
        let dest = try XCTUnwrap(
            CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frameCount, nil)
        )
        let frameProperties = [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]
        ] as CFDictionary
        for index in 0..<frameCount {
            CGImageDestinationAddImage(dest, Self.solidImage(gray: CGFloat(index) / CGFloat(frameCount)), frameProperties)
        }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }

    private static func solidImage(gray: CGFloat = 0.5) -> CGImage {
        let context = CGContext(
            data: nil, width: 8, height: 6, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(gray: gray, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 6))
        return context.makeImage()!
    }
}

/// Records each animation request and lets the test deliver frames to it by hand.
@MainActor
private final class ScriptedAnimator {
    private let status: OSStatus
    private(set) var requestedURLs: [URL] = []
    private var sinks: [AnimatedImagePlayer.FrameSink] = []

    init(status: OSStatus = noErr) {
        self.status = status
    }

    func start(url: URL, sink: @escaping AnimatedImagePlayer.FrameSink) -> OSStatus {
        requestedURLs.append(url)
        sinks.append(sink)
        return status
    }

    /// Delivers `frame` to the animation started `requestIndex`-th; returns whether it wants more frames.
    func deliver(frame: CGImage, to requestIndex: Int) -> Bool {
        sinks[requestIndex](0, frame)
    }
}

/// A value written from a background inspector and read by the test.
private final class LockedBox<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value

    init(_ value: Value) { stored = value }

    var value: Value { lock.withLock { stored } }
    func set(_ newValue: Value) { lock.withLock { stored = newValue } }
}
