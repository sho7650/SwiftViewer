//
//  TransitionManagerTests.swift
//  SwiftViewerTests
//
//  Created by SwiftViewer Development Team.
//

import XCTest
import SwiftUI
@testable import SwiftViewer

final class TransitionManagerTests: XCTestCase {
    
    var sut: TransitionManager!
    
    override func setUp() {
        super.setUp()
        sut = TransitionManager()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func test_transitionManager_defaultTransitionType_isCrossDissolve() {
        XCTAssertEqual(TransitionManager.defaultTransitionType, .crossDissolve)
    }
    
    // MARK: - Available Transitions Tests
    
    func test_transitionManager_availableTransitions_containsAllExpectedTypes() {
        let availableTransitions = sut.availableTransitions
        
        XCTAssertTrue(availableTransitions.contains(.crossDissolve))
        XCTAssertTrue(availableTransitions.contains(.zoomOut))
        XCTAssertTrue(availableTransitions.contains(.zoomIn))
        XCTAssertTrue(availableTransitions.contains(.none))
    }
    
    func test_transitionManager_availableTransitions_countMatchesTransitionTypes() {
        let expectedCount = TransitionType.allCases.count
        let actualCount = sut.availableTransitions.count
        
        XCTAssertEqual(actualCount, expectedCount)
    }
    
    func test_transitionManager_availableTransitions_isSorted() {
        let availableTransitions = sut.availableTransitions
        let sortedTransitions = availableTransitions.sorted { $0.rawValue < $1.rawValue }
        
        XCTAssertEqual(availableTransitions, sortedTransitions)
    }
    
    // MARK: - Transition Creation

    /// AnyTransition is opaque, so this is a smoke test: it builds the transition for every
    /// type (including the special-cased `.none`) and for edge-case durations, which keeps
    /// every registry entry and branch of `createTransition` exercised.
    func test_transitionManager_createTransition_buildsForEveryTypeAndDuration() {
        for transitionType in TransitionType.allCases {
            for duration: TimeInterval in [-0.5, 0.0, 0.3, 2.0] {
                _ = sut.createTransition(for: transitionType, duration: duration)
            }
        }
    }
    
    // MARK: - Display Name Tests
    
    func test_transitionManager_getDisplayName_crossDissolve_returnsCorrectName() {
        let displayName = sut.getDisplayName(for: .crossDissolve)
        XCTAssertEqual(displayName, "Cross Dissolve")
    }
    
    func test_transitionManager_getDisplayName_zoomOut_returnsCorrectName() {
        let displayName = sut.getDisplayName(for: .zoomOut)
        XCTAssertEqual(displayName, "Zoom Out")
    }
    
    func test_transitionManager_getDisplayName_zoomIn_returnsCorrectName() {
        let displayName = sut.getDisplayName(for: .zoomIn)
        XCTAssertEqual(displayName, "Zoom In")
    }
    
    func test_transitionManager_getDisplayName_allTypes_returnNonEmptyStrings() {
        for transitionType in TransitionType.allCases {
            let displayName = sut.getDisplayName(for: transitionType)
            XCTAssertFalse(displayName.isEmpty, "Display name should not be empty for type: \(transitionType)")
        }
    }
    
    // MARK: - Availability Tests
    
    func test_transitionManager_isTransitionAvailable_allTypesAreAvailable() {
        for transitionType in TransitionType.allCases {
            let isAvailable = sut.isTransitionAvailable(transitionType)
            XCTAssertTrue(isAvailable, "Transition should be available for type: \(transitionType)")
        }
    }
}
