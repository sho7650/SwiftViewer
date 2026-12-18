//
//  BackdropDownscalerTests.swift
//  SwiftViewerTests
//

import XCTest
import CoreGraphics
@testable import SwiftViewer

final class BackdropDownscalerTests: XCTestCase {

    func test_usesFullImage_belowTheBlurThatHidesUpscaling() {
        XCTAssertTrue(BackdropDownscaler.usesFullImage(blurRadius: 0))
        XCTAssertTrue(BackdropDownscaler.usesFullImage(blurRadius: BackdropDownscaler.minimumBlurRadiusForSmallCopy - 1))
        XCTAssertFalse(BackdropDownscaler.usesFullImage(blurRadius: BackdropDownscaler.minimumBlurRadiusForSmallCopy))
        XCTAssertFalse(BackdropDownscaler.usesFullImage(blurRadius: SettingsDefaults.blurRadius))
    }

    func test_downscale_limitsLongEdgeAndKeepsAspectRatio() throws {
        let image = try XCTUnwrap(makeImage(width: 4000, height: 3000))

        let backdrop = try XCTUnwrap(BackdropDownscaler.downscale(image))

        XCTAssertEqual(backdrop.width, BackdropDownscaler.maxLongEdge)
        XCTAssertEqual(backdrop.height, 192)
    }

    func test_downscale_portraitImage_limitsHeight() throws {
        let image = try XCTUnwrap(makeImage(width: 1000, height: 2000))

        let backdrop = try XCTUnwrap(BackdropDownscaler.downscale(image))

        XCTAssertEqual(backdrop.width, 128)
        XCTAssertEqual(backdrop.height, BackdropDownscaler.maxLongEdge)
    }

    func test_downscale_smallImage_isReturnedUnchanged() throws {
        let image = try XCTUnwrap(makeImage(width: 100, height: 50))

        let backdrop = try XCTUnwrap(BackdropDownscaler.downscale(image))

        XCTAssertTrue(backdrop === image, "An image already small enough is not redrawn")
    }

    func test_downscaledSize_neverCollapsesAnEdgeToZero() {
        let size = BackdropDownscaler.downscaledSize(width: 10_000, height: 1, maxLongEdge: 256)

        XCTAssertEqual(size.width, 256)
        XCTAssertEqual(size.height, 1)
    }

    private func makeImage(width: Int, height: Int) -> CGImage? {
        CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )?.makeImage()
    }
}
