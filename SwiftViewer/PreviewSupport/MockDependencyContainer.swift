//
//  MockDependencyContainer.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

final class MockDependencyContainer: DependencyContainerProtocol {
    var fileManagerService: FileManagerServiceProtocol
    var imagePipeline: ImagePipelineProtocol
    var settingsManager: SettingsManagerProtocol

    @MainActor lazy var slideShowService: SlideShowServiceProtocol = {
        MockSlideShowService()
    }()

    init(
        fileManagerService: FileManagerServiceProtocol = MockFileManagerService(),
        imagePipeline: ImagePipelineProtocol = MockImagePipeline(),
        settingsManager: SettingsManagerProtocol = MockSettingsManager()
    ) {
        self.fileManagerService = fileManagerService
        self.imagePipeline = imagePipeline
        self.settingsManager = settingsManager
    }
}
#endif
