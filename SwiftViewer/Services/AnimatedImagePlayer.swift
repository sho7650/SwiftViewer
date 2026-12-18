//
//  AnimatedImagePlayer.swift
//  SwiftViewer
//
//  Plays an animated GIF one frame at a time through ImageIO, so that only the
//  current frame is ever held in memory and decoding stays off the main thread.
//

import Foundation
import CoreGraphics
import ImageIO
import Observation

/// Frame count and pixel size of an image file, read from its header without decoding.
struct AnimatedImageInfo: Equatable, Sendable {
    let frameCount: Int
    let pixelWidth: Int
    let pixelHeight: Int

    /// Frames beyond the decode caps of `DecodeTarget` are not animated: ImageIO's
    /// animation API decodes every frame at full size (it cannot downsample), so a
    /// crafted header could otherwise force gigabytes of allocation per frame.
    var isAnimatable: Bool {
        let longEdge = CGFloat(max(pixelWidth, pixelHeight))
        let area = CGFloat(pixelWidth) * CGFloat(pixelHeight)
        return frameCount > 1
            && longEdge <= DecodeTarget.maxDecodePixelSize
            && area <= DecodeTarget.maxDecodedPixelArea
    }

    /// Reads the header of the image at `url`; nil when it is not a readable image.
    static func read(from url: URL) -> AnimatedImageInfo? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else { return nil }
        let frameCount = CGImageSourceGetCount(source)
        guard frameCount > 0,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, options) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else {
            return nil
        }
        return AnimatedImageInfo(frameCount: frameCount, pixelWidth: width, pixelHeight: height)
    }
}

/// Holds the frame currently on screen for one animated image and the playback state.
///
/// Each `play(url:)` starts a new generation; frames from an earlier generation, or
/// delivered after `stop()`, are dropped and tell ImageIO to end that animation.
@MainActor
@Observable
final class AnimatedImagePlayer {
    /// Receives frame `index`; returns false to end the animation.
    typealias FrameSink = @MainActor (_ index: Int, _ frame: CGImage) -> Bool
    /// Starts an animation of the file at the URL, calling the sink on the main actor per frame.
    typealias Animator = @MainActor (_ url: URL, _ sink: @escaping FrameSink) -> OSStatus

    enum State: Equatable {
        case idle
        /// Not animatable (single frame, unreadable or too large): show the still image.
        case still
        case playing
        /// ImageIO refused the file: show the still image.
        case failed
    }

    private(set) var currentFrame: CGImage?
    private(set) var state: State = .idle

    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let animator: Animator
    @ObservationIgnored private let inspector: Inspector

    /// Reads the file header. Runs off the main actor: for a GIF, ImageIO counts frames by
    /// scanning the whole file.
    typealias Inspector = @Sendable (URL) -> AnimatedImageInfo?

    init(
        animator: @escaping Animator = AnimatedImagePlayer.animateWithImageIO,
        inspector: @escaping Inspector = { AnimatedImageInfo.read(from: $0) }
    ) {
        self.animator = animator
        self.inspector = inspector
    }

    func play(url: URL) async {
        stop()
        let playGeneration = generation
        let inspector = self.inspector
        let info = await Task.detached(priority: .userInitiated) { inspector(url) }.value
        // A newer `play`, a `stop()` or the view going away superseded this request meanwhile.
        guard playGeneration == generation, !Task.isCancelled else { return }
        guard info?.isAnimatable == true else {
            state = .still
            return
        }

        state = .playing
        let status = animator(url) { [weak self] _, frame in
            self?.accept(frame, from: playGeneration) ?? false
        }
        if status != noErr, playGeneration == generation {
            Logger.shared.warning("GIF animation failed for \(url.lastPathComponent): OSStatus \(status)")
            state = .failed
        }
    }

    func stop() {
        generation += 1
        currentFrame = nil
        state = .idle
    }

    private func accept(_ frame: CGImage, from frameGeneration: Int) -> Bool {
        guard frameGeneration == generation, state == .playing else { return false }
        currentFrame = frame
        return true
    }

    /// ImageIO decodes frames lazily on its own queue, honours the file's frame delays
    /// and loop count, and calls the block on the main queue (documented behaviour).
    static func animateWithImageIO(url: URL, sink: @escaping FrameSink) -> OSStatus {
        CGAnimateImageAtURLWithBlock(url as CFURL, nil) { index, frame, stop in
            let keepGoing = MainActor.assumeIsolated { sink(index, frame) }
            if !keepGoing {
                stop.pointee = true
            }
        }
    }
}
