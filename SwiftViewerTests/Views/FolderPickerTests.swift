//
//  FolderPickerTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

final class FolderPickerTests: XCTestCase {

    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("FolderPickerTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: temporaryDirectory)
    }

    func test_isFolder_acceptsADirectoryEvenWithoutATrailingSlash() {
        let url = URL(fileURLWithPath: temporaryDirectory.path, isDirectory: false)

        XCTAssertTrue(FolderPicker.isFolder(url))
    }

    func test_isFolder_rejectsAFile() throws {
        let file = temporaryDirectory.appendingPathComponent("photo.jpg")
        try Data([0]).write(to: file)

        XCTAssertFalse(FolderPicker.isFolder(file))
    }

    func test_isFolder_rejectsAMissingPathAndNonFileURLs() throws {
        XCTAssertFalse(FolderPicker.isFolder(temporaryDirectory.appendingPathComponent("missing", isDirectory: true)))
        XCTAssertFalse(FolderPicker.isFolder(try XCTUnwrap(URL(string: "https://example.com/folder/"))))
    }
}
