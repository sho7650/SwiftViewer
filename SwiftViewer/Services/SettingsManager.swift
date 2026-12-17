//
//  SettingsManager.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import Foundation
import Observation

enum SettingsKeys {
    static let debugLoggingEnabled = "debugLoggingEnabled"
    static let loggingLevel = "loggingLevel"
    static let slideShowInterval = "slideShowInterval"
    static let repeatEnabled = "repeatEnabled"
    static let sortType = "sortType"
    static let displayMode = "displayMode"
    static let autoHideDelay = "autoHideDelay"
    static let animationDurations = "animationDurations"
    static let blurRadius = "blurRadius"
    static let blurRadiusSet = "blurRadiusSet"
    static let blurOpacity = "blurOpacity"
    static let blurOpacitySet = "blurOpacitySet"
    static let windowPosition = "windowPosition"
    static let transitionType = "transitionType"
    static let cacheMemoryLimitPercentage = "cacheMemoryLimitPercentage"
    static let cacheMemoryLimitPercentageSet = "cacheMemoryLimitPercentageSet"
    static let cacheCountLimit = "cacheCountLimit"
    static let cachePreloadWindow = "cachePreloadWindow"
}

/// App preferences backed by `UserDefaults`.
///
/// Each setting is a stored, observable property loaded once at init and written
/// back on every change, so SwiftUI views that read a setting re-render when it changes.
/// Ranged settings are clamped before they are stored and observed.
@MainActor
@Observable
final class SettingsManager {
    @ObservationIgnored private let userDefaults: UserDefaults

    var slideShowInterval: TimeInterval {
        didSet { storeClamped(\.slideShowInterval, in: SettingsRanges.slideshowInterval, key: SettingsKeys.slideShowInterval) }
    }

    var repeatEnabled: Bool {
        didSet { userDefaults.set(repeatEnabled, forKey: SettingsKeys.repeatEnabled) }
    }

    var sortType: SortType {
        didSet { userDefaults.set(sortType.storageKey, forKey: SettingsKeys.sortType) }
    }

    var displayMode: DisplayMode {
        didSet { userDefaults.set(displayMode.rawValue, forKey: SettingsKeys.displayMode) }
    }

    var debugLoggingEnabled: Bool {
        didSet { userDefaults.set(debugLoggingEnabled, forKey: SettingsKeys.debugLoggingEnabled) }
    }

    var autoHideDelay: TimeInterval {
        didSet { storeClamped(\.autoHideDelay, in: SettingsRanges.autoHideDelay, key: SettingsKeys.autoHideDelay) }
    }

    var animationDurations: [AnimationType: TimeInterval] {
        didSet { storeAnimationDurations() }
    }

    var blurRadius: Double {
        didSet {
            storeClamped(\.blurRadius, in: SettingsRanges.blurRadius, key: SettingsKeys.blurRadius,
                         flagKey: SettingsKeys.blurRadiusSet)
        }
    }

    var blurOpacity: Double {
        didSet {
            storeClamped(\.blurOpacity, in: SettingsRanges.blurOpacity, key: SettingsKeys.blurOpacity,
                         flagKey: SettingsKeys.blurOpacitySet)
        }
    }

    var loggingLevel: LogLevel {
        didSet { userDefaults.set(String(loggingLevel.rawValue), forKey: SettingsKeys.loggingLevel) }
    }

    var windowPosition: WindowPosition {
        didSet { userDefaults.set(windowPosition.rawValue, forKey: SettingsKeys.windowPosition) }
    }

    var transitionType: TransitionType {
        didSet { userDefaults.set(transitionType.rawValue, forKey: SettingsKeys.transitionType) }
    }

    /// Share of system memory the image cache may use, in percent.
    var cacheMemoryLimitPercentage: Double {
        didSet {
            storeClamped(\.cacheMemoryLimitPercentage, in: SettingsRanges.cacheMemoryPercentage,
                         key: SettingsKeys.cacheMemoryLimitPercentage,
                         flagKey: SettingsKeys.cacheMemoryLimitPercentageSet)
        }
    }

    /// Maximum number of cached images.
    var cacheCountLimit: Int {
        didSet { storeClamped(\.cacheCountLimit, in: SettingsRanges.cacheCountLimit, key: SettingsKeys.cacheCountLimit) }
    }

    /// Number of neighbouring images to preload.
    var cachePreloadWindow: Int {
        didSet {
            storeClamped(\.cachePreloadWindow, in: SettingsRanges.cachePreloadWindow, key: SettingsKeys.cachePreloadWindow)
        }
    }

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let stored = StoredSettings(userDefaults: userDefaults)
        slideShowInterval = stored.slideShowInterval
        repeatEnabled = stored.repeatEnabled
        sortType = stored.sortType
        displayMode = stored.displayMode
        debugLoggingEnabled = stored.debugLoggingEnabled
        autoHideDelay = stored.autoHideDelay
        animationDurations = stored.animationDurations
        blurRadius = stored.blurRadius
        blurOpacity = stored.blurOpacity
        loggingLevel = stored.loggingLevel
        windowPosition = stored.windowPosition
        transitionType = stored.transitionType
        cacheMemoryLimitPercentage = stored.cacheMemoryLimitPercentage
        cacheCountLimit = stored.cacheCountLimit
        cachePreloadWindow = stored.cachePreloadWindow
    }

    /// Duration for an animation type, falling back to its default when none is stored.
    func animationDuration(for type: AnimationType) -> TimeInterval {
        animationDurations[type] ?? type.defaultDuration
    }

    // MARK: - Persistence

    /// Clamps the property into `range` and stores the clamped value.
    ///
    /// Writing the clamped value back re-enters `didSet` at most once: on that pass the
    /// value is already in range, so the write-back branch is skipped.
    private func storeClamped<Value: Comparable>(
        _ keyPath: ReferenceWritableKeyPath<SettingsManager, Value>,
        in range: ClosedRange<Value>,
        key: String,
        flagKey: String? = nil
    ) {
        let value = self[keyPath: keyPath]
        let clamped = range.clamp(value)
        if clamped != value {
            self[keyPath: keyPath] = clamped
        }
        userDefaults.set(clamped, forKey: key)
        if let flagKey {
            userDefaults.set(true, forKey: flagKey)
        }
    }

    private func storeAnimationDurations() {
        do {
            let data = try JSONEncoder().encode(animationDurations)
            userDefaults.set(data, forKey: SettingsKeys.animationDurations)
        } catch {
            Logger.shared.warning("Failed to encode animationDurations: \(error.localizedDescription)")
        }
    }
}

/// Decodes the persisted settings, applying defaults, legacy formats and clamping.
private struct StoredSettings {
    let userDefaults: UserDefaults

    var slideShowInterval: TimeInterval {
        let interval = userDefaults.double(forKey: SettingsKeys.slideShowInterval)
        return interval > 0 ? SettingsRanges.slideshowInterval.clamp(interval) : SettingsDefaults.slideShowInterval
    }

    var repeatEnabled: Bool {
        userDefaults.bool(forKey: SettingsKeys.repeatEnabled)
    }

    var sortType: SortType {
        userDefaults.string(forKey: SettingsKeys.sortType)
            .flatMap(SortType.init(storageKey:)) ?? SettingsDefaults.sortType
    }

    var displayMode: DisplayMode {
        userDefaults.string(forKey: SettingsKeys.displayMode)
            .flatMap(DisplayMode.init(rawValue:)) ?? SettingsDefaults.displayMode
    }

    var debugLoggingEnabled: Bool {
        userDefaults.bool(forKey: SettingsKeys.debugLoggingEnabled)
    }

    var autoHideDelay: TimeInterval {
        let delay = userDefaults.double(forKey: SettingsKeys.autoHideDelay)
        return delay > 0 ? SettingsRanges.autoHideDelay.clamp(delay) : SettingsDefaults.autoHideDelay
    }

    var animationDurations: [AnimationType: TimeInterval] {
        guard let data = userDefaults.data(forKey: SettingsKeys.animationDurations) else {
            return SettingsDefaults.animationDurations
        }
        do {
            return try JSONDecoder().decode([AnimationType: TimeInterval].self, from: data)
        } catch {
            Logger.shared.warning("Failed to decode animationDurations: \(error.localizedDescription)")
            return SettingsDefaults.animationDurations
        }
    }

    var blurRadius: Double {
        flaggedDouble(key: SettingsKeys.blurRadius, flagKey: SettingsKeys.blurRadiusSet,
                      range: SettingsRanges.blurRadius, default: SettingsDefaults.blurRadius)
    }

    var blurOpacity: Double {
        flaggedDouble(key: SettingsKeys.blurOpacity, flagKey: SettingsKeys.blurOpacitySet,
                      range: SettingsRanges.blurOpacity, default: SettingsDefaults.blurOpacity)
    }

    var loggingLevel: LogLevel {
        userDefaults.string(forKey: SettingsKeys.loggingLevel)
            .flatMap { LogLevel(rawValue: Int($0) ?? 1) } ?? SettingsDefaults.loggingLevel
    }

    var windowPosition: WindowPosition {
        userDefaults.string(forKey: SettingsKeys.windowPosition)
            .flatMap(WindowPosition.init(rawValue:)) ?? SettingsDefaults.windowPosition
    }

    var transitionType: TransitionType {
        userDefaults.string(forKey: SettingsKeys.transitionType)
            .flatMap(TransitionType.init(rawValue:)) ?? SettingsDefaults.transitionType
    }

    var cacheMemoryLimitPercentage: Double {
        flaggedDouble(key: SettingsKeys.cacheMemoryLimitPercentage,
                      flagKey: SettingsKeys.cacheMemoryLimitPercentageSet,
                      range: SettingsRanges.cacheMemoryPercentage,
                      default: SettingsDefaults.cacheMemoryLimitPercentage)
    }

    var cacheCountLimit: Int {
        let limit = userDefaults.integer(forKey: SettingsKeys.cacheCountLimit)
        return limit > 0 ? SettingsRanges.cacheCountLimit.clamp(limit) : SettingsDefaults.cacheCountLimit
    }

    var cachePreloadWindow: Int {
        let window = userDefaults.integer(forKey: SettingsKeys.cachePreloadWindow)
        return window > 0 ? SettingsRanges.cachePreloadWindow.clamp(window) : SettingsDefaults.cachePreloadWindow
    }

    /// Reads a double whose legitimate value may be 0. A stored 0 counts only when
    /// `flagKey` records that the user set it; otherwise the default applies.
    private func flaggedDouble(key: String, flagKey: String, range: ClosedRange<Double>, default defaultValue: Double) -> Double {
        let value = userDefaults.double(forKey: key)
        if value == 0 && !userDefaults.bool(forKey: flagKey) {
            return defaultValue
        }
        return range.clamp(value)
    }
}
