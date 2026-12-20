//
//  BlurredImageBackground.swift
//  SwiftViewer
//
//  Created by SwiftViewer on 2025-08-26.
//

import SwiftUI

/// Fills the areas the image does not cover with a blurred copy of it.
///
/// For a heavy blur pass the small backdrop copy (`ImageGalleryViewModel.backdropImage`):
/// the blur hides the missing detail, and the GPU blurs far fewer pixels on every frame
/// of a transition. For a light blur pass the full image (see `BackdropDownscaler.usesFullImage`).
struct BlurredImageBackground: View {
    /// The image to blur; `nil` draws nothing.
    let image: NSImage?
    /// Higher values give a softer, more diffuse backdrop.
    let blurRadius: CGFloat
    /// How strongly the backdrop shows over the black window behind it.
    let backgroundOpacity: Double

    var body: some View {
        if let image {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                // Opaque: the edges stay filled instead of fading to transparent.
                .blur(radius: blurRadius, opaque: true)
                .opacity(backgroundOpacity)
                .clipped()
                .drawingGroup()
                .allowsHitTesting(false)
        } else {
            Color.clear
        }
    }
}

#if DEBUG
#Preview("With Image") {
    BlurredImageBackground(
        image: PreviewFixtures.gradientImage,
        blurRadius: SettingsDefaults.blurRadius,
        backgroundOpacity: SettingsDefaults.blurOpacity
    )
    .frame(width: 400, height: 300)
    .background(Color.black)
}
#endif
