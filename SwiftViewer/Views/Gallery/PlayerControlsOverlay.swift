//
//  PlayerControlsOverlay.swift
//  SwiftViewer
//
//  Places the player controls at the bottom centre of the gallery.
//

import SwiftUI

/// Sizes the player to a quarter of the window, but never narrower than its buttons
/// need nor wider than the window allows. Attach with `.overlay(alignment: .bottom)`.
struct PlayerControlsOverlay: View {
    let state: PlayerControlsState
    let actions: PlayerControlsActions

    /// Narrowest width at which the four buttons and their spacing fit.
    static let minimumWidth: CGFloat = 268
    /// Share of the window width the player takes on large windows.
    static let windowWidthFraction: CGFloat = 0.25
    /// Gap between the player and the window edges.
    static let margin: CGFloat = 16

    var body: some View {
        PlayerControlsView(state: state, actions: actions)
            .containerRelativeFrame(.horizontal) { length, _ in
                Self.controlsWidth(forContainerWidth: length)
            }
            .padding(Self.margin)
    }

    /// The player's width in a window `containerWidth` points wide.
    static func controlsWidth(forContainerWidth containerWidth: CGFloat) -> CGFloat {
        let preferred = max(minimumWidth, containerWidth * windowWidthFraction)
        let available = max(0, containerWidth - 2 * margin)
        return min(preferred, available)
    }
}
