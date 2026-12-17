//
//  MockSettingsManager.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

final class MockSettingsManager: SettingsManagerProtocol {
    var slideShowInterval: TimeInterval = SettingsDefaults.slideShowInterval
    var repeatEnabled: Bool = false
    var sortType: SortType = SettingsDefaults.sortType
    var debugLoggingEnabled: Bool = false
    
    // Phase 1 new properties
    var autoHideDelay: TimeInterval = SettingsDefaults.autoHideDelay
    var animationDurations: [AnimationType: TimeInterval] = SettingsDefaults.animationDurations
    var blurRadius: Double = SettingsDefaults.blurRadius
    var blurOpacity: Double = SettingsDefaults.blurOpacity
    var loggingLevel: LogLevel = SettingsDefaults.loggingLevel
    var windowPosition: WindowPosition = SettingsDefaults.windowPosition
    
    // Image transition support
    var transitionType: TransitionType = SettingsDefaults.transitionType
    
    // Cache configuration properties
    var cacheMemoryLimitPercentage: Double = SettingsDefaults.cacheMemoryLimitPercentage
    var cacheCountLimit: Int = SettingsDefaults.cacheCountLimit
    var cachePreloadWindow: Int = SettingsDefaults.cachePreloadWindow
}
#endif
