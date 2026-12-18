//
//  ImageDownsampler.swift
//  SwiftViewer
//
//  Pure ImageIO downsampling — decodes a bounded thumbnail off the main thread.
//

import Foundation
import ImageIO
import CoreGraphics

enum ImageDownsampler {
    /// Decodes `url` into a `CGImage` no larger than `target` needs.
    ///
    /// The image's pixel size is read from its header first (no decode), so a portrait
    /// photo on a landscape screen is decoded at the size it is shown, not at the
    /// screen's long edge.
    static func downsample(url: URL, target: DecodeTarget) throws -> CGImage {
        let source = try makeSource(url: url)
        let maxPixelSize = target.maxPixelSize(forImageSize: orientedPixelSize(of: source))
        return try downsample(source: source, maxPixelSize: maxPixelSize)
    }

    /// The image's pixel size as displayed, i.e. with width and height swapped for the
    /// EXIF orientations that rotate by 90°. `nil` when the header has no size.
    static func orientedPixelSize(of source: CGImageSource) -> CGSize? {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue else {
            return nil
        }
        let orientation = (properties[kCGImagePropertyOrientation] as? NSNumber)
            .flatMap { CGImagePropertyOrientation(rawValue: $0.uint32Value) } ?? .up
        return orientation.swapsAxes
            ? CGSize(width: height, height: width)
            : CGSize(width: width, height: height)
    }

    private static func makeSource(url: URL) throws -> CGImageSource {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ImagePipelineError.fileNotFound
        }
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else {
            throw ImagePipelineError.invalidImage
        }
        return source
    }

    /// Decoding happens eagerly here so the returned bitmap never decodes on the main thread at draw time.
    private static func downsample(source: CGImageSource, maxPixelSize: CGFloat) throws -> CGImage {
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true, // respect EXIF orientation
            kCGImageSourceShouldCacheImmediately: true,        // decode now, off-main
            kCGImageSourceThumbnailMaxPixelSize: max(1, maxPixelSize)
        ]

        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            throw ImagePipelineError.invalidImage
        }
        return thumbnail
    }
}

private extension CGImagePropertyOrientation {
    /// Orientations 5–8 rotate the stored pixels by 90°, so the displayed width is the stored height.
    var swapsAxes: Bool {
        switch self {
        case .leftMirrored, .right, .rightMirrored, .left: true
        default: false
        }
    }
}
