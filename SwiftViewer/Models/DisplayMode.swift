//
//  DisplayMode.swift
//  SwiftViewer
//
//  How the current image is fitted within the window.
//

import Foundation

/// The raw value is the persisted storage key; keep it stable.
enum DisplayMode: String, CaseIterable {
    case fit
    case fill

    /// Label shown in the Display Mode menu.
    var displayName: String {
        switch self {
        case .fit: "Fit to Window"
        case .fill: "Fill Window"
        }
    }
}
