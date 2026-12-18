//
//  BackdropDownscaler.swift
//  SwiftViewer
//
//  Makes the small copy of an image that the blurred backdrop is drawn from.
//

import CoreGraphics

/// A heavy blur removes all fine detail, so blurring a 256 px copy looks the same as
/// blurring the full image while costing a tiny fraction of the GPU work per frame.
enum BackdropDownscaler {
    /// The longest edge, in pixels, of a backdrop image.
    static let maxLongEdge = 256

    /// Below this blur radius (points) the small copy shows pixel blocks once stretched
    /// across a large screen (256 px over a 5K display is about 10 pt per pixel).
    static let minimumBlurRadiusForSmallCopy: Double = 12

    /// Whether the backdrop should draw the full displayed image instead of the small copy.
    /// A light blur is cheap on the GPU, so the full image costs little there.
    static func usesFullImage(blurRadius: Double) -> Bool {
        blurRadius < minimumBlurRadiusForSmallCopy
    }

    /// Returns `image` scaled so its longest edge is at most `maxLongEdge`.
    ///
    /// An image already that small is returned as is. Call off the main thread for
    /// large images: drawing a full-screen bitmap takes a few milliseconds.
    static func downscale(_ image: CGImage, maxLongEdge: Int = maxLongEdge) -> CGImage? {
        guard max(image.width, image.height) > maxLongEdge else { return image }

        let size = downscaledSize(width: image.width, height: image.height, maxLongEdge: maxLongEdge)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil,
                width: size.width,
                height: size.height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return nil
        }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        return context.makeImage()
    }

    /// The pixel size that fits `width` × `height` inside `maxLongEdge`, keeping the
    /// aspect ratio. Neither edge drops below one pixel.
    static func downscaledSize(width: Int, height: Int, maxLongEdge: Int) -> (width: Int, height: Int) {
        let scale = Double(maxLongEdge) / Double(max(width, height, 1))
        return (
            width: max(1, Int((Double(width) * scale).rounded())),
            height: max(1, Int((Double(height) * scale).rounded()))
        )
    }
}
