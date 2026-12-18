//
//  WindowControllerTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/28.
//

import XCTest
import AppKit
@testable import SwiftViewer

// XCTest runs setUp, each test and tearDown on the main thread, so the fixtures are
// main-thread confined; `@unchecked Sendable` lets setUp hand them to `MainActor.assumeIsolated`.
@MainActor
final class WindowControllerTests: XCTestCase, @unchecked Sendable {
    
    var sut: WindowController!
    var mockWindow: MockNSWindow!
    
    override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            mockWindow = MockNSWindow()
            sut = WindowController()
        }
    }
    
    override func tearDown() {
        MainActor.assumeIsolated {
            sut = nil
            mockWindow = nil
        }
        super.tearDown()
    }
    
    // MARK: - Window Level Tests

    func test_setLevel_alwaysOnTop_setsFloatingLevel() {
        sut.attach(mockWindow)

        sut.setLevel(.alwaysOnTop)

        XCTAssertEqual(mockWindow.level, .floating)
    }

    func test_setLevel_alwaysOnBottom_setsDesktopLevel() {
        sut.attach(mockWindow)

        sut.setLevel(.alwaysOnBottom)

        XCTAssertEqual(mockWindow.level, .init(Int(CGWindowLevelForKey(.desktopWindow))))
    }

    func test_setLevel_normal_setsNormalLevel() {
        sut.attach(mockWindow)
        sut.setLevel(.alwaysOnTop)

        sut.setLevel(.normal)

        XCTAssertEqual(mockWindow.level, .normal)
    }

    func test_setLevel_withNoWindow_isAppliedWhenWindowAttaches() {
        sut.setLevel(.alwaysOnTop)

        sut.attach(mockWindow)

        XCTAssertEqual(mockWindow.level, .floating)
    }

    func test_attach_allowsFullScreen() {
        sut.attach(mockWindow)

        XCTAssertTrue(mockWindow.collectionBehavior.contains(.fullScreenPrimary))
    }

    // MARK: - Full Screen Tests

    func test_willEnterFullScreen_dropsToNormalLevel() {
        sut.attach(mockWindow)
        sut.setLevel(.alwaysOnTop)

        NotificationCenter.default.post(name: NSWindow.willEnterFullScreenNotification, object: mockWindow)

        XCTAssertEqual(mockWindow.level, .normal)
    }

    func test_didExitFullScreen_restoresChosenLevel() {
        sut.attach(mockWindow)
        sut.setLevel(.alwaysOnTop)
        NotificationCenter.default.post(name: NSWindow.willEnterFullScreenNotification, object: mockWindow)

        NotificationCenter.default.post(name: NSWindow.didExitFullScreenNotification, object: mockWindow)

        XCTAssertEqual(mockWindow.level, .floating)
    }

    func test_fullScreenNotificationsFromAnotherWindow_areIgnored() {
        sut.attach(mockWindow)
        sut.setLevel(.alwaysOnTop)

        NotificationCenter.default.post(name: NSWindow.willEnterFullScreenNotification, object: MockNSWindow())

        XCTAssertEqual(mockWindow.level, .floating)
    }
}

// MARK: - Mock NSWindow

final class MockNSWindow: NSWindow {
    private var _level: NSWindow.Level = .normal
    
    override var level: NSWindow.Level {
        get { _level }
        set { _level = newValue }
    }
    
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
    }
}