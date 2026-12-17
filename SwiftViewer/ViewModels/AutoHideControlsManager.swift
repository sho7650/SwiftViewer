//
//  AutoHideControlsManager.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/22.
//

import Foundation
import SwiftUI

/// Shows the slideshow controls on activity and hides them after the configured delay.
///
/// The delay runs as a Task that sleeps and then hides the controls. The sleep function
/// is injected so tests can end the delay without waiting real time.
@MainActor
@Observable
final class AutoHideControlsManager {

    typealias SleepFunction = @Sendable (Duration) async throws -> Void

    // MARK: - Observable Properties

    private(set) var areControlsVisible: Bool = true

    // MARK: - Private Properties

    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored private let sleep: SleepFunction

    // Dependencies for state checking
    @ObservationIgnored private weak var imageGalleryViewModel: ImageGalleryViewModel?
    @ObservationIgnored private let settingsManager: SettingsManager

    /// The auto-hide delay, sourced live from settings (1–60s).
    private var autoHideDelay: TimeInterval {
        settingsManager.autoHideDelay
    }

    // MARK: - Initialization

    init(
        imageGalleryViewModel: ImageGalleryViewModel?,
        settingsManager: SettingsManager,
        sleep: @escaping SleepFunction = { try await Task.sleep(for: $0) }
    ) {
        self.imageGalleryViewModel = imageGalleryViewModel
        self.settingsManager = settingsManager
        self.sleep = sleep
    }

    isolated deinit {
        hideTask?.cancel()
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

    func registerActivity() {
        showControlsAndResetTimer()
    }

    func cleanupTimer() {
        hideTask?.cancel()
        hideTask = nil
    }

    func hideControlsIfAllowed() {
        guard shouldAllowAutoHide() else {
            return
        }

        withAnimation(.fromSettings(.control)) {
            areControlsVisible = false
        }
        cleanupTimer()
    }

    /// Auto-hide is allowed during a slideshow (any interaction brings the controls back),
    /// but not while the gallery is loading or showing an error.
    func shouldAllowAutoHide() -> Bool {
        guard let galleryVM = imageGalleryViewModel else { return true }
        return !galleryVM.isLoading && galleryVM.errorMessage == nil
    }

    // MARK: - Private Methods

    private func resetHideTimer() {
        cleanupTimer()

        guard shouldAllowAutoHide() else {
            return
        }

        hideTask = makeHideTask(delay: .seconds(autoHideDelay))
    }

    private func makeHideTask(delay: Duration) -> Task<Void, Never> {
        Task { [weak self, sleep] in
            do {
                try await sleep(delay)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.hideControlsIfAllowed()
        }
    }
}
