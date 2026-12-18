//
//  ViewerSession.swift
//  SwiftViewer
//

import Foundation

/// Where a user-driven navigation moves in the image list.
enum NavigationDirection: Equatable, Sendable {
    case next
    case previous
    case index(Int)
}

/// The view models behind the image viewer, created once by the composition root
/// and handed to `ImageGalleryView`.
///
/// Creating them here, not in the view's initialiser, keeps one instance of each for
/// the life of the window instead of a throwaway set on every parent re-render.
@MainActor
final class ViewerSession {

    let gallery: ImageGalleryViewModel
    let slideShow: SlideShowViewModel
    let autoHide: AutoHideControlsManager
    let settingsManager: SettingsManager

    /// The navigation started by the latest user action; a newer one replaces it.
    private var navigationTask: Task<Void, Never>?

    /// - Parameter displayPixelSize: the device-pixel size of the viewer's screen, which
    ///   bounds how large images are decoded.
    init(
        dependencies: DependencyContainerProtocol,
        displayPixelSize: @escaping @MainActor () -> CGSize = { DecodeTarget.fallbackPixelSize }
    ) {
        let gallery = ImageGalleryViewModel(dependencies: dependencies, displayPixelSize: displayPixelSize)
        self.gallery = gallery
        self.settingsManager = dependencies.settingsManager
        self.slideShow = SlideShowViewModel(
            slideShowService: dependencies.makeSlideShowService(),
            imageNavigator: gallery,
            settingsManager: dependencies.settingsManager
        )
        self.autoHide = AutoHideControlsManager(
            imageGalleryViewModel: gallery,
            settingsManager: dependencies.settingsManager
        )
    }

    /// Moves to another image and, if the slideshow is running, restarts its interval
    /// so the next automatic advance is a full interval away.
    func navigate(_ direction: NavigationDirection) async {
        switch direction {
        case .next:
            await gallery.navigateToNext()
        case .previous:
            await gallery.navigateToPrevious()
        case .index(let index):
            await gallery.navigateToIndex(index)
        }
        guard !Task.isCancelled else { return }
        slideShow.restartIfRunning()
    }

    /// Starts `navigate(_:)` for a UI event, cancelling a navigation still in flight,
    /// so held-down arrow keys never leave several overlapping navigations running.
    @discardableResult
    func startNavigation(_ direction: NavigationDirection) -> Task<Void, Never> {
        navigationTask?.cancel()
        let task = Task { [weak self] in
            guard let self else { return }
            await self.navigate(direction)
        }
        navigationTask = task
        return task
    }
}
