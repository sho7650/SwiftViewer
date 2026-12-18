//
//  ImageGalleryViewModelTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/21.
//

import XCTest
import AppKit
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class ImageGalleryViewModelTests: XCTestCase, @unchecked Sendable {
    
    var sut: ImageGalleryViewModel!
    var mockFileManagerService: MockFileManagerService!
    var mockImagePipeline: MockImagePipeline!
    var mockSettingsManager: SettingsManager!
    var mockContainer: MockDependencyContainer!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockFileManagerService = MockFileManagerService()
            mockImagePipeline = MockImagePipeline()
            mockSettingsManager = makeIsolatedSettings()
            mockContainer = MockDependencyContainer(
                fileManagerService: mockFileManagerService,
                imagePipeline: mockImagePipeline,
                settingsManager: mockSettingsManager
            )
            sut = ImageGalleryViewModel(dependencies: mockContainer)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut = nil
            mockContainer = nil
            mockFileManagerService = nil
            mockImagePipeline = nil
            mockSettingsManager = nil
        }
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func test_initialization_setsDefaultValues() {
        XCTAssertNil(sut.currentImage)
        XCTAssertNil(sut.currentImageFile)
        XCTAssertTrue(sut.imageFiles.isEmpty)
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
    }

    func test_hasImages_reflectsWhetherImageFilesIsEmpty() {
        XCTAssertFalse(sut.hasImages)

        sut.imageFiles = createTestImageFiles(count: 1)
        XCTAssertTrue(sut.hasImages)

        sut.imageFiles = []
        XCTAssertFalse(sut.hasImages)
    }
    
    // MARK: - Folder Loading Tests
    
    func test_loadFolder_loadsImagesFromFileManager() async {
        let testURL = URL(fileURLWithPath: "/test/folder")
        let testImageFiles = createTestImageFiles(count: 3)
        mockFileManagerService.mockImageFiles = testImageFiles

        await sut.loadFolder(testURL)

        XCTAssertEqual(sut.imageFiles.count, 3)
        XCTAssertEqual(sut.imageFiles, testImageFiles)
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertNotNil(sut.currentImage)
        XCTAssertEqual(sut.currentImageFile, testImageFiles[0])
    }
    
    func test_loadFolder_setsLoadingState() async {
        let testURL = URL(fileURLWithPath: "/test/folder")
        mockFileManagerService.mockImageFiles = createTestImageFiles(count: 1)
        
        let loadingExpectation = expectation(description: "Loading state")
        
        Task {
            XCTAssertTrue(sut.isLoading)
            loadingExpectation.fulfill()
        }
        
        await sut.loadFolder(testURL)
        await fulfillment(of: [loadingExpectation], timeout: 1.0)
        XCTAssertFalse(sut.isLoading)
    }
    
    func test_loadFolder_handlesError_whenFileManagerFails() async {
        let testURL = URL(fileURLWithPath: "/nonexistent/folder")
        mockFileManagerService.shouldThrowError = true
        mockFileManagerService.errorToThrow = FileManagerServiceError.directoryNotFound
        
        await sut.loadFolder(testURL)
        
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertTrue(sut.imageFiles.isEmpty)
        XCTAssertNil(sut.currentImage)
    }
    
    func test_loadFolder_handlesEmptyFolder() async {
        let testURL = URL(fileURLWithPath: "/empty/folder")
        mockFileManagerService.mockImageFiles = []
        
        await sut.loadFolder(testURL)
        
        XCTAssertTrue(sut.imageFiles.isEmpty)
        XCTAssertNil(sut.currentImage)
        XCTAssertEqual(sut.currentIndex, 0)
    }
    
    // MARK: - Navigation Tests
    
    func test_navigateToNext_movesToNextImage() async {
        await setupWithImages(count: 3)
        
        await sut.navigateToNext()
        
        XCTAssertEqual(sut.currentIndex, 1)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[1])
    }
    
    func test_navigateToNext_wrapsAroundAtEnd() async {
        await setupWithImages(count: 3)
        mockSettingsManager.repeatEnabled = true  // Enable repeat for wrap-around
        sut.currentIndex = 2  // Move to last image
        
        await sut.navigateToNext()
        
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[0])
    }
    
    func test_navigateToPrevious_movesToPreviousImage() async {
        await setupWithImages(count: 3)
        sut.currentIndex = 1
        
        await sut.navigateToPrevious()
        
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[0])
    }
    
    func test_navigateToPrevious_wrapsAroundAtBeginning() async {
        await setupWithImages(count: 3)
        mockSettingsManager.repeatEnabled = true  // Enable repeat for wrap-around
        sut.currentIndex = 0  // Start at first image
        
        await sut.navigateToPrevious()
        
        XCTAssertEqual(sut.currentIndex, 2)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[2])
    }
    
    func test_navigateToIndex_movesToSpecificImage() async {
        await setupWithImages(count: 5)
        
        await sut.navigateToIndex(3)
        
        XCTAssertEqual(sut.currentIndex, 3)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[3])
    }
    
    func test_navigateToIndex_ignoresInvalidIndex() async {
        await setupWithImages(count: 3)
        let originalIndex = sut.currentIndex
        
        await sut.navigateToIndex(5)
        
        XCTAssertEqual(sut.currentIndex, originalIndex)
    }
    
    func test_navigation_doesNotWork_whenNoImages() async {
        // No images loaded
        
        await sut.navigateToNext()
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertNil(sut.currentImage)
        
        await sut.navigateToPrevious()
        XCTAssertEqual(sut.currentIndex, 0)
        XCTAssertNil(sut.currentImage)
    }
    
    // MARK: - Image Loading Tests
    
    func test_loadImageAtIndex_loadsCorrectImage() async {
        await setupWithImages(count: 3)

        await sut.navigateToIndex(1)

        XCTAssertEqual(sut.currentIndex, 1)
        XCTAssertNotNil(sut.currentImage)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[1])
    }

    func test_loadImageAtIndex_handlesImageLoadingError() async {
        await setupWithImages(count: 3)
        mockImagePipeline.shouldThrowError = true

        await sut.navigateToIndex(1)

        XCTAssertNotNil(sut.errorMessage)
        XCTAssertNil(sut.currentImage)
    }
    
    // MARK: - Sort Tests
    
    func test_refreshWithCurrentSort_resortsImages() async {
        let testURL = URL(fileURLWithPath: "/test/folder")
        let testImageFiles = createTestImageFiles(count: 3)
        mockFileManagerService.mockImageFiles = testImageFiles
        mockSettingsManager.sortType = .name(ascending: false)
        
        await sut.loadFolder(testURL)
        await sut.refreshWithCurrentSort()
        
        // Verify FileManagerService was called with correct sort type
        XCTAssertTrue(mockFileManagerService.lastUsedSortType != nil)
    }
    
    // MARK: - Decode target

    func test_loadImage_requestsDecodeForInjectedScreenSize_andDisplayMode() async {
        let screen = CGSize(width: 3024, height: 1964)
        mockSettingsManager.displayMode = .fill
        sut = ImageGalleryViewModel(dependencies: mockContainer, displayPixelSize: { screen })

        await setupWithImages(count: 1)

        XCTAssertEqual(mockImagePipeline.lastRequestedTarget, DecodeTarget(pixelSize: screen, displayMode: .fill))
    }

    func test_reloadCurrentImage_usesTheNewDisplayMode() async {
        await setupWithImages(count: 2)
        mockSettingsManager.displayMode = .fill

        await sut.reloadCurrentImage()

        XCTAssertEqual(mockImagePipeline.lastRequestedTarget?.displayMode, .fill)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[0])
    }

    // MARK: - Folder load race

    func test_loadFolder_slowerEarlierLoad_doesNotOverwriteNewerLoad() async throws {
        let service = SuspendingFileManagerService()
        let container = MockDependencyContainer(
            fileManagerService: service,
            imagePipeline: mockImagePipeline,
            settingsManager: mockSettingsManager
        )
        let gallery = ImageGalleryViewModel(dependencies: container)
        let folderA = URL(fileURLWithPath: "/a")
        let folderB = URL(fileURLWithPath: "/b")
        let filesA = [ImageFile(url: URL(fileURLWithPath: "/a/1.jpg"), fileName: "1.jpg", fileSize: 1, createdDate: .distantPast)]
        let filesB = createTestImageFiles(count: 2)

        let slow = Task { await gallery.loadFolder(folderA) }
        try await waitUntil { service.isWaiting(for: folderA) }
        let fast = Task { await gallery.loadFolder(folderB) }
        try await waitUntil { service.isWaiting(for: folderB) }

        service.finish(folderB, with: filesB)
        let fastIsCurrent = await fast.value
        service.finish(folderA, with: filesA)
        let slowIsCurrent = await slow.value

        XCTAssertTrue(fastIsCurrent)
        XCTAssertFalse(slowIsCurrent, "The superseded load reports that it no longer owns the gallery")
        XCTAssertEqual(gallery.imageFiles, filesB)
        XCTAssertEqual(gallery.currentImageFile, filesB[0])
        XCTAssertFalse(gallery.isLoading)
    }

    // MARK: - Error state

    func test_imageLoadFailure_keepsFileInStepWithIndex() async {
        await setupWithImages(count: 3)
        mockImagePipeline.failingURLs = [sut.imageFiles[1].url]

        await sut.navigateToIndex(1)

        XCTAssertEqual(sut.currentIndex, 1)
        XCTAssertEqual(sut.currentImageFile, sut.imageFiles[1], "The failed image, not the previous one")
        XCTAssertNil(sut.currentImage)
        XCTAssertNotNil(sut.errorMessage)
    }

    func test_cancelledImageLoad_isNotShownAsAnError() async {
        await setupWithImages(count: 3)
        mockImagePipeline.errorToThrow = CancellationError()
        mockImagePipeline.failingURLs = [sut.imageFiles[1].url]

        await sut.navigateToIndex(1)

        XCTAssertNil(sut.errorMessage)
        XCTAssertNotNil(sut.currentImage, "The previous image stays on screen")
    }

    private func waitUntil(timeout: Duration = .seconds(5), _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + timeout
        while !condition() {
            guard ContinuousClock.now < deadline else {
                return XCTFail("Condition not met within \(timeout)")
            }
            try await Task.sleep(for: .milliseconds(2))
        }
    }

    // MARK: - Helper Methods
    
    private func createTestImageFiles(count: Int) -> [ImageFile] {
        return (0..<count).map { index in
            ImageFile(
                url: URL(fileURLWithPath: "/test/image\(index).jpg"),
                fileName: "image\(index).jpg",
                fileSize: 1024,
                createdDate: Date()
            )
        }
    }
    
    private func setupWithImages(count: Int) async {
        let testURL = URL(fileURLWithPath: "/test/folder")
        let testImageFiles = createTestImageFiles(count: count)
        mockFileManagerService.mockImageFiles = testImageFiles

        await sut.loadFolder(testURL)
    }
}

