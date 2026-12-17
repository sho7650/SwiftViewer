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
    @State private var currentLoadingTaskID: UUID?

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
            openFolderPicker()
        }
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
    
    private func openFolderPicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = false
        
        // Inherit window level from main window for proper layering
        if let mainWindow = NSApp.keyWindow {
            panel.level = mainWindow.level
            Logger.shared.debug("[ContentView] Panel inheriting level: \(mainWindow.level.rawValue)")
        } else {
            Logger.shared.warning("[ContentView] No key window for panel level inheritance")
        }
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                Logger.shared.info("[ContentView] Folder selected: \(Logger.sanitizePath(url))")
                self.handleFolderSelection(url)
            }
        }
    }
    
    private func handleFolderSelection(_ url: URL) {
        selectedFolderURL = url
        
        // Create a unique task ID to prevent race conditions
        let taskID = UUID()
        currentLoadingTaskID = taskID
        
        Task { @MainActor in
            // Load folder contents
            await imageGalleryViewModel.loadFolder(url)
            
            // Check if this is still the current loading task (prevent race condition)
            guard currentLoadingTaskID == taskID else {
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
                showErrorAlert(message: error)
            }
        }
    }
    
    private func showErrorAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "Failed to Load Images"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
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
