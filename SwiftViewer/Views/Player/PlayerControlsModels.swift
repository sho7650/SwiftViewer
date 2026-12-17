//
//  PlayerControlsModels.swift
//  SwiftViewer
//
//  The inputs of `PlayerControlsView`, grouped so its initializer stays short.
//

import Foundation

/// What the player controls show.
struct PlayerControlsState: Equatable {
    let isSlideShowRunning: Bool
    let currentIndex: Int
    let totalCount: Int
    let isRepeatEnabled: Bool
    /// Key presses briefly highlight the matching on-screen button.
    let isLeftKeyPressed: Bool
    let isSpaceKeyPressed: Bool
    let isRightKeyPressed: Bool

    var isPreviousDisabled: Bool { currentIndex <= 0 }
    var isNextDisabled: Bool { currentIndex >= totalCount - 1 }
}

/// What the player controls do when used.
struct PlayerControlsActions {
    let onPrevious: () -> Void
    let onToggleSlideShow: () -> Void
    let onNext: () -> Void
    let onToggleRepeat: () -> Void
    /// Called with the image index the progress bar was clicked, dragged or adjusted to.
    let onProgressTapped: (Int) -> Void
}

#if DEBUG
extension PlayerControlsActions {
    /// Actions that do nothing, for previews.
    static var none: PlayerControlsActions {
        PlayerControlsActions(
            onPrevious: {}, onToggleSlideShow: {}, onNext: {}, onToggleRepeat: {}, onProgressTapped: { _ in }
        )
    }
}
#endif
