//
//  ImageGalleryViewModelBackdropTests.swift
//  SwiftViewerTests
//
//  The blurred backdrop is drawn from a small copy of the current image, made once per image.
//

import XCTest
import AppKit
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
// Synchronous setUp/tearDown: the async variants add ~0.2 s per test.
@MainActor
final class ImageGalleryViewModelBackdropTests: XCTestCase, @unchecked Sendable {

    private var fileManagerService: MockFileManagerService!
    private var imagePipeline: MockImagePipeline!
    private var sut: ImageGalleryViewModel!

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            fileManagerService = MockFileManagerService()
            imagePipeline = MockImagePipeline()
            sut = ImageGalleryViewModel(dependencies: MockDependencyContainer(
                fileManagerService: fileManagerService,
                imagePipeline: imagePipeline,
                settingsManager: makeIsolatedSettings()
            ))
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut = nil
            imagePipeline = nil
            fileManagerService = nil
        }
        super.tearDown()
    }

    func test_loadingAnImage_providesASmallBackdrop() async throws {
        imagePipeline.mockImage = makeImage(width: 2048, height: 1024)
        fileManagerService.mockImageFiles = makeFiles(count: 2)

        await sut.loadFolder(URL(fileURLWithPath: "/test"))

        let backdrop = try XCTUnwrap(sut.backdropImage?.cgImage(forProposedRect: nil, context: nil, hints: nil))
        XCTAssertEqual(backdrop.width, BackdropDownscaler.maxLongEdge)
        XCTAssertEqual(backdrop.height, 128)
    }

    func test_failedImage_clearsBackdrop() async {
        fileManagerService.mockImageFiles = makeFiles(count: 2)
        await sut.loadFolder(URL(fileURLWithPath: "/test"))
        XCTAssertNotNil(sut.backdropImage)
        imagePipeline.failingURLs = [sut.imageFiles[1].url]

        await sut.navigateToIndex(1)

        XCTAssertNil(sut.backdropImage)
    }

    func test_emptyFolder_hasNoBackdrop() async {
        fileManagerService.mockImageFiles = []

        await sut.loadFolder(URL(fileURLWithPath: "/empty"))

        XCTAssertNil(sut.backdropImage)
    }

    private func makeFiles(count: Int) -> [ImageFile] {
        (0..<count).map { index in
            ImageFile(url: URL(fileURLWithPath: "/test/image\(index).jpg"), fileName: "image\(index).jpg",
                      fileSize: 1024, createdDate: Date())
        }
    }

    private func makeImage(width: Int, height: Int) -> CGImage? {
        CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )?.makeImage()
    }
}
