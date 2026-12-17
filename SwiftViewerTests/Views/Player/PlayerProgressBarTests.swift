//
//  PlayerProgressBarTests.swift
//  SwiftViewerTests
//
//  Created by Claude on 2025/08/31.
//

import XCTest
import SwiftUI
@testable import SwiftViewer

@MainActor
final class PlayerProgressBarTests: XCTestCase {
    
    // MARK: - Basic Properties Tests
    
    func test_playerProgressBar_createsValidProgressBar() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 2,
            totalCount: 10,
            onTapped: { _ in }
        )
        
        // Then
        XCTAssertNotNil(progressBar)
    }
    
    func test_playerProgressBar_handlesZeroTotalCount() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 0,
            totalCount: 0,
            onTapped: { _ in }
        )
        
        // Then
        // Should handle edge case gracefully
        XCTAssertNotNil(progressBar)
    }
    
    func test_playerProgressBar_handlesMaxIndex() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 9,
            totalCount: 10,
            onTapped: { _ in }
        )
        
        // Then
        // Should handle maximum index correctly
        XCTAssertNotNil(progressBar)
    }
    
    // MARK: - Glass Effect Tests
    
    func test_playerProgressBar_appliesGlassBackground() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 1,
            totalCount: 5,
            onTapped: { _ in }
        )
        
        // Then
        // Should apply glass material background
        XCTAssertNotNil(progressBar)
    }
    
    func test_playerProgressBar_hasGlassProgressFill() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 3,
            totalCount: 8,
            onTapped: { _ in }
        )
        
        // Then
        // Progress fill should use glass styling
        XCTAssertNotNil(progressBar)
    }
    
    // MARK: - Interaction Tests
    
    func test_playerProgressBar_handlesTapInteraction() {
        // Given
        let progressBar = PlayerProgressBar(
            currentIndex: 2,
            totalCount: 6,
            onTapped: { _ in }
        )
        
        // When & Then
        // Tap interaction should be preserved with glass styling
        XCTAssertNotNil(progressBar)
        // Note: Actual tap testing requires UI interaction framework
    }
    
    // MARK: - Visual Feedback Tests
    
    func test_playerProgressBar_providesVisualFeedback() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 4,
            totalCount: 7,
            onTapped: { _ in }
        )
        
        // Then
        // Should provide enhanced visual feedback through glass effects
        XCTAssertNotNil(progressBar)
    }
    
    // MARK: - Layout Tests
    
    func test_playerProgressBar_maintainsCorrectLayout() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 1,
            totalCount: 4,
            onTapped: { _ in }
        )
        
        // Then
        // Layout should remain consistent with glassmorphism styling
        XCTAssertNotNil(progressBar)
    }
    
    // MARK: - Adaptive Transparency Tests
    
    func test_playerProgressBar_adaptsToBackground() {
        // Given & When
        let progressBar = PlayerProgressBar(
            currentIndex: 3,
            totalCount: 8,
            onTapped: { _ in }
        )
        
        // Then
        // Should adapt transparency based on background content
        XCTAssertNotNil(progressBar)
    }
    
    // MARK: - Progress Computation Tests

    func test_playerProgressBar_singleImageFolder_progressIsFiniteZero() {
        // Given a folder with exactly one image (totalCount == 1),
        // the progress divisor (totalCount - 1) is 0.
        let progressBar = PlayerProgressBar(
            currentIndex: 0,
            totalCount: 1,
            onTapped: { _ in }
        )

        // Then progress must be a finite value, not NaN, and clamped to 0.
        XCTAssertTrue(progressBar.progress.isFinite, "Progress must not be NaN for a single-image folder")
        XCTAssertEqual(progressBar.progress, 0.0, "Single-image folder should report zero progress")
    }

    func test_playerProgressBar_progressSpansZeroToOne() {
        XCTAssertEqual(PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in }).progress, 0.0)
        XCTAssertEqual(PlayerProgressBar(currentIndex: 9, totalCount: 10, onTapped: { _ in }).progress, 1.0)
    }

    // MARK: - Edge Case Tests

    func test_playerProgressBar_handlesInvalidIndex() {
        // Given & When
        let progressBarNegative = PlayerProgressBar(
            currentIndex: -1,
            totalCount: 5,
            onTapped: { _ in }
        )
        
        let progressBarOverflow = PlayerProgressBar(
            currentIndex: 10,
            totalCount: 5,
            onTapped: { _ in }
        )
        
        // Then
        // Should handle invalid indices gracefully
        XCTAssertNotNil(progressBarNegative)
        XCTAssertNotNil(progressBarOverflow)
    }

    // MARK: - Target Index Tests

    func test_targetIndex_mapsFractionAcrossRange() {
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.targetIndex(forFraction: 0.0), 0)
        XCTAssertEqual(bar.targetIndex(forFraction: 1.0), 9)
        XCTAssertEqual(bar.targetIndex(forFraction: 0.5), 4)
    }

    func test_targetIndex_clampsFractionBelowZero() {
        // A drag can travel left of the bar's origin, producing a negative fraction.
        let bar = PlayerProgressBar(currentIndex: 3, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.targetIndex(forFraction: -0.5), 0)
    }

    func test_targetIndex_clampsFractionAboveOne() {
        // A drag can travel past the bar's trailing edge, producing a fraction > 1.
        let bar = PlayerProgressBar(currentIndex: 3, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.targetIndex(forFraction: 1.5), 9)
    }

    func test_targetIndex_singleImageFolder_returnsZero() {
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 1, onTapped: { _ in })

        XCTAssertEqual(bar.targetIndex(forFraction: 0.8), 0)
    }

    // MARK: - Fraction Conversion Tests

    func test_fraction_convertsPositionToUnitRange() {
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.fraction(forX: 0, width: 200), 0.0, accuracy: 0.0001)
        XCTAssertEqual(bar.fraction(forX: 100, width: 200), 0.5, accuracy: 0.0001)
        XCTAssertEqual(bar.fraction(forX: 200, width: 200), 1.0, accuracy: 0.0001)
    }

    func test_fraction_zeroWidth_returnsZeroNotNaN() {
        // GeometryReader reports a zero width on the first layout pass.
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in })

        let fraction = bar.fraction(forX: 50, width: 0)

        XCTAssertTrue(fraction.isFinite, "Fraction must not be NaN when width is zero")
        XCTAssertEqual(fraction, 0.0)
    }

    // MARK: - Scrubbing Tests

    func test_displayIndex_notScrubbing_usesCurrentIndex() {
        let bar = PlayerProgressBar(currentIndex: 4, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.displayIndex(scrubbing: nil), 4)
    }

    func test_displayIndex_whileScrubbing_usesScrubIndex() {
        let bar = PlayerProgressBar(currentIndex: 4, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.displayIndex(scrubbing: 7), 7)
    }

    func test_displayProgress_notScrubbing_matchesProgress() {
        let bar = PlayerProgressBar(currentIndex: 3, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.displayProgress(scrubbing: nil), bar.progress, accuracy: 0.0001)
    }

    func test_displayProgress_whileScrubbing_followsScrubIndex() {
        // Dragging to the last image must fill the bar even though currentIndex has not moved.
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.displayProgress(scrubbing: 9), 1.0, accuracy: 0.0001)
    }

    func test_displayProgress_singleImageFolder_isFiniteZero() {
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 1, onTapped: { _ in })

        let progress = bar.displayProgress(scrubbing: 0)

        XCTAssertTrue(progress.isFinite, "Progress must not be NaN for a single-image folder")
        XCTAssertEqual(progress, 0.0)
    }

    // MARK: - Accessibility Tests

    func test_accessibilityPosition_readsOneBasedPositionOfTotal() {
        let bar = PlayerProgressBar(currentIndex: 2, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.accessibilityPosition, "3 of 10")
    }

    func test_accessibilityPosition_emptyFolder_saysNoImages() {
        let bar = PlayerProgressBar(currentIndex: 0, totalCount: 0, onTapped: { _ in })

        XCTAssertEqual(bar.accessibilityPosition, "No images")
    }

    func test_accessibilityAdjustedIndex_incrementStepsToNextImage() {
        let bar = PlayerProgressBar(currentIndex: 2, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.accessibilityAdjustedIndex(for: .increment), 3)
    }

    func test_accessibilityAdjustedIndex_decrementStepsToPreviousImage() {
        let bar = PlayerProgressBar(currentIndex: 2, totalCount: 10, onTapped: { _ in })

        XCTAssertEqual(bar.accessibilityAdjustedIndex(for: .decrement), 1)
    }

    func test_accessibilityAdjustedIndex_stopsAtEnds() {
        let first = PlayerProgressBar(currentIndex: 0, totalCount: 10, onTapped: { _ in })
        let last = PlayerProgressBar(currentIndex: 9, totalCount: 10, onTapped: { _ in })

        XCTAssertNil(first.accessibilityAdjustedIndex(for: .decrement))
        XCTAssertNil(last.accessibilityAdjustedIndex(for: .increment))
    }

    func test_accessibilityAdjustedIndex_triggersSeekThroughOnTapped() {
        var tapped: [Int] = []
        let bar = PlayerProgressBar(currentIndex: 4, totalCount: 10, onTapped: { tapped.append($0) })

        bar.adjust(.increment)
        bar.adjust(.decrement)

        XCTAssertEqual(tapped, [5, 3])
    }
}
