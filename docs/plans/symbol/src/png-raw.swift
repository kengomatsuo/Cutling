// Turns a PNG into raw RGBA bytes (straight alpha) in sRGB (a capture carries the display's own colour profile; the pictures are
// written as sRGB, so the colours are converted once, here, and no pixel is resampled), and prints "width height".
//   png-raw in.png out.raw      (bar.mjs compiles and runs it)
import AppKit
let a = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[1])))!
let W = src.pixelsWide, H = src.pixelsHigh, cg = src.cgImage!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.interpolationQuality = .none
ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))
let p = ctx.data!.assumingMemoryBound(to: UInt8.self)      // premultiplied; a window capture has clear corners, so give the colours back their own values
for i in 0..<(W * H) { let al = Int(p[i * 4 + 3]); if al > 0 && al < 255 { for c in 0..<3 { p[i * 4 + c] = UInt8(min(255, Int(p[i * 4 + c]) * 255 / al)) } } }
try! Data(bytes: ctx.data!, count: W * H * 4).write(to: URL(fileURLWithPath: a[2]))
print("\(W) \(H)")
