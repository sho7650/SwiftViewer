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
    /// Returns `url` decoded no larger than `target` needs, serving from cache when available.
    /// Throws `CancellationError` promptly when the calling task is cancelled.
    func image(for url: URL, target: DecodeTarget) async throws -> DecodedImage

    /// Decodes and caches `urls` for `target` at background priority with bounded concurrency.
    /// Honours cancellation of the calling task.
    func preload(_ urls: [URL], target: DecodeTarget) async

    /// Clears the cache and cancels in-flight decodes (e.g. on folder change).
    func reset() async
}
