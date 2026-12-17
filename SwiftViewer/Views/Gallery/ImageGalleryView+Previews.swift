//
//  ImageGalleryView+Previews.swift
//  SwiftViewer
//

#if DEBUG
import SwiftUI

#Preview("Dark Mode - Empty State") {
    ImageGalleryView(session: PreviewFixtures.session())
        .preferredColorScheme(.dark)
        .frame(width: 800, height: 600)
}

#Preview("Light Mode - With Images") {
    ImageGalleryView(session: PreviewFixtures.session(imageCount: 3, currentIndex: 1))
        .preferredColorScheme(.light)
        .frame(width: 800, height: 600)
}

#Preview("Slideshow Running") {
    ImageGalleryView(session: PreviewFixtures.session(imageCount: 5, currentIndex: 2))
        .preferredColorScheme(.dark)
        .frame(width: 1024, height: 768)
}

#Preview("Compact View") {
    ImageGalleryView(session: PreviewFixtures.session())
        .preferredColorScheme(.dark)
        .frame(width: 400, height: 300)
}

#Preview("Loading State") {
    ImageGalleryView(session: PreviewFixtures.session(isLoading: true))
        .preferredColorScheme(.dark)
        .frame(width: 600, height: 400)
}

#Preview("Error State") {
    ImageGalleryView(session: PreviewFixtures.session(errorMessage: "Failed to load images from the selected folder"))
        .preferredColorScheme(.dark)
        .frame(width: 600, height: 400)
}
#endif
