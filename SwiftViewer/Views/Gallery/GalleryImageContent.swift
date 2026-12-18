//
//  GalleryImageContent.swift
//  SwiftViewer
//
//  The current image: animated GIF playback or a still, in the chosen display mode.
//

import SwiftUI

struct GalleryImageContent: View {
    let image: NSImage
    let imageFile: ImageFile?
    let displayMode: DisplayMode
    /// Applied as the image changes; each image has its own identity so the old one
    /// transitions out while the new one transitions in.
    let transition: AnyTransition

    private var contentMode: ContentMode {
        displayMode == .fit ? .fit : .fill
    }

    var body: some View {
        Group {
            if let imageFile, imageFile.isAnimated {
                SimpleAnimatedImageView(url: imageFile.url, stillImage: image, contentMode: contentMode)
                    .id(imageFile.url.absoluteString)
            } else {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .clipped()
                    .id(imageFile?.url.absoluteString ?? "static-image")
            }
        }
        .transition(transition)
    }
}
