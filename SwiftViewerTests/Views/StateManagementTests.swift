//
//  StateManagementTests.swift
//  SwiftViewerTests
//
//  Tests for proper SwiftUI state management between ContentView and ImageGalleryView
//

import XCTest
import SwiftUI
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class StateManagementTests: XCTestCase, @unchecked Sendable {
    
    var mockContainer: MockDependencyContainer!
    var session: ViewerSession!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockContainer = MockDependencyContainer(settingsManager: makeIsolatedSettings())
            session = ViewerSession(dependencies: mockContainer)
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            session = nil
            mockContainer = nil
        }
        super.tearDown()
    }
    
    // MARK: - ViewModel Sharing Tests
    
    func test_imageGalleryView_usesTheSessionsViewModel_notItsOwn() {
        // When: Creating ImageGalleryView from a session built by the parent
        let galleryView = ImageGalleryView(session: session)
        
        // Then: The view should use the session's ViewModel instance
        XCTAssertTrue(galleryView.viewModel === session.gallery,
                     "ImageGalleryView should use the ViewModel owned by the session")
    }

    func test_recreatingImageGalleryView_keepsTheSameViewModels() {
        // A parent re-render builds a new view value; the view models must survive it.
        let first = ImageGalleryView(session: session)
        let second = ImageGalleryView(session: session)

        XCTAssertTrue(first.session === second.session)
        XCTAssertTrue(first.viewModel === second.viewModel)
    }
    
    // MARK: - State Mutation Tests
    
    func test_viewModel_mutations_in_child_should_reflect_in_parent_state() async {
        // Given: A shared ViewModel
        let sharedViewModel = session.gallery
        let testImages = [
            ImageFile(url: URL(fileURLWithPath: "/test1.jpg"), 
                     fileName: "test1.jpg", 
                     fileSize: 1024, 
                     createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/test2.jpg"), 
                     fileName: "test2.jpg", 
                     fileSize: 2048, 
                     createdDate: Date())
        ]
        sharedViewModel.imageFiles = testImages
        sharedViewModel.currentIndex = 0
        
        // When: Child view navigates to next image
        let galleryView = ImageGalleryView(session: session)
        await session.navigate(.next)
        
        // Then: Parent should see the updated state
        XCTAssertEqual(sharedViewModel.currentIndex, 1)
        XCTAssertEqual(galleryView.viewModel.currentIndex, 1)
    }
    
    // MARK: - Memory Management Tests
    
    func test_session_should_not_create_retain_cycles() {
        weak var weakSession: ViewerSession?
        weak var weakViewModel: ImageGalleryViewModel?
        
        autoreleasepool {
            let strongSession = ViewerSession(dependencies: mockContainer)
            weakSession = strongSession
            weakViewModel = strongSession.gallery
            
            // When: Creating and destroying ImageGalleryView
            _ = ImageGalleryView(session: strongSession)
        }
        
        // Then: Session and its view models should be deallocated if no retain cycle
        XCTAssertNil(weakSession, "Session should be deallocated when no longer referenced")
        XCTAssertNil(weakViewModel, "ViewModel should be deallocated with its session")
    }
}
