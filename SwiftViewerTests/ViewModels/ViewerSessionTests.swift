//
//  ViewerSessionTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class ViewerSessionTests: XCTestCase, @unchecked Sendable {

    var settings: SettingsManager!
    var fileManagerService: MockFileManagerService!
    var container: MockDependencyContainer!
    var sut: ViewerSession!

    /// The slideshow timer the session was given.
    private var slideShowService: MockSlideShowService {
        container.madeSlideShowServices[0]
    }

    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            settings = makeIsolatedSettings()
            fileManagerService = MockFileManagerService()
            fileManagerService.mockImageFiles = ["a.jpg", "b.jpg", "c.jpg"].map(Self.makeImageFile)
            container = MockDependencyContainer(fileManagerService: fileManagerService, settingsManager: settings)
            sut = ViewerSession(dependencies: container)
        }
    }

    override func tearDown() {
        MainActor.assumeIsolated {
            sut.slideShow.stopSlideShow()
            sut.autoHide.cleanupTimer()
            sut = nil
            container = nil
            fileManagerService = nil
            settings = nil
        }
        super.tearDown()
    }

    // MARK: - Wiring

    func test_init_givesTheSlideshowItsOwnTimer() {
        XCTAssertEqual(container.madeSlideShowServices.count, 1)

        _ = ViewerSession(dependencies: container)

        XCTAssertEqual(container.madeSlideShowServices.count, 2, "each session must own its timer")
    }

    func test_init_sharesTheContainersSettings() {
        XCTAssertTrue(sut.settingsManager === settings)

        settings.repeatEnabled = true

        XCTAssertTrue(sut.slideShow.isRepeatEnabled, "slideshow reads the container's settings")
    }

    func test_init_galleryLoadsThroughTheContainersFileService() async {
        await sut.gallery.loadFolder(URL(fileURLWithPath: "/any"))

        XCTAssertEqual(sut.gallery.imageFiles.map(\.fileName), ["a.jpg", "b.jpg", "c.jpg"])
    }

    func test_init_autoHideFollowsTheSessionsGallery() {
        sut.gallery.isLoading = true

        XCTAssertFalse(sut.autoHide.shouldAllowAutoHide())
    }

    // MARK: - navigate(_:)

    func test_navigate_next_movesForward() async {
        await loadImages()

        await sut.navigate(.next)

        XCTAssertEqual(sut.gallery.currentIndex, 1)
    }

    func test_navigate_previous_movesBack() async {
        await loadImages()
        await sut.navigate(.index(2))

        await sut.navigate(.previous)

        XCTAssertEqual(sut.gallery.currentIndex, 1)
    }

    func test_navigate_index_jumpsToThatImage() async {
        await loadImages()

        await sut.navigate(.index(2))

        XCTAssertEqual(sut.gallery.currentIndex, 2)
    }

    func test_navigate_restartsTheSlideshow_whenRunning() async {
        await loadImages()
        sut.slideShow.startSlideShow()
        XCTAssertEqual(slideShowService.startCount, 1)

        await sut.navigate(.next)

        XCTAssertTrue(sut.slideShow.isRunning)
        XCTAssertEqual(slideShowService.startCount, 2, "the interval should start over after a manual move")
    }

    func test_navigate_doesNotStartTheSlideshow_whenStopped() async {
        await loadImages()

        await sut.navigate(.next)

        XCTAssertFalse(sut.slideShow.isRunning)
        XCTAssertEqual(slideShowService.startCount, 0)
    }

    // MARK: - startNavigation(_:)

    func test_startNavigation_navigates() async {
        await loadImages()

        await sut.startNavigation(.next).value

        XCTAssertEqual(sut.gallery.currentIndex, 1)
    }

    func test_startNavigation_replacesTheNavigationInFlight() async {
        await loadImages()
        sut.slideShow.startSlideShow()

        let first = sut.startNavigation(.next)
        let second = sut.startNavigation(.next)
        await first.value
        await second.value

        XCTAssertTrue(first.isCancelled)
        XCTAssertEqual(sut.gallery.currentIndex, 2, "both key presses still move")
        XCTAssertEqual(slideShowService.startCount, 2, "only the latest navigation restarts the slideshow")
    }

    // MARK: - Helpers

    private func loadImages() async {
        await sut.gallery.loadFolder(URL(fileURLWithPath: "/any"))
        XCTAssertEqual(sut.gallery.currentIndex, 0)
    }

    private static func makeImageFile(named name: String) -> ImageFile {
        ImageFile(
            url: URL(fileURLWithPath: "/test/\(name)"),
            fileName: name,
            fileSize: 1024,
            createdDate: Date(timeIntervalSince1970: 0)
        )
    }
}
