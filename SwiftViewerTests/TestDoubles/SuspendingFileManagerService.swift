//
//  SuspendingFileManagerService.swift
//  SwiftViewerTests
//
//  A file service whose folder reads finish only when the test says so, to order races.
//

import Foundation
import Synchronization
@testable import SwiftViewer

final class SuspendingFileManagerService: FileManagerServiceProtocol {
    private let pending = Mutex<[URL: CheckedContinuation<[ImageFile], Error>]>([:])

    func getImageFiles(from url: URL, sortBy: SortType) async throws -> [ImageFile] {
        try await withCheckedThrowingContinuation { continuation in
            pending.withLock { $0[url] = continuation }
        }
    }

    /// Whether a read of `url` is waiting to be finished.
    func isWaiting(for url: URL) -> Bool {
        pending.withLock { $0[url] != nil }
    }

    /// Finishes the waiting read of `url` with `files`.
    func finish(_ url: URL, with files: [ImageFile]) {
        let continuation = pending.withLock { $0.removeValue(forKey: url) }
        continuation?.resume(returning: files)
    }
}
