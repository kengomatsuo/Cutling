//
//  DisplayImage.swift
//  Cutling
//
//  A picture as a screen draws it. A saved image can be 20,000 points on a side, whose decoded bitmap is gigabytes; a view
//  draws at most a few thousand pixels, so ImageIO decodes it to that size and the original is never held decoded.
//  Copying and saving read the file's own bytes and never come through here.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
import ImageIO
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

enum DisplayImage {
    /// The most pixels either side of a drawn picture has: the full width of a 12.9-inch iPad at 2x, and a long strip's
    /// long side, which a screen shows far smaller.
    nonisolated static let maxPixels = 3000

    /// The picture cut down to `maxPixels` on its long side (never enlarged), turned upright; nil when it is not an image.
    nonisolated static func cgImage(from data: Data, maxPixels: Int = maxPixels) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// How a strip is laid out on screen: its size in points and the way it scrolls.
    struct Strip: Equatable {
        var width: CGFloat
        var height: CGFloat
        var horizontal: Bool
    }

    /// A picture whose long side is over 3 times its short side (a panorama, a long screenshot, a 1 by 20,000 line) fitted whole
    /// is a sliver; it is shown instead with its short side at least 120 pt and at most 450 pt, scrolling along its length, which
    /// stops at 8,000 pt (a layer that long is as much as the screen's compositor draws). nil for any other picture.
    nonisolated static func strip(width: Int, height: Int) -> Strip? {
        guard width > 0, height > 0 else { return nil }
        let long = CGFloat(max(width, height)), short = CGFloat(min(width, height))
        let aspect = long / short
        guard aspect > 3 else { return nil }
        let cap: CGFloat = 8_000
        let shortSide = min(450, max(120, cap / aspect))
        let longSide = min(cap, shortSide * aspect)
        return width > height ? Strip(width: longSide, height: shortSide, horizontal: true)
                              : Strip(width: shortSide, height: longSide, horizontal: false)
    }

    /// The picture's size in pixels from its header, without decoding it.
    nonisolated static func pixelSize(of data: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (width, height)
    }
}

#if canImport(UIKit)
/// Like `loadPlatformImage(from:)`, for a picture a view draws.
func loadDisplayImage(from data: Data, maxPixels: Int = DisplayImage.maxPixels) -> UIImage? {
    DisplayImage.cgImage(from: data, maxPixels: maxPixels).map { UIImage(cgImage: $0) }
}
#elseif canImport(AppKit)
func loadDisplayImage(from data: Data, maxPixels: Int = DisplayImage.maxPixels) -> NSImage? {
    DisplayImage.cgImage(from: data, maxPixels: maxPixels).map { NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height)) }
}
#endif
