//
//  PlayerControlsStateTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

final class PlayerControlsStateTests: XCTestCase {

    private func makeState(currentIndex: Int, totalCount: Int) -> PlayerControlsState {
        PlayerControlsState(
            isSlideShowRunning: false,
            currentIndex: currentIndex,
            totalCount: totalCount,
            isRepeatEnabled: false,
            isLeftKeyPressed: false,
            isSpaceKeyPressed: false,
            isRightKeyPressed: false
        )
    }

    func test_isPreviousDisabled_onlyAtFirstImage() {
        XCTAssertTrue(makeState(currentIndex: 0, totalCount: 5).isPreviousDisabled)
        XCTAssertFalse(makeState(currentIndex: 1, totalCount: 5).isPreviousDisabled)
    }

    func test_isNextDisabled_onlyAtLastImage() {
        XCTAssertTrue(makeState(currentIndex: 4, totalCount: 5).isNextDisabled)
        XCTAssertFalse(makeState(currentIndex: 3, totalCount: 5).isNextDisabled)
    }
}
