//
//  FileManagerServiceTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/21.
//

import XCTest
@testable import SwiftViewer

final class FileManagerServiceTests: XCTestCase {
    
    var sut: FileManagerService!
    var mockFileManager: MockFoundationFileManager!
    
    override func setUp() {
        super.setUp()
        mockFileManager = MockFoundationFileManager()
        sut = FileManagerService(fileManager: mockFileManager)
    }
    
    override func tearDown() {
        sut = nil
        mockFileManager = nil
        super.tearDown()
    }
    
    // MARK: - Helpers

    /// Creates a real temporary folder holding `files` (name → byte count).
    private func makeFolder(_ files: [String: Int]) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fms-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        for (name, size) in files {
            try Data(count: size).write(to: dir.appendingPathComponent(name))
        }
        return dir
    }

    func test_getImageFiles_returnsOnlyValidImageFormats() async throws {
        let dir = try makeFolder([
            "image1.jpg": 1, "image2.jpeg": 1, "image3.heic": 1, "image4.gif": 1,
            "document.pdf": 1, "text.txt": 1
        ])

        let imageFiles = try await FileManagerService().getImageFiles(from: dir)

        XCTAssertEqual(imageFiles.count, 4)
        XCTAssertTrue(imageFiles.allSatisfy { $0.isValidImageFormat })
    }

    func test_getImageFiles_readsMetadataFromPrefetchedResourceValues_notAttributesOfItem() async throws {
        let dir = try makeFolder(["a.jpg": 10, "b.jpg": 20])
        mockFileManager.mockContents = try FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil
        )

        let imageFiles = try await sut.getImageFiles(from: dir, sortBy: .size(ascending: true))

        XCTAssertEqual(imageFiles.map(\.fileSize), [10, 20])
        XCTAssertEqual(mockFileManager.attributesOfItemCallCount, 0, "No second stat per file")
    }

    func test_makeImageFile_missingCreationDate_usesDistantPast() {
        let file = FileManagerService.makeImageFile(
            url: URL(fileURLWithPath: "/x/a.jpg"), fileSize: nil, creationDate: nil
        )

        XCTAssertEqual(file.createdDate, .distantPast)
        XCTAssertEqual(file.fileSize, 0)
    }

    func test_getImageFiles_throwsError_whenDirectoryDoesNotExist() async {
        let testURL = URL(fileURLWithPath: "/nonexistent/folder")
        mockFileManager.shouldThrowError = true
        
        do {
            _ = try await sut.getImageFiles(from: testURL)
            XCTFail("Should have thrown an error")
        } catch {
            XCTAssertTrue(error is FileManagerServiceError)
        }
    }
    
    func test_getImageFiles_returnsEmptyArray_whenNoImagesInFolder() async throws {
        let testURL = URL(fileURLWithPath: "/test/folder")
        
        mockFileManager.mockContents = [
            URL(fileURLWithPath: "/test/folder/document.pdf"),
            URL(fileURLWithPath: "/test/folder/text.txt")
        ]
        
        let imageFiles = try await sut.getImageFiles(from: testURL)
        
        XCTAssertTrue(imageFiles.isEmpty)
    }
    
    func test_getImageFiles_sortsFilesByName_ascending() async throws {
        let dir = try makeFolder(["c.jpg": 1, "a.jpg": 1, "b.jpg": 1, "a10.jpg": 1, "a2.jpg": 1])

        let imageFiles = try await FileManagerService().getImageFiles(from: dir, sortBy: .name(ascending: true))

        XCTAssertEqual(imageFiles.map(\.fileName), ["a.jpg", "a2.jpg", "a10.jpg", "b.jpg", "c.jpg"])
    }

    func test_getImageFiles_sortsFilesBySize_descending() async throws {
        let dir = try makeFolder(["small.jpg": 100, "large.jpg": 1000, "medium.jpg": 500])

        let imageFiles = try await FileManagerService().getImageFiles(from: dir, sortBy: .size(ascending: false))

        XCTAssertEqual(imageFiles.map(\.fileName), ["large.jpg", "medium.jpg", "small.jpg"])
    }

    // MARK: - Symlink Handling (real filesystem)

    func test_getImageFiles_throwsSymbolicLinkNotAllowed_forSymlinkedDirectory() async throws {
        let fm = FileManager.default
        let realDir = fm.temporaryDirectory.appendingPathComponent("fms-real-\(UUID().uuidString)")
        try fm.createDirectory(at: realDir, withIntermediateDirectories: true)
        try Data().write(to: realDir.appendingPathComponent("a.jpg"))
        let linkDir = fm.temporaryDirectory.appendingPathComponent("fms-link-\(UUID().uuidString)")
        try fm.createSymbolicLink(at: linkDir, withDestinationURL: realDir)
        defer { try? fm.removeItem(at: realDir); try? fm.removeItem(at: linkDir) }

        let service = FileManagerService()
        do {
            _ = try await service.getImageFiles(from: linkDir)
            XCTFail("Expected symbolicLinkNotAllowed for a symlinked directory")
        } catch let error as FileManagerServiceError {
            guard case .symbolicLinkNotAllowed = error else {
                return XCTFail("Expected symbolicLinkNotAllowed, got \(error)")
            }
        }
    }

    func test_getImageFiles_excludesSymlinkedFiles() async throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("fms-files-\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let realImage = dir.appendingPathComponent("real.jpg")
        try Data().write(to: realImage)
        let linkImage = dir.appendingPathComponent("link.jpg")
        try fm.createSymbolicLink(at: linkImage, withDestinationURL: realImage)
        defer { try? fm.removeItem(at: dir) }

        let service = FileManagerService()
        let files = try await service.getImageFiles(from: dir)

        let names = files.map(\.fileName)
        XCTAssertTrue(names.contains("real.jpg"))
        XCTAssertFalse(names.contains("link.jpg"), "Symlinked files must be excluded")
    }
}

class MockFoundationFileManager: FileManager {
    var mockContents: [URL] = []
    var shouldThrowError = false
    private(set) var attributesOfItemCallCount = 0

    override func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?, options mask: FileManager.DirectoryEnumerationOptions = []) throws -> [URL] {
        if shouldThrowError {
            throw NSError(domain: "TestError", code: 1, userInfo: nil)
        }
        return mockContents
    }

    override func attributesOfItem(atPath path: String) throws -> [FileAttributeKey : Any] {
        attributesOfItemCallCount += 1
        return try super.attributesOfItem(atPath: path)
    }
}
