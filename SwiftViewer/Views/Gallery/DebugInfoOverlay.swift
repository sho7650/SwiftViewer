//
//  DebugInfoOverlay.swift
//  SwiftViewer
//
//  File details and key hints, shown over the image while debug mode is on.
//

import SwiftUI

struct DebugInfoOverlay: View {
    let viewModel: ImageGalleryViewModel

    private enum Metrics {
        static let lineSpacing: CGFloat = 4
        static let secondaryOpacity: Double = 0.8
        static let hintOpacity: Double = 0.7
        static let unavailableOpacity: Double = 0.5
    }

    private var canGoPrevious: Bool { viewModel.currentIndex > 0 }
    private var canGoNext: Bool { viewModel.currentIndex < viewModel.imageFiles.count - 1 }

    var body: some View {
        VStack {
            fileInfo
                .frame(maxWidth: .infinity, alignment: .trailing)
            Spacer()
            navigationHints
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
    }

    private var fileInfo: some View {
        VStack(alignment: .trailing, spacing: Metrics.lineSpacing) {
            if let imageFile = viewModel.currentImageFile {
                Text(imageFile.fileName)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(imageFile.formattedFileSize)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(Metrics.secondaryOpacity))
            }

            Text(viewModel.currentImageIndex)
                .font(.caption)
                .foregroundStyle(.white.opacity(Metrics.secondaryOpacity))
        }
        .debugBadgeStyle()
    }

    private var navigationHints: some View {
        VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            Text("← Previous")
                .opacity(canGoPrevious ? 1.0 : Metrics.unavailableOpacity)
            Text("→ Next")
                .opacity(canGoNext ? 1.0 : Metrics.unavailableOpacity)
        }
        .font(.caption)
        .foregroundStyle(.white.opacity(Metrics.hintOpacity))
        .debugBadgeStyle()
    }
}

/// The dark rounded panel behind each debug readout.
struct DebugBadgeStyle: ViewModifier {
    static let cornerRadius: CGFloat = 8
    static let backgroundOpacity: Double = 0.6

    func body(content: Content) -> some View {
        content
            .padding()
            .background(
                RoundedRectangle(cornerRadius: Self.cornerRadius)
                    .fill(Color.black.opacity(Self.backgroundOpacity))
            )
    }
}

extension View {
    func debugBadgeStyle() -> some View {
        modifier(DebugBadgeStyle())
    }
}
