//
//  DependencyContainer.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import Foundation

@MainActor
protocol DependencyContainerProtocol {
    var fileManagerService: FileManagerServiceProtocol { get }
    var imagePipeline: ImagePipelineProtocol { get }
    var settingsManager: SettingsManager { get }

    /// A new slideshow timer; each slideshow owns its own.
    func makeSlideShowService() -> SlideShowServiceProtocol
}

/// The production services, created once by `SwiftViewerApp` (the composition root)
/// and passed down through initialisers.
@MainActor
final class DependencyContainer: DependencyContainerProtocol {
    let fileManagerService: FileManagerServiceProtocol
    let settingsManager: SettingsManager
    let imagePipeline: ImagePipelineProtocol

    init(settingsManager settings: SettingsManager = SettingsManager()) {
        self.fileManagerService = FileManagerService()
        self.settingsManager = settings
        self.imagePipeline = ImagePipeline(
            memoryLimitPercentage: settings.cacheMemoryLimitPercentage,
            countLimit: settings.cacheCountLimit
        )
    }

    func makeSlideShowService() -> SlideShowServiceProtocol {
        SlideShowService()
    }
}
