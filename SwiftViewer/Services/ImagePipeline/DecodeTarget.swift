//
//  DecodeTarget.swift
//  SwiftViewer
//
//  The on-screen area an image is decoded for, and the pure sizing math behind it.
//

import Foundation
import CoreGraphics

/// The area, in device pixels, that a decoded image has to fill, and how it is fitted there.
struct DecodeTarget: Hashable, Sendable {
    /// Used when no screen size is known (no window yet, previews, tests).
    static let fallbackPixelSize = CGSize(width: 2048, height: 2048)
    /// Absolute ceiling on the decoded long edge, whatever the image or target claims.
    static let maxDecodePixelSize: CGFloat = 16_384
    /// Ceiling on decoded pixels (64 MP ≈ 256 MB at 4 bytes per pixel). Bounds memory for
    /// extreme aspect ratios, where Fill would otherwise keep the full size.
    static let maxDecodedPixelArea: CGFloat = 64_000_000

    let pixelWidth: Int
    let pixelHeight: Int
    let displayMode: DisplayMode

    init(pixelSize: CGSize, displayMode: DisplayMode) {
        self.pixelWidth = max(1, Int(pixelSize.width.rounded(.up)))
        self.pixelHeight = max(1, Int(pixelSize.height.rounded(.up)))
        self.displayMode = displayMode
    }

    /// Identifies this target inside a cache key. A screen-derived target takes only a
    /// few values (one per screen and display mode), so no further bucketing is needed.
    var cacheKeySuffix: String {
        "\(pixelWidth)x\(pixelHeight)-\(displayMode.rawValue)"
    }

    /// The longest edge, in pixels, worth decoding for an image of `imageSize` pixels
    /// (already rotated by its EXIF orientation).
    ///
    /// Fit scales the image to lie inside the target, Fill to cover it. The image is
    /// never enlarged beyond its own size, the decoded area never exceeds
    /// `maxDecodedPixelArea`, and the result never exceeds `maxDecodePixelSize`.
    /// Without a usable `imageSize` the target's long edge is returned, which is enough
    /// for any aspect ratio in Fit mode.
    func maxPixelSize(forImageSize imageSize: CGSize?) -> CGFloat {
        let targetLongEdge = CGFloat(max(pixelWidth, pixelHeight))
        guard let imageSize, imageSize.width > 0, imageSize.height > 0 else {
            return min(targetLongEdge, Self.maxDecodePixelSize)
        }

        let areaScale = (Self.maxDecodedPixelArea / (imageSize.width * imageSize.height)).squareRoot()
        let fittingScale = fittingScale(forImageSize: imageSize)
        let scale = min(1, fittingScale, areaScale)
        let longEdge = max(imageSize.width, imageSize.height) * scale
        // Round down when the area budget decides, so the budget holds exactly.
        let rounded = longEdge.rounded(scale == areaScale ? .down : .up)
        return max(1, min(rounded, Self.maxDecodePixelSize))
    }

    private func fittingScale(forImageSize imageSize: CGSize) -> CGFloat {
        let widthScale = CGFloat(pixelWidth) / imageSize.width
        let heightScale = CGFloat(pixelHeight) / imageSize.height
        return switch displayMode {
        case .fit: min(widthScale, heightScale)
        case .fill: max(widthScale, heightScale)
        }
    }
}
