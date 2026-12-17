//
//  SortTypeTests.swift
//  SwiftViewerTests
//

import XCTest
@testable import SwiftViewer

final class SortTypeTests: XCTestCase {

    private func file(_ name: String, created: Date = .distantPast) -> ImageFile {
        ImageFile(url: URL(fileURLWithPath: "/x/\(name)"), fileName: name, fileSize: 1, createdDate: created)
    }

    func test_sortedByName_ascending_usesFinderNumericOrder() {
        let files = ["img10.jpg", "img2.jpg", "IMG1.jpg"].map { file($0) }

        let names = files.sorted(by: .name(ascending: true)).map(\.fileName)

        XCTAssertEqual(names, ["IMG1.jpg", "img2.jpg", "img10.jpg"])
    }

    func test_sortedByName_descending_reversesFinderOrder() {
        let files = ["img2.jpg", "img10.jpg", "img1.jpg"].map { file($0) }

        let names = files.sorted(by: .name(ascending: false)).map(\.fileName)

        XCTAssertEqual(names, ["img10.jpg", "img2.jpg", "img1.jpg"])
    }

    func test_sortedByDate_undatedFilesComeFirst_inAStableOrder() {
        let dated = file("dated.jpg", created: Date(timeIntervalSince1970: 1_000))
        let undatedA = FileManagerService.makeImageFile(url: URL(fileURLWithPath: "/x/a.jpg"), fileSize: 1, creationDate: nil)
        let undatedB = FileManagerService.makeImageFile(url: URL(fileURLWithPath: "/x/b.jpg"), fileSize: 1, creationDate: nil)

        let first = [dated, undatedA, undatedB].sorted(by: .date(ascending: true)).map(\.fileName)
        let second = [dated, undatedA, undatedB].sorted(by: .date(ascending: true)).map(\.fileName)

        XCTAssertEqual(first, ["a.jpg", "b.jpg", "dated.jpg"])
        XCTAssertEqual(first, second)
    }
}
