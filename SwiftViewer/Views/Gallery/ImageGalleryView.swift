//
//  ImageGalleryView.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import SwiftUI
import AppKit
import Observation

struct ImageGalleryView: View {
    let session: ViewerSession
    @FocusState private var isFocused: Bool

    private static let controlsMinimumWidth: CGFloat = 268
    /// How long a key's on-screen button stays highlighted after its action completes.
    private static let keyFeedbackDuration: Duration = .milliseconds(100)
    /// Stateless registry of the transition plugins.
    private static let transitionManager = TransitionManager()

    // Keyboard press states for visual feedback
    @State private var isLeftKeyPressed = false
    @State private var isRightKeyPressed = false
    @State private var isSpaceKeyPressed = false

    var viewModel: ImageGalleryViewModel { session.gallery }
    private var slideShowViewModel: SlideShowViewModel { session.slideShow }
    private var autoHideManager: AutoHideControlsManager { session.autoHide }
    private var settingsManager: SettingsManager { session.settingsManager }

    private var isDebugModeEnabled: Bool {
        settingsManager.debugLoggingEnabled
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Main content
                if viewModel.isLoading {
                    loadingView
                } else if let errorMessage = viewModel.errorMessage {
                    errorView(errorMessage)
                } else if let currentImage = viewModel.currentImage {
                    imageDisplayView(currentImage)
                } else {
                    emptyStateView
                }
                
                // Image info overlay (if image is loaded)
                if viewModel.hasImages && !viewModel.isLoading {
                    imageInfoOverlay
                }
                
                // Slideshow controls overlay
                if viewModel.hasImages && !viewModel.isLoading {
                    slideShowControlsOverlay
                        .opacity(autoHideManager.areControlsVisible ? 1.0 : 0.0)
                        .allowsHitTesting(autoHideManager.areControlsVisible)
                        .animation(.fromSettings(.transition), value: autoHideManager.areControlsVisible)
                }
            }
            .background {
                // Background - Blurred image or solid black (isolated from main content layout)
                if let currentImage = viewModel.currentImage {
                    BlurredImageBackground(
                        image: currentImage,
                        blurRadius: settingsManager.blurRadius,
                        backgroundOpacity: settingsManager.blurOpacity
                    )
                } else {
                    Color.black
                }
            }
        }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onContinuousHover { phase in
            switch phase {
            case .active:
                autoHideManager.registerActivity()
            case .ended:
                // Don't hide immediately when mouse leaves, let timer handle it
                break
            }
        }
        .onAppear {
            isFocused = true
            // Start with controls visible and reset timer
            autoHideManager.showControlsAndResetTimer()
        }
        .onKeyPress { keyPress in
            handleKeyPress(keyPress.key)
        }
        .onDisappear {
            slideShowViewModel.stopSlideShow()
            autoHideManager.cleanupTimer()
        }
        .onChange(of: settingsManager.slideShowInterval) {
            slideShowViewModel.restartIfRunning()
        }
        .onChange(of: settingsManager.displayMode) {
            // Fit and Fill need different decode sizes for the same image.
            Task { await viewModel.reloadCurrentImage() }
        }
        .ignoresSafeArea(.all)
    }
    
    // MARK: - Subviews
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading...")
                .foregroundColor(.white)
                .font(.headline)
        }
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.red)
            
            Text("Error")
                .font(.headline)
                .foregroundColor(.white)
            
            Text(message)
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text("No Image Selected")
                .font(.headline)
                .foregroundColor(.white)
            
            Text("Use ← → keys to navigate when images are loaded")
                .font(.body)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding()
    }
    
    private var imageContentMode: ContentMode {
        settingsManager.displayMode == .fit ? .fit : .fill
    }

    private func imageDisplayView(_ image: NSImage) -> some View {
        Group {
            if let currentImageFile = viewModel.currentImageFile, currentImageFile.isAnimated {
                SimpleAnimatedImageView(url: currentImageFile.url, stillImage: image, contentMode: imageContentMode)
                    .id(currentImageFile.url.absoluteString)
            } else {
                let imageId = viewModel.currentImageFile?.url.absoluteString ?? "static-image"
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: imageContentMode)
                    .clipped()
                    .id(imageId)
            }
        }
        .transition(Self.transitionManager.createTransition(for: settingsManager.transitionType, duration: settingsManager.animationDuration(for: .transition)))
    }
    
    private var imageInfoOverlay: some View {
        VStack {
            HStack {
                Spacer()
                
                // File info - only shown in debug mode
                if isDebugModeEnabled {
                    VStack(alignment: .trailing, spacing: 4) {
                        if let currentImageFile = viewModel.currentImageFile {
                            Text(currentImageFile.fileName)
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("\(currentImageFile.formattedFileSize)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        
                        Text(viewModel.currentImageIndex)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.6))
                    )
                }
            }
            
            Spacer()
            
            // Navigation hints - only shown in debug mode
            if isDebugModeEnabled {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("← Previous")
                            .opacity(viewModel.currentIndex > 0 ? 1.0 : 0.5)
                        Text("→ Next")
                            .opacity(viewModel.currentIndex < viewModel.imageFiles.count - 1 ? 1.0 : 0.5)
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.6))
                    )
                    
                    Spacer()
                }
            }
        }
        .padding()
    }
    
    private var slideShowControlsOverlay: some View {
        GeometryReader { geometry in
            VStack {
                Spacer()
                
                HStack {
                    Spacer()
                    
                    GlassmorphismControlsView(
                        isSlideShowRunning: slideShowViewModel.isRunning,
                        currentIndex: viewModel.currentIndex,
                        totalCount: viewModel.imageFiles.count,
                        isRepeatEnabled: slideShowViewModel.isRepeatEnabled,
                        isLeftKeyPressed: isLeftKeyPressed,
                        isSpaceKeyPressed: isSpaceKeyPressed,
                        isRightKeyPressed: isRightKeyPressed,
                        onPrevious: {
                            performUserAction { session.startNavigation(.previous) }
                        },
                        onToggleSlideShow: {
                            performUserAction {
                                slideShowViewModel.toggleSlideShow()
                            }
                        },
                        onNext: {
                            performUserAction { session.startNavigation(.next) }
                        },
                        onToggleRepeat: {
                            performUserAction {
                                withAnimation(.fromSettings(.ui)) {
                                    slideShowViewModel.toggleRepeatMode()
                                }
                            }
                        },
                        onProgressTapped: { index in
                            performUserAction { session.startNavigation(.index(index)) }
                        }
                    )
                    .frame(maxWidth: max(Self.controlsMinimumWidth, geometry.size.width / 4))
                    
                    Spacer()
                }
            }
            .padding()
        }
    }
    
    
    // MARK: - User Action Handling

    /// Executes a user action while automatically registering activity for auto-hide controls
    /// - Parameter action: The action to perform
    private func performUserAction(_ action: () -> Void) {
        autoHideManager.registerActivity()
        action()
    }

    // MARK: - Input Handling

    /// Highlights a key's on-screen button until `work` completes, plus a short moment.
    private func showKeyFeedback(_ pressed: Binding<Bool>, until work: Task<Void, Never>? = nil) {
        withAnimation(.fromSettings(.feedback)) {
            pressed.wrappedValue = true
        }
        Task {
            await work?.value
            try? await Task.sleep(for: Self.keyFeedbackDuration)
            withAnimation(.fromSettings(.feedback)) {
                pressed.wrappedValue = false
            }
        }
    }

    /// Whether a key press counts as activity that wakes the auto-hide controls.
    ///
    /// The four navigation arrows are exempt: once the player has faded out, browsing
    /// with the keyboard keeps it out of the way, and while it is still on screen the
    /// arrows neither reveal nor extend it. Every other key registers activity as usual.
    static func affectsAutoHideControls(_ key: KeyEquivalent) -> Bool {
        switch key {
        case .leftArrow, .rightArrow, .upArrow, .downArrow:
            return false
        default:
            return true
        }
    }

    private func handleKeyPress(_ key: KeyEquivalent) -> KeyPress.Result {
        if Self.affectsAutoHideControls(key) {
            autoHideManager.registerActivity()
        }

        switch key {
        case .leftArrow, .upArrow:
            showKeyFeedback($isLeftKeyPressed, until: session.startNavigation(.previous))
        case .rightArrow, .downArrow:
            showKeyFeedback($isRightKeyPressed, until: session.startNavigation(.next))
        case .space:
            slideShowViewModel.toggleSlideShow()
            showKeyFeedback($isSpaceKeyPressed)
        default:
            return .ignored
        }
        return .handled
    }
}

// MARK: - Preview

#if DEBUG
#Preview("Dark Mode - Empty State") {
    ImageGalleryView(session: ViewerSession(dependencies: MockDependencyContainer()))
        .preferredColorScheme(.dark)
        .frame(width: 800, height: 600)
}

#Preview("Light Mode - With Images") {
    let session = ViewerSession(dependencies: MockDependencyContainer())
    let viewModel = session.gallery
    
    // Simulate loaded images
    Task { @MainActor in
        viewModel.imageFiles = [
            ImageFile(url: URL(fileURLWithPath: "/image1.jpg"), fileName: "image1.jpg", fileSize: 1024000, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/image2.jpg"), fileName: "image2.jpg", fileSize: 2048000, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/image3.jpg"), fileName: "image3.jpg", fileSize: 3072000, createdDate: Date())
        ]
        viewModel.currentIndex = 1
    }
    
    return ImageGalleryView(session: session)
        .preferredColorScheme(.light)
        .frame(width: 800, height: 600)
}

#Preview("Slideshow Running") {
    let session = ViewerSession(dependencies: MockDependencyContainer())
    let viewModel = session.gallery
    
    // Simulate loaded images and running slideshow
    Task { @MainActor in
        viewModel.imageFiles = [
            ImageFile(url: URL(fileURLWithPath: "/photo1.jpg"), fileName: "photo1.jpg", fileSize: 5242880, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/photo2.jpg"), fileName: "photo2.jpg", fileSize: 4194304, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/photo3.jpg"), fileName: "photo3.jpg", fileSize: 6291456, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/photo4.jpg"), fileName: "photo4.jpg", fileSize: 3145728, createdDate: Date()),
            ImageFile(url: URL(fileURLWithPath: "/photo5.jpg"), fileName: "photo5.jpg", fileSize: 7340032, createdDate: Date())
        ]
        viewModel.currentIndex = 2
    }
    
    return ImageGalleryView(session: session)
        .preferredColorScheme(.dark)
        .frame(width: 1024, height: 768)
}

#Preview("Compact View") {
    ImageGalleryView(session: ViewerSession(dependencies: MockDependencyContainer()))
        .preferredColorScheme(.dark)
        .frame(width: 400, height: 300)
}

#Preview("Loading State") {
    let session = ViewerSession(dependencies: MockDependencyContainer())
    let viewModel = session.gallery
    
    // Simulate loading state
    Task { @MainActor in
        viewModel.isLoading = true
    }
    
    return ImageGalleryView(session: session)
        .preferredColorScheme(.dark)
        .frame(width: 600, height: 400)
}

#Preview("Error State") {
    let session = ViewerSession(dependencies: MockDependencyContainer())
    let viewModel = session.gallery
    
    // Simulate error state
    Task { @MainActor in
        viewModel.errorMessage = "Failed to load images from the selected folder"
    }
    
    return ImageGalleryView(session: session)
        .preferredColorScheme(.dark)
        .frame(width: 600, height: 400)
}
#endif
