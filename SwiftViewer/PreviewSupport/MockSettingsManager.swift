//
//  MockSettingsManager.swift
//  SwiftViewer
//
//  Test and preview double. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import Foundation

final class MockSettingsManager: SettingsManagerProtocol {
    var slideShowInterval: TimeInterval = 10.0
    var repeatEnabled: Bool = false
    var sortType: SortType = .name(ascending: true)
    var debugLoggingEnabled: Bool = false
    
    // Phase 1 new properties
    var autoHideDelay: TimeInterval = 3.0
    var animationDurations: [AnimationType: TimeInterval] = [
        .control: 0.3,
        .transition: 0.2,
        .feedback: 0.1
    ]
    var blurRadius: Double = 20.0
    var blurOpacity: Double = 0.3
    var loggingLevel: LogLevel = .info
    var windowPosition: WindowPosition = .normal
    
    // Image transition support
    var transitionType: TransitionType = .crossDissolve
    
    // Cache configuration properties
    var cacheMemoryLimitPercentage: Double = 15.0
    var cacheCountLimit: Int = 100
    var cachePreloadWindow: Int = 10
}
#endif
