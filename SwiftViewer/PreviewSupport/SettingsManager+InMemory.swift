//
//  SettingsManager+InMemory.swift
//  SwiftViewer
//
//  Test and preview helper. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

extension SettingsManager {
    /// A settings manager on a uniquely named `UserDefaults` suite, starting from defaults.
    ///
    /// Each call gets its own suite, so previews and tests never read or write the
    /// user's real preferences or each other's values.
    static func inMemory() -> SettingsManager {
        let suiteName = "SwiftViewer.inMemory.\(UUID().uuidString)"
        guard let userDefaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Could not create UserDefaults suite \(suiteName)")
        }
        return SettingsManager(userDefaults: userDefaults)
    }
}
#endif
