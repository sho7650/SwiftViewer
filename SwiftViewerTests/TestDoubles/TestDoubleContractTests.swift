//
//  TestDoubleContractTests.swift
//  SwiftViewerTests
//
//  Pins the test doubles to the contracts of the production services they stand in for,
//  so that tests built on them cannot pass on behaviour the real app rejects.
//

import XCTest
@testable import SwiftViewer

@MainActor
final class TestDoubleContractTests: XCTestCase {

    // MARK: - MockSlideShowService

    func test_mockSlideShowService_startTimer_rejectsIntervalsOutsideOneTo1800Seconds() {
        let service = MockSlideShowService()

        for interval: TimeInterval in [0, 0.01, 0.5, 1800.5] {
            let result = service.startTimer(interval: interval) {}
            guard case .failure(let error) = result else {
                return XCTFail("interval \(interval) should be rejected")
            }
            XCTAssertEqual(error, .invalidInterval(interval))
            XCTAssertFalse(service.isRunning)
        }
    }

    func test_mockSlideShowService_startTimer_acceptsBoundaryIntervals() {
        let service = MockSlideShowService()

        for interval: TimeInterval in [1, 1800] {
            let result = service.startTimer(interval: interval) {}
            guard case .success = result else {
                return XCTFail("interval \(interval) should be accepted")
            }
            XCTAssertEqual(service.currentInterval, interval)
        }
    }

    // MARK: - MockFileManagerService

    func test_mockFileManagerService_getImageFiles_returnsFilesSortedLikeProduction() async throws {
        let service = MockFileManagerService()
        service.mockImageFiles = ["b.jpg", "c.jpg", "a.jpg"].map(Self.makeImageFile)

        let ascending = try await service.getImageFiles(
            from: URL(fileURLWithPath: "/any"),
            sortBy: .name(ascending: true)
        )
        let descending = try await service.getImageFiles(
            from: URL(fileURLWithPath: "/any"),
            sortBy: .name(ascending: false)
        )

        XCTAssertEqual(ascending.map(\.fileName), ["a.jpg", "b.jpg", "c.jpg"])
        XCTAssertEqual(descending.map(\.fileName), ["c.jpg", "b.jpg", "a.jpg"])
    }

    private static func makeImageFile(named name: String) -> ImageFile {
        ImageFile(
            url: URL(fileURLWithPath: "/test/\(name)"),
            fileName: name,
            fileSize: 1024,
            createdDate: Date(timeIntervalSince1970: 0)
        )
    }
}
