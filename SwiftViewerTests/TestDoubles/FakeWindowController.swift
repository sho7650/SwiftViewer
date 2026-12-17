//
//  FakeWindowController.swift
//  SwiftViewerTests
//
//  Records the window commands a view model sends, in place of the AppKit window.
//

@testable import SwiftViewer

@MainActor
final class FakeWindowController: WindowControlling {
    private(set) var levels: [WindowPosition] = []
    private(set) var fullScreenToggleCount = 0

    func setLevel(_ position: WindowPosition) {
        levels.append(position)
    }

    func toggleFullScreen() {
        fullScreenToggleCount += 1
    }
}
