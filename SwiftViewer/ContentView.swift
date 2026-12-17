//
//  ContentView.swift
//  SwiftViewer
//
//  Created by sho kisaragi on 2025/08/21.
//

import SwiftUI
import AppKit

/// The main window. Its view models are created by the composition root
/// (`SwiftViewerApp`) and passed in, so re-creating this view never rebuilds them.
struct ContentView: View {
    let session: ViewerSession
    let contentViewModel: ContentViewModel

    @State private var selectedFolderURL: URL?
    @State private var isImageViewerActive = false
    /// The reason the last folder could not be shown; non-nil presents the alert.
    @State private var loadErrorMessage: String?

    private var imageGalleryViewModel: ImageGalleryViewModel { session.gallery }

    var body: some View {
        ZStack {
            if isImageViewerActive, selectedFolderURL != nil {
                imageGalleryView
            } else {
                folderSelectionView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: contentViewModel.isFolderPickerRequested, initial: true) { _, requested in
            guard requested else { return }
            contentViewModel.folderPickerRequestHandled()
            FolderPicker.present(onSelect: handleFolderSelection)
        }
        .alert(
            "Failed to Load Images",
            isPresented: isShowingLoadError,
            presenting: loadErrorMessage
        ) { _ in
            Button("OK") {}
        } message: { message in
            Text(message)
        }
    }

    private var isShowingLoadError: Binding<Bool> {
        Binding(
            get: { loadErrorMessage != nil },
            set: { isPresented in
                if !isPresented { loadErrorMessage = nil }
            }
        )
    }
    
    // MARK: - Subviews
    
    private var folderSelectionView: some View {
        FolderSelectionView(settingsManager: session.settingsManager) { url in
            handleFolderSelection(url)
        }
        .transition(.opacity)
    }
    
    private var imageGalleryView: some View {
        ImageGalleryView(session: session)
            .transition(.opacity)
    }
    
    // MARK: - Actions
    
    private func handleFolderSelection(_ url: URL) {
        selectedFolderURL = url

        Task { @MainActor in
            // A load superseded by a newer folder selection leaves the UI to that one.
            guard await imageGalleryViewModel.loadFolder(url) else {
                Logger.shared.debug("[ContentView] Skipping UI update - newer folder load initiated")
                return
            }
            
            // Only show image viewer if we successfully loaded images
            if imageGalleryViewModel.hasImages && imageGalleryViewModel.errorMessage == nil {
                withAnimation(.fromSettings(.control)) {
                    isImageViewerActive = true
                }
            } else if let error = imageGalleryViewModel.errorMessage {
                // Show error alert to user
                Logger.shared.error("[ContentView] Failed to load folder: \(error)")
                loadErrorMessage = error
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = MockDependencyContainer()
    ContentView(
        session: ViewerSession(dependencies: dependencies),
        contentViewModel: ContentViewModel(
            settingsManager: dependencies.settingsManager,
            windowController: WindowController()
        )
    )
    .frame(width: 800, height: 600)
}
#endif
