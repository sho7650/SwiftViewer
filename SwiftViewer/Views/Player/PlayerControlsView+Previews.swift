//
//  PlayerControlsView+Previews.swift
//  SwiftViewer
//

#if DEBUG
import SwiftUI

#Preview("Running Slideshow") {
    VStack(spacing: 40) {
        PlayerControlsView(
            state: PreviewFixtures.controlsState(isSlideShowRunning: true, currentIndex: 3, isRepeatEnabled: true),
            actions: .none
        )
        PlayerControlsView(
            state: PreviewFixtures.controlsState(totalCount: 5, isLeftKeyPressed: true),
            actions: .none
        )
    }
    .padding()
    .background(Color.black.opacity(0.8))
}

#Preview("Different States") {
    VStack(spacing: 40) {
        PlayerControlsView(
            state: PreviewFixtures.controlsState(
                isSlideShowRunning: true, currentIndex: 4, totalCount: 8, isRepeatEnabled: true, isSpaceKeyPressed: true
            ),
            actions: .none
        )
        PlayerControlsView(
            state: PreviewFixtures.controlsState(currentIndex: 7, totalCount: 8, isRightKeyPressed: true),
            actions: .none
        )
    }
    .padding()
    .background(
        LinearGradient(
            colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    )
}
#endif
