//
//  LoggerTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/21.
//

import XCTest
@testable import SwiftViewer

final class LoggerTests: XCTestCase {

    private static let suiteName = "SwiftViewerTests.LoggerTests"
    private var userDefaults: UserDefaults!
    private var logger: Logger!

    override func setUp() {
        super.setUp()
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
        userDefaults = UserDefaults(suiteName: Self.suiteName)
        logger = Logger(userDefaults: userDefaults)
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
        logger = nil
        userDefaults = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests
    
    func test_logger_shared_instance_is_singleton() {
        // Given
        let logger1 = Logger.shared
        let logger2 = Logger.shared
        
        // Then
        XCTAssertTrue(logger1 === logger2, "Logger.shared should return the same instance")
    }
    
    // MARK: - Debug Mode Tests

    func test_shouldLog_debug_returnsTrue_whenDebugLoggingEnabledAndLevelIsDebug() {
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)
        userDefaults.set("0", forKey: SettingsKeys.loggingLevel)

        XCTAssertTrue(logger.shouldLog(level: .debug))
        XCTAssertNoThrow(logger.debug("Test debug message"))
    }

    func test_shouldLog_debug_returnsFalse_whenDebugLoggingDisabled() {
        userDefaults.set(false, forKey: SettingsKeys.debugLoggingEnabled)
        userDefaults.set("0", forKey: SettingsKeys.loggingLevel)

        XCTAssertFalse(logger.shouldLog(level: .debug))
    }

    func test_debug_logging_disabled_by_default() {
        XCTAssertFalse(userDefaults.bool(forKey: SettingsKeys.debugLoggingEnabled))
        XCTAssertFalse(logger.shouldLog(level: .debug), "Debug logging should be disabled by default")
    }

    // MARK: - Logging Methods Tests
    
    func test_logger_logsInfoMessage() {
        let testMessage = "Test info message"
        
        // Verify info logging doesn't crash
        XCTAssertNoThrow(logger.info(testMessage))
    }
    
    func test_logger_logsWarningMessage() {
        let testMessage = "Test warning message"
        
        // Verify warning logging doesn't crash
        XCTAssertNoThrow(logger.warning(testMessage))
    }
    
    func test_logger_logsErrorMessage() {
        let testMessage = "Test error message"
        let testError = NSError(domain: "TestDomain", code: 1, userInfo: nil)
        
        // Verify error logging doesn't crash with error object
        XCTAssertNoThrow(logger.error(testMessage, error: testError))
    }
    
    func test_logger_error_without_error_object() {
        // Given
        let message = "Something went wrong"
        
        // When - This should not crash
        XCTAssertNoThrow(logger.error(message))
    }
    
    // MARK: - Message Formatting Tests
    
    func test_logger_formatsMessageWithFile_andFunction_andLine() {
        let testMessage = "Test message"
        let file = "TestFile.swift"
        let function = "testFunction()"
        let line = 42
        
        let formattedMessage = logger.formatMessage(
            testMessage,
            level: .debug,
            file: file,
            function: function,
            line: line
        )
        
        XCTAssertTrue(formattedMessage.contains("[DEBUG]"))
        XCTAssertTrue(formattedMessage.contains("TestFile"))
        XCTAssertTrue(formattedMessage.contains("testFunction()"))
        XCTAssertTrue(formattedMessage.contains("42"))
        XCTAssertTrue(formattedMessage.contains(testMessage))
    }
    
    func test_logger_formatMessage_with_different_log_levels() {
        // Given
        let message = "Test message"
        let file = "TestFile.swift"
        let function = "testFunction()"
        let line = 1
        
        // When & Then
        let debugMessage = logger.formatMessage(message, level: .debug, file: file, function: function, line: line)
        XCTAssertTrue(debugMessage.contains("[DEBUG]"), "Debug message should have DEBUG prefix")
        
        let infoMessage = logger.formatMessage(message, level: .info, file: file, function: function, line: line)
        XCTAssertTrue(infoMessage.contains("[INFO]"), "Info message should have INFO prefix")
        
        let warningMessage = logger.formatMessage(message, level: .warning, file: file, function: function, line: line)
        XCTAssertTrue(warningMessage.contains("[WARNING]"), "Warning message should have WARNING prefix")
        
        let errorMessage = logger.formatMessage(message, level: .error, file: file, function: function, line: line)
        XCTAssertTrue(errorMessage.contains("[ERROR]"), "Error message should have ERROR prefix")
    }
    
    // MARK: - LogLevel Tests
    
    func test_logLevel_hasCorrectPriority() {
        XCTAssertLessThan(LogLevel.debug.rawValue, LogLevel.info.rawValue)
        XCTAssertLessThan(LogLevel.info.rawValue, LogLevel.warning.rawValue)
        XCTAssertLessThan(LogLevel.warning.rawValue, LogLevel.error.rawValue)
    }
    
    func test_logLevel_prefix_values() {
        // When & Then
        XCTAssertEqual(LogLevel.debug.prefix, "[DEBUG]", "Debug level should have correct prefix")
        XCTAssertEqual(LogLevel.info.prefix, "[INFO]", "Info level should have correct prefix")
        XCTAssertEqual(LogLevel.warning.prefix, "[WARNING]", "Warning level should have correct prefix")
        XCTAssertEqual(LogLevel.error.prefix, "[ERROR]", "Error level should have correct prefix")
    }

    func test_logLevel_allCases_areOrderedByPriority() {
        XCTAssertEqual(LogLevel.allCases, [.debug, .info, .warning, .error])
    }

    func test_logLevel_displayName_values() {
        XCTAssertEqual(LogLevel.allCases.map(\.displayName), ["Debug", "Info", "Warning", "Error"])
    }

    
    // MARK: - LogLevel Filtering Tests

    func test_shouldLog_debug_returnsFalse_whenLevelIsInfo_evenIfDebugEnabled() {
        userDefaults.set("1", forKey: SettingsKeys.loggingLevel)
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)

        XCTAssertFalse(logger.shouldLog(level: .debug))
    }

    func test_shouldLog_info_returnsTrue_whenLevelIsInfo() {
        userDefaults.set("1", forKey: SettingsKeys.loggingLevel)

        XCTAssertTrue(logger.shouldLog(level: .info))
    }

    func test_shouldLog_filtersInfo_andAllowsWarning_whenLevelIsWarning() {
        userDefaults.set("2", forKey: SettingsKeys.loggingLevel)

        XCTAssertFalse(logger.shouldLog(level: .info))
        XCTAssertTrue(logger.shouldLog(level: .warning))
    }

    func test_shouldLog_allowsOnlyError_whenLevelIsError() {
        userDefaults.set("3", forKey: SettingsKeys.loggingLevel)
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)

        XCTAssertFalse(logger.shouldLog(level: .debug))
        XCTAssertFalse(logger.shouldLog(level: .info))
        XCTAssertFalse(logger.shouldLog(level: .warning))
        XCTAssertTrue(logger.shouldLog(level: .error))
    }

    func test_shouldLog_defaultsToInfoLevel_whenNoLevelIsSet() {
        XCTAssertNil(userDefaults.string(forKey: SettingsKeys.loggingLevel))

        XCTAssertFalse(logger.shouldLog(level: .debug))
        XCTAssertTrue(logger.shouldLog(level: .info))
    }
}
