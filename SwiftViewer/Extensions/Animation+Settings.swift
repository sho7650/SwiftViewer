//
//  Animation+Settings.swift
//  SwiftViewer
//
//  Created on 2025/08/26.
//

import SwiftUI

/// Supplies animation durations to `Animation.fromSettings`, injected once at app launch.
///
/// Defaults to each type's built-in duration so tests and previews work without wiring.
/// The many static `fromSettings` call sites (including inside `ButtonStyle`s where
/// per-call injection is impractical) read this single provider instead of a global singleton.
/// Main-actor isolated because the settings it reads are, which also rules out data races.
@MainActor
enum AnimationDurationProvider {
    private(set) static var duration: @MainActor (AnimationType) -> TimeInterval = { $0.defaultDuration }

    /// Wires the provider to a settings manager. Call once from the app entry point.
    static func configure(with settingsManager: SettingsManager) {
        duration = { settingsManager.animationDuration(for: $0) }
    }
}

extension Animation {
    /// Returns an animation with duration from settings
    /// - Parameter type: The type of animation to retrieve duration for
    /// - Returns: An easeInOut animation with the configured duration
    @MainActor
    static func fromSettings(_ type: AnimationType) -> Animation {
        .easeInOut(duration: AnimationDurationProvider.duration(type))
    }
}
