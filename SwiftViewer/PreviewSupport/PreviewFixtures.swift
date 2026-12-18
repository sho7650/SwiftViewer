//
//  PreviewFixtures.swift
//  SwiftViewer
//
//  Shared preview data. Compiled only in Debug so it never ships in the release binary.
//

#if DEBUG
import AppKit

@MainActor
enum PreviewFixtures {
    /// A session on mock services, optionally pre-filled with `imageCount` placeholder files.
    static func session(
        imageCount: Int = 0,
        currentIndex: Int = 0,
        isLoading: Bool = false,
        errorMessage: String? = nil
    ) -> ViewerSession {
        let session = ViewerSession(dependencies: MockDependencyContainer())
        let gallery = session.gallery
        gallery.imageFiles = imageFiles(count: imageCount)
        gallery.currentIndex = currentIndex
        gallery.isLoading = isLoading
        gallery.errorMessage = errorMessage
        return session
    }

    /// Placeholder files named photo1.jpg, photo2.jpg, … of growing size.
    static func imageFiles(count: Int) -> [ImageFile] {
        (0..<count).map { index in
            ImageFile(
                url: URL(fileURLWithPath: "/photo\(index + 1).jpg"),
                fileName: "photo\(index + 1).jpg",
                fileSize: Int64(index + 1) * 1_048_576,
                createdDate: Date()
            )
        }
    }

    /// Controls state for previews; override only what the preview is about.
    static func controlsState(
        isSlideShowRunning: Bool = false,
        currentIndex: Int = 0,
        totalCount: Int = 10,
        isRepeatEnabled: Bool = false,
        isLeftKeyPressed: Bool = false,
        isSpaceKeyPressed: Bool = false,
        isRightKeyPressed: Bool = false
    ) -> PlayerControlsState {
        PlayerControlsState(
            isSlideShowRunning: isSlideShowRunning,
            currentIndex: currentIndex,
            totalCount: totalCount,
            isRepeatEnabled: isRepeatEnabled,
            isLeftKeyPressed: isLeftKeyPressed,
            isSpaceKeyPressed: isSpaceKeyPressed,
            isRightKeyPressed: isRightKeyPressed
        )
    }

    /// A colourful gradient, for views that blur or display an image.
    static let gradientImage: NSImage = {
        let size = NSSize(width: 300, height: 200)
        return NSImage(size: size, flipped: false) { rect in
            NSGradient(colors: [.blue, .purple, .red])?.draw(in: rect, angle: 45)
            return true
        }
    }()
}
#endif
