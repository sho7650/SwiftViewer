//
//  ImagePipelineProtocol.swift
//  SwiftViewer
//
//  Downsampling image pipeline with an in-memory cache and neighbour preloading.
//

import Foundation
import CoreGraphics

/// An immutable decoded image, safe to pass across concurrency domains.
///
/// `CGImage` is not declared `Sendable` by the SDK, but the decoded bitmap this
/// wraps is never mutated after creation, so the wrapper can be treated as sendable.
struct DecodedImage: @unchecked Sendable, Equatable {
    let cgImage: CGImage

    var pixelWidth: Int { cgImage.width }
    var pixelHeight: Int { cgImage.height }
}

enum ImagePipelineError: Error, Equatable {
    case fileNotFound
    case invalidImage
}

protocol ImagePipelineProtocol: Sendable {
    /// Returns a downsampled image for `url`, serving from cache when available.
    /// `maxPixelSize` bounds the longest edge of the returned bitmap.
    func image(for url: URL, maxPixelSize: CGFloat) async throws -> DecodedImage

    /// Ensures `urls` are decoded and cached with bounded concurrency.
    /// Honours cancellation of the calling task.
    func preload(_ urls: [URL], maxPixelSize: CGFloat) async

    /// Clears the cache and cancels in-flight decodes (e.g. on folder change).
    func reset() async
}
