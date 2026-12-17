//
//  MockImagePipeline.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation
import CoreGraphics

/// Test double mirroring the ergonomics of the production pipeline.
final class MockImagePipeline: ImagePipelineProtocol, @unchecked Sendable {
    var shouldThrowError = false
    var errorToThrow: Error = ImagePipelineError.invalidImage
    /// When set, `image(for:)` returns this bitmap; otherwise a small placeholder is returned.
    var mockImage: CGImage?
    private(set) var preloadedURLs: [URL] = []
    /// The target of the latest `image(for:target:)` call.
    private(set) var lastRequestedTarget: DecodeTarget?
    /// URLs whose request fails with `errorToThrow` even when `shouldThrowError` is false.
    var failingURLs: Set<URL> = []
    private(set) var didReset = false

    func image(for url: URL, target: DecodeTarget) async throws -> DecodedImage {
        lastRequestedTarget = target
        if shouldThrowError || failingURLs.contains(url) { throw errorToThrow }
        return DecodedImage(cgImage: mockImage ?? Self.placeholder)
    }

    func preload(_ urls: [URL], target: DecodeTarget) async {
        preloadedURLs = urls
    }

    func reset() async {
        didReset = true
    }

    /// A minimal valid 2×2 opaque bitmap for tests that only need a non-nil image.
    static let placeholder: CGImage = {
        let context = CGContext(
            data: nil,
            width: 2,
            height: 2,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        return context.makeImage()!
    }()
}
#endif
