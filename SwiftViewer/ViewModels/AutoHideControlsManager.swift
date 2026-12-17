//
//  AutoHideControlsManager.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/22.
//

import Foundation
import SwiftUI

@MainActor
@Observable
class AutoHideControlsManager {
    
    // MARK: - Observable Properties
    
    private(set) var areControlsVisible: Bool = true
    private(set) var lastActivityTime: Date = Date()
    
    // MARK: - Private Properties
    
    private var hideTimer: Timer?

    // Dependencies for state checking
    private weak var imageGalleryViewModel: ImageGalleryViewModel?
    private let settingsManager: SettingsManagerProtocol

    /// The auto-hide delay, sourced live from settings (1–60s).
    private var autoHideDelay: TimeInterval {
        settingsManager.autoHideDelay
    }

    // MARK: - Initialization

    init(
        imageGalleryViewModel: ImageGalleryViewModel?,
        settingsManager: SettingsManagerProtocol = DependencyContainer.shared.settingsManager
    ) {
        self.imageGalleryViewModel = imageGalleryViewModel
        self.settingsManager = settingsManager
    }
    
    // MARK: - Public Methods
    
    func showControlsAndResetTimer() {
        withAnimation(.fromSettings(.control)) {
            areControlsVisible = true
        }
        resetHideTimer()
    }
    
    func hideControlsImmediately() {
        withAnimation(.fromSettings(.control)) {
            areControlsVisible = false
        }
        cleanupTimer()
    }
    
    open func registerActivity() {
        showControlsAndResetTimer()
    }
    
    func cleanupTimer() {
        hideTimer?.invalidate()
        hideTimer = nil
    }
    
    // MARK: - Private Methods
    
    private func resetHideTimer() {
        // Cancel existing timer
        cleanupTimer()
        
        // Update activity time
        lastActivityTime = Date()
        
        // Don't auto-hide if conditions don't allow it
        guard shouldAllowAutoHide() else {
            return
        }
        
        // Start new timer
        hideTimer = Timer.scheduledTimer(withTimeInterval: autoHideDelay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.hideControlsIfAllowed()
            }
        }
    }
    
    internal func hideControlsIfAllowed() {
        guard shouldAllowAutoHide() else {
            return
        }
        
        withAnimation(.fromSettings(.control)) {
            areControlsVisible = false
        }
        cleanupTimer()
    }
    
    open func shouldAllowAutoHide() -> Bool {
        // Allow auto-hide during slideshow - controls will reappear on any user interaction
        // This provides a cleaner viewing experience while keeping controls accessible
        
        // Don't auto-hide if we're in loading state
        if let galleryVM = imageGalleryViewModel, galleryVM.isLoading {
            return false
        }
        
        // Don't auto-hide if there's an error
        if let galleryVM = imageGalleryViewModel, galleryVM.errorMessage != nil {
            return false
        }
        
        return true
    }
}

// MARK: - Mock Implementation

@MainActor
@Observable
final class MockAutoHideControlsManager: AutoHideControlsManager {
    
    var mockShouldAllowAutoHide: Bool = true
    var hideTimerFireCount: Int = 0
    var registerActivityCallCount: Int = 0
    
    override init(
        imageGalleryViewModel: ImageGalleryViewModel?,
        settingsManager: SettingsManagerProtocol = DependencyContainer.shared.settingsManager
    ) {
        super.init(
            imageGalleryViewModel: imageGalleryViewModel,
            settingsManager: settingsManager
        )
    }
    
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