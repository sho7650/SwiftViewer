//
//  MockFileManagerService.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

final class MockFileManagerService: FileManagerServiceProtocol, @unchecked Sendable {
    var mockImageFiles: [ImageFile] = []
    var shouldThrowError = false
    var errorToThrow: Error = FileManagerServiceError.directoryNotFound
    var lastUsedSortType: SortType?
    
    func getImageFiles(from url: URL, sortBy: SortType) async throws -> [ImageFile] {
        lastUsedSortType = sortBy
        if shouldThrowError {
            throw errorToThrow
        }
        
        return mockImageFiles.sorted(by: sortBy)
    }
}
#endif
