import SwiftUI

/// Shows an animated GIF, falling back to the still image the pipeline already decoded
/// while the first frame is pending, or when the file is not animatable.
struct SimpleAnimatedImageView: View {
    let url: URL
    let stillImage: NSImage
    let contentMode: ContentMode

    @State private var player = AnimatedImagePlayer()

    var body: some View {
        displayedImage
            .resizable()
            .aspectRatio(contentMode: contentMode)
            .clipped()
            .task(id: url) {
                await player.play(url: url)
            }
            .onDisappear {
                player.stop()
            }
    }

    private var displayedImage: Image {
        if let frame = player.currentFrame {
            Image(decorative: frame, scale: 1)
        } else {
            Image(nsImage: stillImage)
        }
    }
}

#Preview {
    SimpleAnimatedImageView(
        url: URL(fileURLWithPath: "/path/to/sample.gif"),
        stillImage: NSImage(systemSymbolName: "photo", accessibilityDescription: nil) ?? NSImage(),
        contentMode: .fit
    )
    .frame(width: 400, height: 300)
}
