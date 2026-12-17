//
//  FileManagerService.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import Foundation

enum FileManagerServiceError: Error {
    case directoryNotFound
    case accessDenied
    case readError(Error)
    case symbolicLinkNotAllowed
}

protocol FileManagerServiceProtocol: Sendable {
    func getImageFiles(from url: URL, sortBy: SortType) async throws -> [ImageFile]
}

extension FileManagerServiceProtocol {
    func getImageFiles(from url: URL) async throws -> [ImageFile] {
        try await getImageFiles(from: url, sortBy: .name(ascending: true))
    }
}

final class FileManagerService: FileManagerServiceProtocol, @unchecked Sendable {
    private let fileManager: FileManager
    private let logger = Logger.shared
    
    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }
    
    func getImageFiles(from url: URL, sortBy: SortType = .name(ascending: true)) async throws -> [ImageFile] {
        do {
            // Reject a symlinked source directory outright rather than silently following it.
            if url.resolvingSymlinksInPath().standardizedFileURL.path != url.standardizedFileURL.path {
                logger.warning("Rejecting symbolic-link directory: \(Logger.sanitizePath(url))")
                throw FileManagerServiceError.symbolicLinkNotAllowed
            }

            let contents = try fileManager.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: Array(Self.prefetchedKeys),
                options: [.skipsHiddenFiles]
            )

            let imageFiles = contents.compactMap { makeImageFile(from: $0) }
            return imageFiles.sorted(by: sortBy)
        } catch let error as FileManagerServiceError {
            throw error
        } catch let error as NSError {
            if error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError {
                throw FileManagerServiceError.directoryNotFound
            } else if error.code == NSFileReadNoPermissionError {
                throw FileManagerServiceError.accessDenied
            } else {
                throw FileManagerServiceError.readError(error)
            }
        }
    }

    /// The metadata read for every entry, prefetched by the directory listing itself.
    private static let prefetchedKeys: Set<URLResourceKey> = [.fileSizeKey, .creationDateKey, .isSymbolicLinkKey]

    /// Builds an `ImageFile` from a directory entry, or `nil` if it should be excluded.
    /// The resource values were prefetched by `contentsOfDirectory`, so this costs no extra stat.
    /// Any failure to read the entry fails closed (the entry is excluded).
    private func makeImageFile(from fileURL: URL) -> ImageFile? {
        guard ImageFile.supportedExtensions.contains(fileURL.pathExtension.lowercased()) else {
            return nil
        }

        let values: URLResourceValues
        do {
            values = try fileURL.resourceValues(forKeys: Self.prefetchedKeys)
        } catch {
            logger.debug("Excluding unreadable entry: \(fileURL.lastPathComponent)")
            return nil
        }

        if values.isSymbolicLink == true {
            logger.debug("Skipping symbolic link: \(fileURL.lastPathComponent)")
            return nil
        }
        return Self.makeImageFile(url: fileURL, fileSize: values.fileSize, creationDate: values.creationDate)
    }

    /// Builds the `ImageFile` for a regular file from its metadata.
    ///
    /// A missing creation date becomes `.distantPast`, not "now", so files without one keep
    /// a fixed place in date order instead of moving every time the folder is read.
    static func makeImageFile(url: URL, fileSize: Int?, creationDate: Date?) -> ImageFile {
        ImageFile(
            url: url,
            fileName: url.lastPathComponent,
            fileSize: Int64(fileSize ?? 0),
            createdDate: creationDate ?? .distantPast
        )
    }
}
