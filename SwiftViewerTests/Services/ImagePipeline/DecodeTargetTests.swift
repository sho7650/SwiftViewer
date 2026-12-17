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
