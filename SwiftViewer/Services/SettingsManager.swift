//
//  SettingsManager.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import Foundation

protocol SettingsManagerProtocol: AnyObject {
    // Existing properties
    var slideShowInterval: TimeInterval { get set }
    var repeatEnabled: Bool { get set }
    var sortType: SortType { get set }
    var debugLoggingEnabled: Bool { get set }
    
    // Phase 1 new properties
    var autoHideDelay: TimeInterval { get set }
    var animationDurations: [AnimationType: TimeInterval] { get set }
    var blurRadius: Double { get set }
    var blurOpacity: Double { get set }
    var loggingLevel: LogLevel { get set }
    var windowPosition: WindowPosition { get set }
    
    // Image transition support
    var transitionType: TransitionType { get set }
    
    // Cache configuration properties
    var cacheMemoryLimitPercentage: Double { get set } // 1-50% of system memory
    var cacheCountLimit: Int { get set } // Max number of cached images
    var cachePreloadWindow: Int { get set } // Number of neighbouring images to preload
}

extension SettingsManagerProtocol {
    /// Duration for an animation type, falling back to its default when none is stored.
    func animationDuration(for type: AnimationType) -> TimeInterval {
        animationDurations[type] ?? type.defaultDuration
    }
}

enum SettingsKeys {
    static let debugLoggingEnabled = "debugLoggingEnabled"
    static let loggingLevel = "loggingLevel"
    static let slideShowInterval = "slideShowInterval"
    static let repeatEnabled = "repeatEnabled"
    static let sortType = "sortType"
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

final class SettingsManager: SettingsManagerProtocol {
    private let userDefaults: UserDefaults
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }
    
    var slideShowInterval: TimeInterval {
        get {
            let interval = userDefaults.double(forKey: SettingsKeys.slideShowInterval)
            return interval > 0 ? interval : SettingsDefaults.slideShowInterval
        }
        set {
            let validatedValue = SettingsRanges.slideshowInterval.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.slideShowInterval)
        }
    }
    
    var repeatEnabled: Bool {
        get {
            userDefaults.bool(forKey: SettingsKeys.repeatEnabled)
        }
        set {
            userDefaults.set(newValue, forKey: SettingsKeys.repeatEnabled)
        }
    }
    
    var sortType: SortType {
        get {
            userDefaults.string(forKey: SettingsKeys.sortType)
                .flatMap(SortType.init(storageKey:)) ?? SettingsDefaults.sortType
        }
        set {
            userDefaults.set(newValue.storageKey, forKey: SettingsKeys.sortType)
        }
    }
    
    var debugLoggingEnabled: Bool {
        get {
            userDefaults.bool(forKey: SettingsKeys.debugLoggingEnabled)
        }
        set {
            userDefaults.set(newValue, forKey: SettingsKeys.debugLoggingEnabled)
        }
    }
    
    // MARK: - Phase 1 New Properties
    
    var autoHideDelay: TimeInterval {
        get {
            let delay = userDefaults.double(forKey: SettingsKeys.autoHideDelay)
            return delay > 0 ? delay : SettingsDefaults.autoHideDelay
        }
        set {
            let validatedValue = SettingsRanges.autoHideDelay.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.autoHideDelay)
        }
    }
    
    var animationDurations: [AnimationType: TimeInterval] {
        get {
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
        set {
            do {
                let data = try JSONEncoder().encode(newValue)
                userDefaults.set(data, forKey: SettingsKeys.animationDurations)
            } catch {
                Logger.shared.warning("Failed to encode animationDurations: \(error.localizedDescription)")
            }
        }
    }
    
    var blurRadius: Double {
        get {
            let radius = userDefaults.double(forKey: SettingsKeys.blurRadius)
            if radius == 0 && !userDefaults.bool(forKey: SettingsKeys.blurRadiusSet) {
                return SettingsDefaults.blurRadius
            }
            return SettingsRanges.blurRadius.clamp(radius)
        }
        set {
            let validatedValue = SettingsRanges.blurRadius.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.blurRadius)
            userDefaults.set(true, forKey: SettingsKeys.blurRadiusSet)
        }
    }
    
    var blurOpacity: Double {
        get {
            let opacity = userDefaults.double(forKey: SettingsKeys.blurOpacity)
            if opacity == 0 && !userDefaults.bool(forKey: SettingsKeys.blurOpacitySet) {
                return SettingsDefaults.blurOpacity
            }
            return opacity
        }
        set {
            let validatedValue = SettingsRanges.blurOpacity.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.blurOpacity)
            userDefaults.set(true, forKey: SettingsKeys.blurOpacitySet)
        }
    }
    
    var loggingLevel: LogLevel {
        get {
            if let levelString = userDefaults.string(forKey: SettingsKeys.loggingLevel),
               let level = LogLevel(rawValue: Int(levelString) ?? 1) {
                return level
            }
            return SettingsDefaults.loggingLevel
        }
        set {
            userDefaults.set(String(newValue.rawValue), forKey: SettingsKeys.loggingLevel)
        }
    }
    
    var windowPosition: WindowPosition {
        get {
            if let positionString = userDefaults.string(forKey: SettingsKeys.windowPosition),
               let position = WindowPosition(rawValue: positionString) {
                return position
            }
            return SettingsDefaults.windowPosition
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: SettingsKeys.windowPosition)
        }
    }
    
    var transitionType: TransitionType {
        get {
            if let transitionString = userDefaults.string(forKey: SettingsKeys.transitionType),
               let type = TransitionType(rawValue: transitionString) {
                return type
            }
            return SettingsDefaults.transitionType
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: SettingsKeys.transitionType)
        }
    }
    
    // MARK: - Cache Configuration Properties
    
    var cacheMemoryLimitPercentage: Double {
        get {
            let percentage = userDefaults.double(forKey: SettingsKeys.cacheMemoryLimitPercentage)
            if percentage == 0 && !userDefaults.bool(forKey: SettingsKeys.cacheMemoryLimitPercentageSet) {
                return SettingsDefaults.cacheMemoryLimitPercentage
            }
            return SettingsRanges.cacheMemoryPercentage.clamp(percentage)
        }
        set {
            let validatedValue = SettingsRanges.cacheMemoryPercentage.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.cacheMemoryLimitPercentage)
            userDefaults.set(true, forKey: SettingsKeys.cacheMemoryLimitPercentageSet)
        }
    }
    
    var cacheCountLimit: Int {
        get {
            let limit = userDefaults.integer(forKey: SettingsKeys.cacheCountLimit)
            return limit > 0 ? limit : SettingsDefaults.cacheCountLimit
        }
        set {
            let validatedValue = SettingsRanges.cacheCountLimit.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.cacheCountLimit)
        }
    }

    var cachePreloadWindow: Int {
        get {
            let window = userDefaults.integer(forKey: SettingsKeys.cachePreloadWindow)
            return window > 0 ? window : SettingsDefaults.cachePreloadWindow
        }
        set {
            let validatedValue = SettingsRanges.cachePreloadWindow.clamp(newValue)
            userDefaults.set(validatedValue, forKey: SettingsKeys.cachePreloadWindow)
        }
    }
}
