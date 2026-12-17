//
//  IsolatedSettings.swift
//  SwiftViewerTests
//
//  Settings for tests on a suite owned by the test class, emptied when the test ends.
//

import XCTest
@testable import SwiftViewer

extension XCTestCase {
    /// Fresh settings on this test class's own `UserDefaults` suite.
    ///
    /// The suite name is fixed per class (plus `tag`, for tests that need several), so a
    /// test run leaves at most one empty plist per suite in Preferences, and classes
    /// running in parallel never share a suite. The suite is emptied before use and again
    /// when the current test ends.
    @MainActor
    func makeIsolatedSettings(tag: String = "") -> SettingsManager {
        let suiteName = "SwiftViewerTests.\(String(describing: type(of: self)))\(tag)"
        let settings = SettingsManager.inMemory(suiteName: suiteName)
        addTeardownBlock {
            SettingsManager.removeInMemoryStore(suiteName: suiteName)
        }
        return settings
    }
}
