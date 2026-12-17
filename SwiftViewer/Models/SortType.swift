//
//  SortType.swift
//  SwiftViewer
//
//  How a folder's images are ordered for display.
//

import Foundation

enum SortType: Equatable {
    case name(ascending: Bool)
    case date(ascending: Bool)
    case size(ascending: Bool)
    case random
}

extension SortType {
    /// Stable string stored in user defaults. These values are persisted, so never change them.
    var storageKey: String {
        switch self {
        case .name(let ascending):
            return ascending ? "name_ascending" : "name_descending"
        case .date(let ascending):
            return ascending ? "date_ascending" : "date_descending"
        case .size(let ascending):
            return ascending ? "size_ascending" : "size_descending"
        case .random:
            return "random"
        }
    }

    /// Restores a sort type from its `storageKey`. Returns nil for an unknown string.
    init?(storageKey: String) {
        switch storageKey {
        case "name_ascending": self = .name(ascending: true)
        case "name_descending": self = .name(ascending: false)
        case "date_ascending": self = .date(ascending: true)
        case "date_descending": self = .date(ascending: false)
        case "size_ascending": self = .size(ascending: true)
        case "size_descending": self = .size(ascending: false)
        case "random": self = .random
        default: return nil
        }
    }
}

extension Array where Element == ImageFile {
    /// Returns the images ordered by the given sort type.
    func sorted(by sortType: SortType) -> [ImageFile] {
        switch sortType {
        case .name(let ascending):
            // Finder order: numbers compare by value ("img2" before "img10"), case-insensitively.
            let order: ComparisonResult = ascending ? .orderedAscending : .orderedDescending
            return sorted { $0.fileName.localizedStandardCompare($1.fileName) == order }
        case .date(let ascending):
            return sorted { ascending ? $0.createdDate < $1.createdDate : $0.createdDate > $1.createdDate }
        case .size(let ascending):
            return sorted { ascending ? $0.fileSize < $1.fileSize : $0.fileSize > $1.fileSize }
        case .random:
            return shuffled()
        }
    }
}
