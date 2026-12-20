//
//  DecodeTargetTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

final class DecodeTargetTests: XCTestCase {

    private let landscapeScreen = CGSize(width: 2880, height: 1800)

    func test_maxPixelSize_fit_portraitOnLandscape_isBoundedByHeight() {
        let target = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fit)

        // 4000×6000 fitted into 2880×1800 → 1200×1800; the long edge is 1800, not 2880.
        XCTAssertEqual(target.maxPixelSize(forImageSize: CGSize(width: 4000, height: 6000)), 1800)
    }

    func test_maxPixelSize_fit_landscapeOnLandscape_isBoundedByWidth() {
        let target = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fit)

        XCTAssertEqual(target.maxPixelSize(forImageSize: CGSize(width: 6000, height: 3000)), 2880)
    }

    func test_maxPixelSize_fill_portraitOnLandscape_coversWidth() {
        let target = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fill)

        // Covering 2880×1800 needs 2880×4320.
        XCTAssertEqual(target.maxPixelSize(forImageSize: CGSize(width: 4000, height: 6000)), 4320)
    }

    func test_maxPixelSize_neverEnlargesASmallImage() {
        let fit = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fit)
        let fill = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fill)
        let small = CGSize(width: 640, height: 480)

        XCTAssertEqual(fit.maxPixelSize(forImageSize: small), 640)
        XCTAssertEqual(fill.maxPixelSize(forImageSize: small), 640)
    }

    func test_maxPixelSize_unknownImageSize_fallsBackToTargetLongEdge() {
        let target = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fit)

        XCTAssertEqual(target.maxPixelSize(forImageSize: nil), 2880)
        XCTAssertEqual(target.maxPixelSize(forImageSize: .zero), 2880)
    }

    // MARK: - Memory bounds for extreme dimensions

    private let uhdScreen = CGSize(width: 3840, height: 2160)

    func test_maxPixelSize_fill_extremePanorama_isCappedByCeilingAndArea() {
        let target = DecodeTarget(pixelSize: uhdScreen, displayMode: .fill)
        let panorama = CGSize(width: 1_000_000, height: 2160)

        let longEdge = target.maxPixelSize(forImageSize: panorama)

        // Fill would keep scale 1 (the height already matches), i.e. ~2.16 gigapixels.
        XCTAssertLessThanOrEqual(longEdge, DecodeTarget.maxDecodePixelSize)
        XCTAssertLessThanOrEqual(decodedArea(panorama, longEdge: longEdge), DecodeTarget.maxDecodedPixelArea)
    }

    func test_maxPixelSize_fit_extremePanorama_staysAtTargetLongEdge() {
        let target = DecodeTarget(pixelSize: uhdScreen, displayMode: .fit)

        XCTAssertEqual(target.maxPixelSize(forImageSize: CGSize(width: 1_000_000, height: 2160)), 3840)
    }

    func test_maxPixelSize_fill_areaBudgetShrinksScale_whenCeilingIsNotReached() {
        let target = DecodeTarget(pixelSize: CGSize(width: 10_000, height: 10_000), displayMode: .fill)
        let image = CGSize(width: 16_000, height: 8_000) // 128 MP at scale 1

        let longEdge = target.maxPixelSize(forImageSize: image)

        XCTAssertLessThan(longEdge, 16_000)
        XCTAssertLessThanOrEqual(decodedArea(image, longEdge: longEdge), DecodeTarget.maxDecodedPixelArea)
        XCTAssertGreaterThan(decodedArea(image, longEdge: longEdge), DecodeTarget.maxDecodedPixelArea * 0.99)
    }

    func test_maxPixelSize_fit_hugeDeclaredSizeOnHugeTarget_isBounded() {
        let target = DecodeTarget(pixelSize: CGSize(width: 50_000, height: 50_000), displayMode: .fit)
        let image = CGSize(width: 40_000, height: 40_000)

        let longEdge = target.maxPixelSize(forImageSize: image)

        XCTAssertLessThanOrEqual(longEdge, DecodeTarget.maxDecodePixelSize)
        XCTAssertLessThanOrEqual(decodedArea(image, longEdge: longEdge), DecodeTarget.maxDecodedPixelArea)
    }

    func test_maxPixelSize_unknownImageSize_onHugeTarget_isCappedByCeiling() {
        let target = DecodeTarget(pixelSize: CGSize(width: 50_000, height: 20_000), displayMode: .fit)

        XCTAssertEqual(target.maxPixelSize(forImageSize: nil), DecodeTarget.maxDecodePixelSize)
    }

    func test_maxPixelSize_fill_hugeDeclaredSize_isScaledToCoverTarget() {
        let target = DecodeTarget(pixelSize: uhdScreen, displayMode: .fill)

        XCTAssertEqual(target.maxPixelSize(forImageSize: CGSize(width: 200_000, height: 200_000)), 3840)
    }

    func test_maxPixelSize_normalPhotos_areUnchangedByTheCaps() {
        let fit = DecodeTarget(pixelSize: uhdScreen, displayMode: .fit)
        let fill = DecodeTarget(pixelSize: uhdScreen, displayMode: .fill)
        let photo = CGSize(width: 8064, height: 6048) // 48 MP

        XCTAssertEqual(fit.maxPixelSize(forImageSize: photo), 2880)
        XCTAssertEqual(fill.maxPixelSize(forImageSize: photo), 3840)
        XCTAssertEqual(fill.maxPixelSize(forImageSize: CGSize(width: 12_000, height: 2160)), 12_000)
    }

    /// Area of `image` downsampled so that its long edge is `longEdge`.
    private func decodedArea(_ image: CGSize, longEdge: CGFloat) -> CGFloat {
        let scale = longEdge / max(image.width, image.height)
        return (image.width * scale) * (image.height * scale)
    }

    func test_init_roundsFractionalPixelSizeUp_andRejectsZero() {
        let target = DecodeTarget(pixelSize: CGSize(width: 100.2, height: 0), displayMode: .fit)

        XCTAssertEqual(target.pixelWidth, 101)
        XCTAssertEqual(target.pixelHeight, 1)
    }

    func test_cacheKeySuffix_differsByModeAndSize() {
        let fit = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fit)
        let fill = DecodeTarget(pixelSize: landscapeScreen, displayMode: .fill)
        let other = DecodeTarget(pixelSize: CGSize(width: 1920, height: 1080), displayMode: .fit)

        XCTAssertEqual(Set([fit.cacheKeySuffix, fill.cacheKeySuffix, other.cacheKeySuffix]).count, 3)
    }
}
