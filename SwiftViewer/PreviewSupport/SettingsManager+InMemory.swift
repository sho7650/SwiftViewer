//
//  SettingsManager+InMemory.swift
//  SwiftViewer
//
//  Test and preview helper. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

extension SettingsManager {
    /// The suite previews and default test doubles use.
    nonisolated static let previewSuiteName = "SwiftViewer.preview"

    /// A settings manager on a throwaway `UserDefaults` suite, starting from defaults.
    ///
    /// The suite is emptied first, so the manager never reads the user's real preferences
    /// or values left by an earlier run. Pass a fixed name (one per test class) rather than
    /// a unique one: `removePersistentDomain` empties a suite but leaves its plist in
    /// Preferences, so unique names would leave a new file behind on every call.
    static func inMemory(suiteName: String = previewSuiteName) -> SettingsManager {
        removeInMemoryStore(suiteName: suiteName)
        guard let userDefaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Could not create UserDefaults suite \(suiteName)")
        }
        return SettingsManager(userDefaults: userDefaults)
    }

    /// Empties a suite made by `inMemory(suiteName:)`.
    nonisolated static func removeInMemoryStore(suiteName: String) {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }
}
#endif
