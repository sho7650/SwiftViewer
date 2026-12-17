//
//  WindowController.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/28.
//

import AppKit

/// The window commands the view models need, without exposing AppKit to them.
@MainActor
protocol WindowControlling: AnyObject {
    /// Keeps the viewer window above, below or among other windows.
    func setLevel(_ position: WindowPosition)
    /// Takes the viewer window into or out of full screen.
    func toggleFullScreen()
}

/// Drives the viewer window through AppKit.
///
/// The window is handed over by `WindowAccessor` from the viewer's own view hierarchy,
/// so the Settings window or a panel is never picked up by mistake. Full screen needs
/// the normal level, so the chosen level is lifted while the window is full screen and
/// put back when AppKit reports that it has left — however full screen was entered
/// (menu, green button or ⌃⌘F).
@MainActor
final class WindowController: WindowControlling {
    private weak var window: NSWindow?
    private var position: WindowPosition = .normal
    private var fullScreenObservers: [NSObjectProtocol] = []
    private let logger = Logger.shared

    isolated deinit {
        removeFullScreenObservers()
    }

    /// Adopts the viewer window and applies the chosen level to it.
    func attach(_ window: NSWindow) {
        guard window !== self.window else { return }
        self.window = window
        window.collectionBehavior.insert(.fullScreenPrimary)
        observeFullScreen(of: window)
        applyLevel()
        logger.debug("[WindowController] Attached window, level: \(position)")
    }

    /// The device-pixel size of the screen the viewer window is on (the main screen
    /// before the window is attached), or `nil` when there is no screen.
    var screenPixelSize: CGSize? {
        guard let screen = window?.screen ?? NSScreen.main else { return nil }
        let scale = screen.backingScaleFactor
        return CGSize(width: screen.frame.width * scale, height: screen.frame.height * scale)
    }

    func setLevel(_ position: WindowPosition) {
        self.position = position
        applyLevel()
    }

    func toggleFullScreen() {
        guard let window else {
            logger.warning("[WindowController] No window to toggle full screen")
            return
        }
        if !window.styleMask.contains(.fullScreen) {
            window.level = .normal
        }
        window.toggleFullScreen(nil)
    }

    // MARK: - Level

    /// The AppKit level for a position.
    static func level(for position: WindowPosition) -> NSWindow.Level {
        switch position {
        case .normal:
            return .normal
        case .alwaysOnTop:
            return .floating
        case .alwaysOnBottom:
            return NSWindow.Level(Int(CGWindowLevelForKey(.desktopWindow)))
        }
    }

    private func applyLevel() {
        guard let window, !window.styleMask.contains(.fullScreen) else { return }
        window.level = Self.level(for: position)
    }

    // MARK: - Full Screen

    private func observeFullScreen(of window: NSWindow) {
        removeFullScreenObservers()
        let center = NotificationCenter.default
        let willEnter = center.addObserver(
            forName: NSWindow.willEnterFullScreenNotification, object: window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.window?.level = .normal }
        }
        let didExit = center.addObserver(
            forName: NSWindow.didExitFullScreenNotification, object: window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.applyLevel() }
        }
        fullScreenObservers = [willEnter, didExit]
    }

    private func removeFullScreenObservers() {
        fullScreenObservers.forEach(NotificationCenter.default.removeObserver)
        fullScreenObservers = []
    }
}
