//
//  ImageGalleryView.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import SwiftUI
import AppKit
import Observation

/// The viewer: current image over a blurred backdrop, with debug readouts and the
/// auto-hiding player on top. Owns focus, keyboard input and the view's lifecycle.
struct ImageGalleryView: View {
    let session: ViewerSession
    @FocusState private var isFocused: Bool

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

    private var showsOverlays: Bool {
        viewModel.hasImages && !viewModel.isLoading
    }

    var body: some View {
        ZStack {
            content

            if showsOverlays && settingsManager.debugLoggingEnabled {
                DebugInfoOverlay(viewModel: viewModel)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if showsOverlays {
                PlayerControlsOverlay(state: controlsState, actions: controlsActions)
                    .opacity(autoHideManager.areControlsVisible ? 1.0 : 0.0)
                    .allowsHitTesting(autoHideManager.areControlsVisible)
                    .animation(.fromSettings(.transition), value: autoHideManager.areControlsVisible)
            }
        }
        .background { backdrop }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onContinuousHover { phase in
            // Leaving the window does not hide the controls; the auto-hide timer does.
            if case .active = phase {
                autoHideManager.registerActivity()
            }
        }
        .onAppear {
            isFocused = true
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

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            GalleryLoadingView()
        } else if let errorMessage = viewModel.errorMessage {
            GalleryErrorView(message: errorMessage)
        } else if let currentImage = viewModel.currentImage {
            GalleryImageContent(
                image: currentImage,
                imageFile: viewModel.currentImageFile,
                displayMode: settingsManager.displayMode,
                transition: Self.transitionManager.createTransition(
                    for: settingsManager.transitionType,
                    duration: settingsManager.animationDuration(for: .transition)
                )
            )
        } else {
            GalleryEmptyView()
        }
    }

    /// Blurred copy of the image, or solid black; kept out of the content's layout.
    @ViewBuilder
    private var backdrop: some View {
        let source = BackdropDownscaler.usesFullImage(blurRadius: settingsManager.blurRadius)
            ? viewModel.currentImage
            : viewModel.backdropImage
        if let source {
            BlurredImageBackground(
                image: source,
                blurRadius: settingsManager.blurRadius,
                backgroundOpacity: settingsManager.blurOpacity
            )
        } else {
            Color.black
        }
    }

    private var controlsState: PlayerControlsState {
        PlayerControlsState(
            isSlideShowRunning: slideShowViewModel.isRunning,
            currentIndex: viewModel.currentIndex,
            totalCount: viewModel.imageFiles.count,
            isRepeatEnabled: slideShowViewModel.isRepeatEnabled,
            isLeftKeyPressed: isLeftKeyPressed,
            isSpaceKeyPressed: isSpaceKeyPressed,
            isRightKeyPressed: isRightKeyPressed
        )
    }

    private var controlsActions: PlayerControlsActions {
        PlayerControlsActions(
            onPrevious: { performUserAction { session.startNavigation(.previous) } },
            onToggleSlideShow: { performUserAction { slideShowViewModel.toggleSlideShow() } },
            onNext: { performUserAction { session.startNavigation(.next) } },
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
    }

    // MARK: - User Action Handling

    /// Runs a control's action, registering activity so the controls stay visible.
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
