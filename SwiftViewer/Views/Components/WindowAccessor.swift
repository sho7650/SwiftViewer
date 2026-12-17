//
//  WindowAccessor.swift
//  SwiftViewer
//
//  Hands the NSWindow that hosts a SwiftUI view to a callback.
//

import AppKit
import SwiftUI

/// An invisible view that reports the window it is placed in, so window control
/// works on the window that shows this content instead of guessing from `NSApp.windows`.
struct WindowAccessor: NSViewRepresentable {
    let onWindow: @MainActor (NSWindow) -> Void

    func makeNSView(context: Context) -> WindowReportingView {
        WindowReportingView(onWindow: onWindow)
    }

    func updateNSView(_ nsView: WindowReportingView, context: Context) {}
}

/// Calls `onWindow` each time the view is placed in a window.
final class WindowReportingView: NSView {
    private let onWindow: @MainActor (NSWindow) -> Void

    init(onWindow: @escaping @MainActor (NSWindow) -> Void) {
        self.onWindow = onWindow
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window {
            onWindow(window)
        }
    }
}
