//
//  FolderPicker.swift
//  SwiftViewer
//
//  The one place that asks the user for a folder of images.
//

import AppKit

/// Presents the folder panel and validates dropped folders.
///
/// An `NSOpenPanel` is used rather than SwiftUI's `.fileImporter`, because the panel has
/// to take the main window's level: when the window floats ("Always on Top"), a panel at
/// the normal level would open behind it, and `.fileImporter` offers no way to set that.
@MainActor
enum FolderPicker {
    /// Shows the panel and calls `onSelect` with the chosen folder; cancelling does nothing.
    static func present(onSelect: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = false

        if let keyWindow = NSApp.keyWindow {
            panel.level = keyWindow.level
            Logger.shared.debug("[FolderPicker] Panel inheriting level: \(keyWindow.level.rawValue)")
        } else {
            Logger.shared.warning("[FolderPicker] No key window for panel level inheritance")
        }

        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            Logger.shared.info("[FolderPicker] Folder selected: \(Logger.sanitizePath(url))")
            onSelect(url)
        }
    }

    /// Whether `url` names an existing directory on disk.
    ///
    /// Asks the file system rather than trusting a trailing slash: URLs dropped from
    /// Finder do not always carry one.
    nonisolated static func isFolder(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        return (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }
}
