//
//  MockAutoHideControlsManager.swift
//  SwiftViewerTests
//

import Foundation
@testable import SwiftViewer

@MainActor
@Observable
final class MockAutoHideControlsManager: AutoHideControlsManager {
    
    var mockShouldAllowAutoHide: Bool = true
    var hideTimerFireCount: Int = 0
    var registerActivityCallCount: Int = 0
    
    override func registerActivity() {
        registerActivityCallCount += 1
        super.registerActivity()
    }
    
    func simulateTimerFire() {
        hideTimerFireCount += 1
        hideControlsIfAllowed()
    }
    
    override func shouldAllowAutoHide() -> Bool {
        return mockShouldAllowAutoHide
    }
    
    func simulateAutoHideCheck() -> Bool {
        return super.shouldAllowAutoHide()
    }
}
