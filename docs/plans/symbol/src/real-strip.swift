// Cuts the status-item end of a real menu bar capture into two strips for the before / after picture:
// one as captured, one with Cutling's present icon painted out (each row blended between the pixels beside it).
//   swift real-strip.swift <capture.png> <cropX0pt> <cropX1pt> <heightPt> <iconX0pt> <iconX1pt> <iconY0pt> <iconY1pt> <outDir>
import AppKit
let a = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[1])))!
let n = a[2...8].map { Int(Double($0)! * 2) }, out = a[9]
let (cx0, cx1, h, ix0, ix1, iy0, iy1) = (n[0], n[1], n[2], n[3], n[4], n[5], n[6])
func strip(clean: Bool) -> NSBitmapImageRep {
  let r = NSBitmapImageRep(cgImage: src.cgImage!.cropping(to: CGRect(x: cx0, y: 0, width: cx1 - cx0, height: h))!)
  guard clean else { return r }
  let p = r.bitmapData!, n = r.samplesPerPixel, row = r.bytesPerRow
  for y in iy0...iy1 { for x in ix0...ix1 { let t = Double(x - ix0 + 1) / Double(ix1 - ix0 + 2)
    for c in 0..<min(3, n) { let l = Double(p[y * row + (ix0 - 1 - cx0) * n + c]), rr = Double(p[y * row + (ix1 + 1 - cx0) * n + c]); p[y * row + (x - cx0) * n + c] = UInt8(l + (rr - l) * t) } } }
  return r
}
try! strip(clean: false).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/menubar-before.png"))
try! strip(clean: true).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/menubar-clean.png"))
