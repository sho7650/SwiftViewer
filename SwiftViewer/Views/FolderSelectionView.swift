//
//  FolderSelectionView.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/21.
//

import SwiftUI

struct FolderSelectionView: View {
    let onFolderSelected: (URL) -> Void

    private let settingsManager: SettingsManager

    @State private var isDragOver = false

    private enum Metrics {
        static let sectionSpacing: CGFloat = 40
        static let brandingSpacing: CGFloat = 16
        static let actionSpacing: CGFloat = 24
        static let dropAreaSpacing: CGFloat = 12
        static let helpSpacing: CGFloat = 8
        static let keyTipSpacing: CGFloat = 16
        static let iconSize: CGFloat = 80
        static let contentPadding: CGFloat = 40
        static let dropZoneHeight: CGFloat = 120
        static let dropZoneCornerRadius: CGFloat = 12
        static let dropZoneLineWidth: CGFloat = 2
        static let dropZoneDash: [CGFloat] = [8, 4]
        static let dropZoneIdleOpacity: Double = 0.5
        static let dropZoneTargetedFillOpacity: Double = 0.1
        static let dragOverScale: CGFloat = 1.05
    }

    init(
        settingsManager: SettingsManager,
        onFolderSelected: @escaping (URL) -> Void
    ) {
        self.settingsManager = settingsManager
        self.onFolderSelected = onFolderSelected
    }

    var body: some View {
        VStack(spacing: Metrics.sectionSpacing) {
            branding

            VStack(spacing: Metrics.actionSpacing) {
                chooseFolderButton

                VStack(spacing: Metrics.dropAreaSpacing) {
                    Text("or")
                        .foregroundStyle(.secondary)

                    dropZone
                }
            }

            helpText
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Metrics.contentPadding)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Subviews

    private var branding: some View {
        VStack(spacing: Metrics.brandingSpacing) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: Metrics.iconSize))
                .foregroundStyle(Color.accentColor)

            Text("SwiftViewer")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Select a folder to view images")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private var chooseFolderButton: some View {
        Button {
            FolderPicker.present(onSelect: onFolderSelected)
        } label: {
            Label("Choose Folder", systemImage: "folder")
                .font(.title2)
                .fontWeight(.medium)
        }
        .buttonStyle(.glassProminent)
        // Resolves to `.large` on macOS; the largest size the platform offers.
        .controlSize(.extraLarge)
        .help("Choose a folder of images (⌘O)")
        .scaleEffect(isDragOver ? Metrics.dragOverScale : 1.0)
        .animation(.fromSettings(.ui), value: isDragOver)
    }

    private var dropZone: some View {
        RoundedRectangle(cornerRadius: Metrics.dropZoneCornerRadius)
            .strokeBorder(
                isDragOver ? Color.accentColor : Color.secondary.opacity(Metrics.dropZoneIdleOpacity),
                style: StrokeStyle(lineWidth: Metrics.dropZoneLineWidth, dash: Metrics.dropZoneDash)
            )
            .background(
                RoundedRectangle(cornerRadius: Metrics.dropZoneCornerRadius)
                    .fill(isDragOver ? Color.accentColor.opacity(Metrics.dropZoneTargetedFillOpacity) : Color.clear)
            )
            .overlay(
                VStack(spacing: Metrics.helpSpacing) {
                    Image(systemName: "arrow.down.doc")
                        .font(.title)
                    Text("Drop folder here")
                        .font(.headline)
                }
                .foregroundStyle(isDragOver ? Color.accentColor : Color.secondary)
            )
            .frame(height: Metrics.dropZoneHeight)
            .dropDestination(for: URL.self) { urls, _ in
                handleDrop(urls)
            } isTargeted: { isTargeted in
                isDragOver = isTargeted
            }
    }

    private var helpText: some View {
        VStack(spacing: Metrics.helpSpacing) {
            Text("Supported formats: JPG, JPEG, HEIC, GIF")
                .font(.caption)
                .foregroundStyle(.secondary)

            if settingsManager.debugLoggingEnabled {
                HStack(spacing: Metrics.keyTipSpacing) {
                    Label("Arrow keys to navigate", systemImage: "arrow.left.arrow.right")
                    Label("⌘F for fullscreen", systemImage: "arrow.up.left.and.arrow.down.right")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Actions

    /// Accepts a single dropped folder; files and other items are refused so the drop
    /// animates back to where it came from.
    private func handleDrop(_ urls: [URL]) -> Bool {
        guard let url = urls.first, FolderPicker.isFolder(url) else {
            Logger.shared.debug("[FolderSelectionView] Ignored drop that is not a folder")
            return false
        }
        onFolderSelected(url)
        return true
    }
}

#if DEBUG
#Preview {
    FolderSelectionView(settingsManager: .inMemory()) { url in
        Logger.shared.debug("Folder selected: \(Logger.sanitizePath(url))")
    }
    .frame(width: 600, height: 500)
}
#endif
