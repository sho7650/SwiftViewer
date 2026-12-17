//
//  MockDependencyContainer.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

@MainActor
final class MockDependencyContainer: DependencyContainerProtocol {
    var fileManagerService: FileManagerServiceProtocol
    var imagePipeline: ImagePipelineProtocol
    var settingsManager: SettingsManager
    /// Every slideshow service handed out, oldest first, so tests can inspect them.
    private(set) var madeSlideShowServices: [MockSlideShowService] = []

    init(
        fileManagerService: FileManagerServiceProtocol = MockFileManagerService(),
        imagePipeline: ImagePipelineProtocol = MockImagePipeline(),
        settingsManager: SettingsManager = .inMemory()
    ) {
        self.fileManagerService = fileManagerService
        self.imagePipeline = imagePipeline
        self.settingsManager = settingsManager
    }

    func makeSlideShowService() -> SlideShowServiceProtocol {
        let service = MockSlideShowService()
        madeSlideShowServices.append(service)
        return service
    }
}
#endif
