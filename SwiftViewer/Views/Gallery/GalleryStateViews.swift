//
//  GalleryStateViews.swift
//  SwiftViewer
//
//  What the gallery shows instead of an image: loading, error and empty states.
//

import SwiftUI

private enum StateMetrics {
    static let spacing: CGFloat = 16
    static let loadingIndicatorScale: CGFloat = 1.5
    static let errorIconSize: CGFloat = 48
    static let emptyIconSize: CGFloat = 64
    static let messageOpacity: Double = 0.8
    static let hintOpacity: Double = 0.7
}

struct GalleryLoadingView: View {
    var body: some View {
        VStack(spacing: StateMetrics.spacing) {
            ProgressView()
                .scaleEffect(StateMetrics.loadingIndicatorScale)
            Text("Loading...")
                .foregroundStyle(.white)
                .font(.headline)
        }
    }
}

struct GalleryErrorView: View {
    let message: String

    var body: some View {
        VStack(spacing: StateMetrics.spacing) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: StateMetrics.errorIconSize))
                .foregroundStyle(.red)

            Text("Error")
                .font(.headline)
                .foregroundStyle(.white)

            Text(message)
                .font(.body)
                .foregroundStyle(.white.opacity(StateMetrics.messageOpacity))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
    }
}

struct GalleryEmptyView: View {
    var body: some View {
        VStack(spacing: StateMetrics.spacing) {
            Image(systemName: "photo")
                .font(.system(size: StateMetrics.emptyIconSize))
                .foregroundStyle(.gray)

            Text("No Image Selected")
                .font(.headline)
                .foregroundStyle(.white)

            Text("Use ← → keys to navigate when images are loaded")
                .font(.body)
                .foregroundStyle(.white.opacity(StateMetrics.hintOpacity))
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
