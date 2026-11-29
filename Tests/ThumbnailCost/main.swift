// Time to make a keyboard/grid thumbnail for each stress picture, with the long side uncapped (before) and capped at 4,096 (after).
// Run: Tests/ThumbnailCost/run.sh   (ImageIO on the Mac; the iOS numbers are of the same order)
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func png(_ width: Int, _ height: Int, gray: Bool = false) -> Data {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: gray ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: gray ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue)!
    var offset = 0
    while offset < max(width, height) {
        context.setFillColor(CGColor(gray: CGFloat(offset / 64 % 7) / 7, alpha: 1))
        context.fill(width > height ? CGRect(x: offset, y: 0, width: 64, height: height) : CGRect(x: 0, y: offset, width: width, height: 64))
        offset += 64
    }
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}

func thumbnail(_ data: Data, cap: CGFloat?) -> (CGSize, Duration) {
    let clock = ContinuousClock()
    var size = CGSize.zero
    let took = clock.measure {
        let source = CGImageSourceCreateWithData(data as CFData, nil)!
        let p = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as! [CFString: Any]
        let w = p[kCGImagePropertyPixelWidth] as! CGFloat, h = p[kCGImagePropertyPixelHeight] as! CGFloat
        var side = max(w, h) * 200 / min(w, h)
        if let cap { side = min(cap, side) }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: side]
        if let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) { size = CGSize(width: image.width, height: image.height) }
    }
    return (size, took)
}

for (name, data) in [("1x20000", png(1, 20_000)), ("20000x1", png(20_000, 1)), ("1170x30000", png(1_170, 30_000)),
                     ("30000x1170", png(30_000, 1_170)), ("12000x12000 gray", png(12_000, 12_000, gray: true))] {
    let before = thumbnail(data, cap: nil), after = thumbnail(data, cap: 4_096)
    print("\(name.padding(toLength: 18, withPad: " ", startingAt: 0)) before \(before.0.width)x\(before.0.height) \(before.1)   after \(after.0.width)x\(after.0.height) \(after.1)")
}
