//
//  DependencyContainerTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/03/13.
//

import XCTest
@testable import SwiftViewer

@MainActor
final class DependencyContainerTests: XCTestCase {

    // MARK: - Production Container

    func test_container_usesTheSettingsItIsGiven() {
        let settings = makeIsolatedSettings()

        let container = DependencyContainer(settingsManager: settings)

        XCTAssertTrue(container.settingsManager === settings)
    }

    func test_fileManagerService_returnsCorrectType() {
        let container = DependencyContainer(settingsManager: makeIsolatedSettings())

        XCTAssertTrue(container.fileManagerService is FileManagerService)
    }

    func test_imagePipeline_returnsCorrectType() {
        let container = DependencyContainer(settingsManager: makeIsolatedSettings())

        XCTAssertTrue(container.imagePipeline is ImagePipeline)
    }

    func test_makeSlideShowService_returnsANewServiceEachTime() {
        let container = DependencyContainer(settingsManager: makeIsolatedSettings())

        let first = container.makeSlideShowService()
        let second = container.makeSlideShowService()

        XCTAssertTrue(first is SlideShowService)
        XCTAssertFalse(first as AnyObject === second as AnyObject,
                       "each slideshow must own its timer")
    }

    // MARK: - Mock Container Tests

    func test_mockContainer_usesDefaultMocks() {
        let mock = MockDependencyContainer(settingsManager: makeIsolatedSettings())

        XCTAssertTrue(mock.fileManagerService is MockFileManagerService)
        XCTAssertTrue(mock.imagePipeline is MockImagePipeline)
        XCTAssertTrue(mock.makeSlideShowService() is MockSlideShowService)
    }

    func test_mockContainer_acceptsCustomServices() {
        let customSettings = makeIsolatedSettings()
        customSettings.slideShowInterval = 42.0

        let mock = MockDependencyContainer(settingsManager: customSettings)

        XCTAssertEqual(mock.settingsManager.slideShowInterval, 42.0)
    }
}
