//
//  PlayerProgressBar.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/31.
//

import SwiftUI

/// A thin scrubber over the folder's images with an "n / total" counter below it.
struct PlayerProgressBar: View {
    let currentIndex: Int
    let totalCount: Int
    let onTapped: (Int) -> Void

    private enum Metrics {
        static let spacing: CGFloat = 6
        static let barHeight: CGFloat = 4
        /// The bar is drawn thin but grabbed through a taller transparent strip.
        static let hitHeight: CGFloat = 24
        static let counterHorizontalPadding: CGFloat = 8
        static let counterVerticalPadding: CGFloat = 2
    }

    /// Index under the thumb mid-drag. `nil` whenever the bar is not being scrubbed.
    @State private var scrubIndex: Int?

    var progress: Double {
        displayProgress(scrubbing: nil)
    }

    var body: some View {
        VStack(spacing: Metrics.spacing) {
            bar
                .frame(height: Metrics.hitHeight)

            Text("\(displayIndex(scrubbing: scrubIndex) + 1) / \(totalCount)")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.primary)
                .padding(.horizontal, Metrics.counterHorizontalPadding)
                .padding(.vertical, Metrics.counterVerticalPadding)
                .glassEffect(.regular, in: .capsule)
        }
        // One VoiceOver element: "Image position, 3 of 10", swipe up/down to step.
        .accessibilityElement()
        .accessibilityLabel("Image position")
        .accessibilityValue(accessibilityPosition)
        .accessibilityAdjustableAction(adjust)
    }

    private var bar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.clear)
                    .frame(height: Metrics.barHeight)
                    .glassEffect(in: .capsule)

                // Thin bar — a solid tint reads better than glass here.
                Capsule()
                    .fill(.tint)
                    .frame(
                        width: geometry.size.width * displayProgress(scrubbing: scrubIndex),
                        height: Metrics.barHeight
                    )
            }
            // Fill the taller strip so the thin bar stays centred but easy to grab.
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            // minimumDistance 0 makes this handle plain clicks as well as drags,
            // so there is no separate tap gesture to double-fire.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // Preview only — navigating here would thrash the image
                        // pipeline on a 10,000-image folder.
                        scrubIndex = targetIndex(
                            forFraction: fraction(forX: value.location.x, width: geometry.size.width)
                        )
                    }
                    .onEnded { value in
                        let index = targetIndex(
                            forFraction: fraction(forX: value.location.x, width: geometry.size.width)
                        )
                        scrubIndex = nil
                        onTapped(index)
                    }
            )
        }
    }

    // MARK: - Geometry

    /// The target index for a tap at the given horizontal fraction (0...1) of the bar.
    func targetIndex(forFraction fraction: Double) -> Int {
        guard totalCount > 1 else { return 0 }
        let index = Int(fraction * Double(totalCount - 1))
        return max(0, min(index, totalCount - 1))
    }

    /// Converts a gesture location into a 0...1 fraction of the bar's width.
    func fraction(forX x: CGFloat, width: CGFloat) -> Double {
        // GeometryReader reports a zero width on the first layout pass.
        guard width > 0 else { return 0.0 }
        return Double(x / width)
    }

    /// The index the bar should render: the thumb position while scrubbing, otherwise the live index.
    func displayIndex(scrubbing scrubIndex: Int?) -> Int {
        scrubIndex ?? currentIndex
    }

    /// Progress for `displayIndex`, so the fill tracks the thumb before navigation commits.
    func displayProgress(scrubbing scrubIndex: Int?) -> Double {
        // A single-image folder (totalCount == 1) has a zero divisor; clamp to avoid NaN.
        guard totalCount > 1 else { return 0.0 }
        return Double(displayIndex(scrubbing: scrubIndex)) / Double(totalCount - 1)
    }

    // MARK: - Accessibility

    /// The spoken value, e.g. "3 of 10".
    var accessibilityPosition: String {
        guard totalCount > 0 else { return "No images" }
        return "\(currentIndex + 1) of \(totalCount)"
    }

    /// The index one step from the current image, or `nil` at either end.
    func accessibilityAdjustedIndex(for direction: AccessibilityAdjustmentDirection) -> Int? {
        let step = direction == .increment ? 1 : -1
        let index = currentIndex + step
        return (0..<totalCount).contains(index) ? index : nil
    }

    /// Steps to the neighbouring image, the same way a click on the bar navigates.
    func adjust(_ direction: AccessibilityAdjustmentDirection) {
        guard let index = accessibilityAdjustedIndex(for: direction) else { return }
        onTapped(index)
    }
}
