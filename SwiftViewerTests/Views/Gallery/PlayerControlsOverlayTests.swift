//
//  PlayerControlsOverlayTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

@MainActor
final class PlayerControlsOverlayTests: XCTestCase {

    func test_controlsWidth_isAQuarterOfAWideWindow() {
        XCTAssertEqual(PlayerControlsOverlay.controlsWidth(forContainerWidth: 2000), 500)
    }

    func test_controlsWidth_neverDropsBelowMinimumWhenThereIsRoom() {
        XCTAssertEqual(PlayerControlsOverlay.controlsWidth(forContainerWidth: 800), PlayerControlsOverlay.minimumWidth)
    }

    func test_controlsWidth_shrinksToFitInsideTheMarginsOfANarrowWindow() {
        let width = PlayerControlsOverlay.controlsWidth(forContainerWidth: 200)

        XCTAssertEqual(width, 200 - 2 * PlayerControlsOverlay.margin)
    }

    func test_controlsWidth_neverNegative() {
        XCTAssertEqual(PlayerControlsOverlay.controlsWidth(forContainerWidth: 0), 0)
    }
}
