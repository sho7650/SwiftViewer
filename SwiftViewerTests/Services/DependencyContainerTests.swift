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

    // MARK: - Singleton Tests

    func test_shared_returnsSameInstance() {
        let instance1 = DependencyContainer.shared
        let instance2 = DependencyContainer.shared

        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Service Type Tests

    func test_fileManagerService_returnsCorrectType() {
        let service = DependencyContainer.shared.fileManagerService

        XCTAssertTrue(service is FileManagerService)
    }

    func test_imagePipeline_returnsCorrectType() {
        let service = DependencyContainer.shared.imagePipeline

        XCTAssertTrue(service is ImagePipeline)
    }

    // MARK: - Mock Container Tests

    func test_mockContainer_usesDefaultMocks() {
        let mock = MockDependencyContainer()

        XCTAssertTrue(mock.fileManagerService is MockFileManagerService)
        XCTAssertTrue(mock.imagePipeline is MockImagePipeline)
        XCTAssertFalse(mock.settingsManager === DependencyContainer.shared.settingsManager,
                       "Mock container must not share the app's real settings")
    }

    func test_mockContainer_acceptsCustomServices() {
        let customSettings = SettingsManager.inMemory()
        customSettings.slideShowInterval = 42.0

        let mock = MockDependencyContainer(settingsManager: customSettings)

        XCTAssertEqual(mock.settingsManager.slideShowInterval, 42.0)
    }
}
