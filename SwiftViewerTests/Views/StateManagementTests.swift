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
    var viewModel: ImageGalleryViewModel!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockContainer = MockDependencyContainer()
            viewModel = ImageGalleryViewModel(dependencies: mockContainer)
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            viewModel = nil
            mockContainer = nil
        }
        super.tearDown()
    }
    
    // MARK: - ViewModel Sharing Tests
    
    func test_imageGalleryView_should_receive_viewModel_as_property_not_state() {
        // Given: A ViewModel instance created by parent
        let parentViewModel = ImageGalleryViewModel(dependencies: mockContainer)
        
        // When: Creating ImageGalleryView with the ViewModel
        let galleryView = ImageGalleryView(viewModel: parentViewModel)
        
        // Then: The view should use the same ViewModel instance
        XCTAssertTrue(galleryView.viewModel === parentViewModel, 
                     "ImageGalleryView should use the same ViewModel instance passed from parent")
    }
    
    // MARK: - State Mutation Tests
    
    func test_viewModel_mutations_in_child_should_reflect_in_parent_state() async {
        // Given: A shared ViewModel
        let sharedViewModel = ImageGalleryViewModel(dependencies: mockContainer)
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
        let galleryView = ImageGalleryView(viewModel: sharedViewModel)
        await sharedViewModel.navigateToNext()
        
        // Then: Parent should see the updated state
        XCTAssertEqual(sharedViewModel.currentIndex, 1)
        XCTAssertEqual(galleryView.viewModel.currentIndex, 1)
    }
    
    // MARK: - Memory Management Tests
    
    func test_viewModel_should_not_create_retain_cycles() {
        // Given: A ViewModel with potential retain cycle
        weak var weakViewModel: ImageGalleryViewModel?
        
        autoreleasepool {
            let strongViewModel = ImageGalleryViewModel(dependencies: mockContainer)
            weakViewModel = strongViewModel
            
            // When: Creating and destroying ImageGalleryView
            _ = ImageGalleryView(viewModel: strongViewModel)
        }
        
        // Then: ViewModel should be deallocated if no retain cycle
        XCTAssertNil(weakViewModel, "ViewModel should be deallocated when no longer referenced")
    }
}