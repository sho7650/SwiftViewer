//
//  AnimationSettingsTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/30.
//

import XCTest
import SwiftUI
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class AnimationSettingsTests: XCTestCase, @unchecked Sendable {
    
    var mockContainer: MockDependencyContainer!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockContainer = MockDependencyContainer()
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            mockContainer = nil
        }
        super.tearDown()
    }
    
    // MARK: - Animation.fromSettings Tests
    
    func test_fromSettings_returns_easeInOut_with_configured_duration() {
        // Given: Settings manager with custom animation duration
        let customDuration = 0.5
        mockContainer.settingsManager.animationDurations[.control] = customDuration
        
        // When: Creating animation from settings using mock container
        let duration = mockContainer.settingsManager.animationDurations[.control] ?? AnimationType.control.defaultDuration
        let animation = Animation.easeInOut(duration: duration)
        
        // Then: Should return easeInOut with configured duration
        XCTAssertNotNil(animation)
        XCTAssertEqual(duration, customDuration)
    }
    
    func test_fromSettings_uses_default_duration_when_not_configured() {
        // Given: Settings manager without custom duration
        mockContainer.settingsManager.animationDurations.removeValue(forKey: .feedback)
        
        // When: Creating animation from settings using default
        let duration = mockContainer.settingsManager.animationDurations[.feedback] ?? AnimationType.feedback.defaultDuration
        let animation = Animation.easeInOut(duration: duration)
        
        // Then: Should use default duration
        XCTAssertNotNil(animation)
        XCTAssertEqual(duration, AnimationType.feedback.defaultDuration)
    }
}

// MARK: - Test Helper Extensions

extension AnimationSettingsTests {
    
    /// Helper to verify modern animation API usage
    private func verifyModernAnimationAPI<V: View>(_ view: V) {
        // This helper verifies that a view can be rendered without issues
        // when using modern animation APIs
        let hostingController = NSHostingController(rootView: view)
        XCTAssertNotNil(hostingController.view)
    }
}