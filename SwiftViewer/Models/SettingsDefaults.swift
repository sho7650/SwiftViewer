//
//  SettingsDefaults.swift
//  SwiftViewer
//
//  Single source of truth for setting defaults and valid ranges.
//

import Foundation

/// Values a setting has before the user changes it.
enum SettingsDefaults {
    static let slideShowInterval: TimeInterval = 10.0
    static let sortType: SortType = .name(ascending: true)
    static let displayMode: DisplayMode = .fit
    static let autoHideDelay: TimeInterval = 3.0
    static let animationDurations: [AnimationType: TimeInterval] =
        Dictionary(uniqueKeysWithValues: AnimationType.allCases.map { ($0, $0.defaultDuration) })
    static let blurRadius: Double = 20.0
    static let blurOpacity: Double = 0.3
    static let loggingLevel: LogLevel = .info
    static let windowPosition: WindowPosition = .normal
    static let transitionType: TransitionType = .crossDissolve
    static let cacheMemoryLimitPercentage: Double = 15.0
    static let cacheCountLimit: Int = 100
    static let cachePreloadWindow: Int = 10
}

/// Values a setting accepts. Stored values outside a range are clamped into it.
enum SettingsRanges {
    static let slideshowInterval: ClosedRange<TimeInterval> = 1.0...1800.0
    static let autoHideDelay: ClosedRange<TimeInterval> = 1.0...60.0
    static let blurRadius: ClosedRange<Double> = 0.0...50.0
    static let blurOpacity: ClosedRange<Double> = 0.0...1.0
    static let animationDuration: ClosedRange<TimeInterval> = 0.1...5.0
    static let cacheMemoryPercentage: ClosedRange<Double> = 1.0...50.0
    static let cacheCountLimit: ClosedRange<Int> = 10...1000
    static let cachePreloadWindow: ClosedRange<Int> = 1...100

    /// Formats a range for UI text, e.g. "1.0 - 60.0" with one fraction digit.
    static func describe(_ range: ClosedRange<Double>, fractionDigits: Int) -> String {
        let format = "%.\(fractionDigits)f"
        return "\(String(format: format, range.lowerBound)) - \(String(format: format, range.upperBound))"
    }
}

extension ClosedRange {
    /// Returns the value limited to this range.
    func clamp(_ value: Bound) -> Bound {
        Swift.min(Swift.max(value, lowerBound), upperBound)
    }
}
