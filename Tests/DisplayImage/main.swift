import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

func png(_ width: Int, _ height: Int) -> Data {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    context.setFillColor(CGColor(gray: 0.5, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}

for (width, height) in [(1, 20_000), (20_000, 1), (1_170, 30_000), (12_000, 12_000), (800, 600), (1, 1)] {
    let data = png(width, height)
    let clock = ContinuousClock()
    var image: CGImage?
    let took = clock.measure { image = DisplayImage.cgImage(from: data) }
    guard let image else { check(false, "\(width)x\(height) decodes"); continue }
    check(max(image.width, image.height) <= DisplayImage.maxPixels, "\(width)x\(height) is cut to \(image.width)x\(image.height)")
    check(image.width <= width && image.height <= height, "\(width)x\(height) is never enlarged (\(image.width)x\(image.height))")
    check(DisplayImage.pixelSize(of: data)! == (width, height), "\(width)x\(height) size from the header")
    print("\(width)x\(height) -> \(image.width)x\(image.height) in \(took)")
}
check(DisplayImage.cgImage(from: Data((0..<4096).map { UInt8($0 & 0xFF) })) == nil, "garbage is not an image")
check(DisplayImage.cgImage(from: Data()) == nil, "empty data is not an image")
check(DisplayImage.pixelSize(of: Data()) == nil, "empty data has no size")

// A strip (long side over 3 times the short) is shown at a readable width and scrolled along its length, as Photos shows a panorama.
check(DisplayImage.strip(width: 800, height: 600) == nil, "an ordinary picture is no strip")
check(DisplayImage.strip(width: 1_200, height: 400) == nil, "3 to 1 is still fitted whole")
let wide = DisplayImage.strip(width: 20_000, height: 1)!
check(wide.horizontal && wide.height == 120 && wide.width == 8_000, "20000x1 is 8000x120 pt, scrolling across: \(wide)")
let tall = DisplayImage.strip(width: 1, height: 20_000)!
check(!tall.horizontal && tall.width == 120 && tall.height == 8_000, "1x20000 is 120x8000 pt, scrolling down: \(tall)")
let shot = DisplayImage.strip(width: 1_170, height: 30_000)!
check(!shot.horizontal && shot.height == 8_000 && shot.width > 300 && shot.width < 320, "a 30000-pt screenshot keeps its shape up to the cap: \(shot)")
let pano = DisplayImage.strip(width: 6_000, height: 1_000)!
check(pano.horizontal && pano.height == 450 && pano.width == 2_700, "a 6:1 panorama is 450 pt tall: \(pano)")

if failures == 0 { print("all passed") } else { print("\(failures) failed"); exit(1) }
