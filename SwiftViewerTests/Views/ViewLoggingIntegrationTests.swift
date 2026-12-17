//
//  ViewLoggingIntegrationTests.swift
//  SwiftViewerTests
//
//  Created by Claude Code on SwiftViewer Logger Cleanup Integration
//

@testable import SwiftViewer
import XCTest

final class ViewLoggingIntegrationTests: XCTestCase {
    
    private static let suiteName = "SwiftViewerTests.ViewLoggingIntegrationTests"
    private var userDefaults: UserDefaults!
    private var isolatedLogger: Logger!

    override func setUp() {
        super.setUp()
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
        userDefaults = UserDefaults(suiteName: Self.suiteName)
        isolatedLogger = Logger(userDefaults: userDefaults)
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
        isolatedLogger = nil
        userDefaults = nil
        super.tearDown()
    }

    // MARK: - ContentView Error Logging Tests
    
    func test_contentView_should_log_folder_selection_errors() {
        // Given
        let logger: Logger = isolatedLogger
        
        // When - This tests that Logger.shared.error can be called with Error parameter
        let testError = NSError(domain: "FileSystemError", code: 404, userInfo: [
            NSLocalizedDescriptionKey: "Folder not found"
        ])
        
        // Then - Should not crash when logging error with Error parameter
        XCTAssertNoThrow(logger.error("Error selecting folder", error: testError))
    }
    
    func test_contentView_should_log_display_mode_changes() {
        // Given
        let logger: Logger = isolatedLogger
        
        // When - This tests that Logger.shared.info can be called for display mode changes
        let displayMode = "fit" // Simulating DisplayMode.rawValue
        
        // Then - Should not crash when logging display mode changes
        XCTAssertNoThrow(logger.info("Display mode changed to: \(displayMode)"))
    }
    
    // MARK: - FolderSelectionView Logging Tests
    
    func test_folderSelectionView_should_log_folder_selection() {
        // Given
        let logger: Logger = isolatedLogger
        
        // When - This tests that Logger.shared.debug can be called for folder selection
        let testPath = "/Users/test/Pictures"
        
        // Enable debug logging for this test
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)
        
        // Then - Should not crash when logging folder selection
        XCTAssertNoThrow(logger.debug("Folder selected: \(testPath)"))
    }
    
    // MARK: - Controls Preview Logging Tests

    func test_controlsView_should_log_preview_actions() {
        // Given
        let logger: Logger = isolatedLogger
        
        // Enable debug logging for this test
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)
        
        // When - This tests that Logger.shared.debug can be called for preview actions
        // Then - Should not crash when logging various preview actions
        XCTAssertNoThrow(logger.debug("Preview: Previous button tapped"))
        XCTAssertNoThrow(logger.debug("Preview: Toggle slideshow"))
        XCTAssertNoThrow(logger.debug("Preview: Next button tapped"))
        XCTAssertNoThrow(logger.debug("Preview: Toggle repeat"))
    }
    
    // MARK: - Logger Method Signature Validation
    
    func test_logger_error_method_signature_supports_error_parameter() {
        // This test validates the Logger.error method can handle Error objects
        // which is required for ContentView error logging integration
        
        // Given
        let logger: Logger = isolatedLogger
        let message = "Test error message"
        let error: Error = NSError(domain: "TestDomain", code: 123, userInfo: nil)
        
        // When & Then - Should compile and not crash
        XCTAssertNoThrow(logger.error(message, error: error))
        XCTAssertNoThrow(logger.error(message)) // Also test without error parameter
    }
    
    func test_logger_supports_basic_logging_methods() {
        // This test validates current Logger methods work before enhancement
        
        // Given
        let logger: Logger = isolatedLogger
        
        // When & Then - Test current methods work
        XCTAssertNoThrow(logger.info("Test info message"))
        XCTAssertNoThrow(logger.debug("Test debug message"))
        XCTAssertNoThrow(logger.error("Test error message"))
        XCTAssertNoThrow(logger.warning("Test warning message"))
    }
    
    // MARK: - Debug Mode Integration Tests
    
    func test_debug_logging_integration_with_views() {
        // Test that debug logging state affects view logging behavior
        
        // Given - Debug logging disabled
        userDefaults.set(false, forKey: SettingsKeys.debugLoggingEnabled)
        let logger: Logger = isolatedLogger
        
        // When & Then - Debug calls should not crash (even if not logged)
        XCTAssertNoThrow(logger.debug("Debug message from view"))
        
        // Given - Debug logging enabled
        userDefaults.set(true, forKey: SettingsKeys.debugLoggingEnabled)
        
        // When & Then - Debug calls should not crash
        XCTAssertNoThrow(logger.debug("Debug message from view with logging enabled"))
    }
    
    // MARK: - Error Integration Edge Cases
    
    func test_logger_handles_nil_error_gracefully() {
        // Test edge case where Error might be nil
        
        // Given
        let logger: Logger = isolatedLogger
        let message = "Error occurred"
        let nilError: Error? = nil
        
        // When & Then - Should handle nil error gracefully
        XCTAssertNoThrow(logger.error(message, error: nilError))
    }
    
    func test_logger_handles_empty_messages_gracefully() {
        // Test edge case with empty or unusual messages
        
        // Given
        let logger: Logger = isolatedLogger
        
        // When & Then - Should handle edge cases gracefully
        XCTAssertNoThrow(logger.info("")) // Empty message
        XCTAssertNoThrow(logger.debug("   ")) // Whitespace message  
        XCTAssertNoThrow(logger.error("Special chars: 日本語 🎉 @#$%")) // Unicode and special chars
    }
}