//
//  PlayerControlsView.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/31.
//

import SwiftUI

/// The slideshow player: progress bar above previous / play-pause / next / repeat buttons.
struct PlayerControlsView: View {
    let state: PlayerControlsState
    let actions: PlayerControlsActions

    private enum Metrics {
        static let stackSpacing: CGFloat = 12
        static let controlSpacing: CGFloat = 20
        static let horizontalPadding: CGFloat = 24
        static let verticalPadding: CGFloat = 16
        static let cornerRadius: CGFloat = 16
        static let buttonSize: CGFloat = 40
        static let iconSize: CGFloat = 18
        static let repeatIconSize: CGFloat = 16
        static let keyPressScale: CGFloat = 0.95
        static let disabledOpacity: Double = 0.35
    }

    var body: some View {
        VStack(spacing: Metrics.stackSpacing) {
            PlayerProgressBar(
                currentIndex: state.currentIndex,
                totalCount: state.totalCount,
                onTapped: actions.onProgressTapped
            )

            GlassEffectContainer(spacing: Metrics.controlSpacing) {
                HStack(spacing: Metrics.controlSpacing) {
                    previousButton
                    playPauseButton
                    nextButton
                    repeatButton
                }
            }
        }
        .padding(.horizontal, Metrics.horizontalPadding)
        .padding(.vertical, Metrics.verticalPadding)
        .glassEffect(.regular, in: .rect(cornerRadius: Metrics.cornerRadius))
        .animation(.fromSettings(.feedback), value: state.isLeftKeyPressed)
        .animation(.fromSettings(.feedback), value: state.isSpaceKeyPressed)
        .animation(.fromSettings(.feedback), value: state.isRightKeyPressed)
    }

    // MARK: - Buttons

    private var previousButton: some View {
        Button(action: actions.onPrevious) {
            controlLabel("Previous", systemImage: "chevron.left")
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .help("Previous (←)")
        .disabled(state.isPreviousDisabled)
        .opacity(state.isPreviousDisabled ? Metrics.disabledOpacity : 1.0)
        .scaleEffect(state.isLeftKeyPressed ? Metrics.keyPressScale : 1.0)
    }

    /// The primary action, so it reads a step louder.
    private var playPauseButton: some View {
        Button(action: actions.onToggleSlideShow) {
            if state.isSlideShowRunning {
                controlLabel("Pause Slideshow", systemImage: "pause.fill")
            } else {
                controlLabel("Play Slideshow", systemImage: "play.fill")
            }
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .help(state.isSlideShowRunning ? "Pause slideshow (Space)" : "Play slideshow (Space)")
        .scaleEffect(state.isSpaceKeyPressed ? Metrics.keyPressScale : 1.0)
    }

    private var nextButton: some View {
        Button(action: actions.onNext) {
            controlLabel("Next", systemImage: "chevron.right")
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .help("Next (→)")
        .disabled(state.isNextDisabled)
        .opacity(state.isNextDisabled ? Metrics.disabledOpacity : 1.0)
        .scaleEffect(state.isRightKeyPressed ? Metrics.keyPressScale : 1.0)
    }

    private var repeatButton: some View {
        Button(action: actions.onToggleRepeat) {
            controlLabel("Repeat", systemImage: "repeat", size: Metrics.repeatIconSize)
                .foregroundStyle(state.isRepeatEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .help("Repeat slideshow (⌘R)")
        .accessibilityAddTraits(state.isRepeatEnabled ? .isSelected : [])
    }

    /// An icon-only label: VoiceOver reads `title`, and every control gets the same tap
    /// target, so `.glass` and `.glassProminent` size alike.
    private func controlLabel(_ title: String, systemImage: String, size: CGFloat = Metrics.iconSize) -> some View {
        Label(title, systemImage: systemImage)
            .labelStyle(.iconOnly)
            .font(.system(size: size, weight: .medium))
            .frame(width: Metrics.buttonSize, height: Metrics.buttonSize)
    }
}
