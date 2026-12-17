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
    var slideShowService: SlideShowServiceProtocol { get }
}

/// The production composition root, created once and used from the main actor.
@MainActor
final class DependencyContainer: DependencyContainerProtocol {
    static let shared = DependencyContainer()

    let fileManagerService: FileManagerServiceProtocol
    let settingsManager: SettingsManager
    let imagePipeline: ImagePipelineProtocol

    private init() {
        let settings = SettingsManager()
        self.fileManagerService = FileManagerService()
        self.settingsManager = settings
        self.imagePipeline = ImagePipeline(
            memoryLimitPercentage: settings.cacheMemoryLimitPercentage,
            countLimit: settings.cacheCountLimit
        )
    }

    lazy var slideShowService: SlideShowServiceProtocol = {
        SlideShowService()
    }()
}
