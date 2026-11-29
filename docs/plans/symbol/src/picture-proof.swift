// Checks the finished pictures, not the symbol files. Every glyph of ours in a picture is drawn in a box that leaves
// clear room round the ink (places.js pads each one by at least 1.5 px; AppKit's images carry their own margin). So
// in the finished PNG the outermost ring of pixels of each glyph's box must look like the pixels just outside it. Ink
// on that ring means the glyph reaches its box: it was cut by a viewport, a compositing layer or a container.
//   swift picture-proof.swift <png> <glyphs.json>     glyphs.json: [[x, y, w, h], ...] in points; the PNG is 2 px per point
import AppKit
let a = CommandLine.arguments
let rep = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[1])))!
let rects = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: a[2]))) as! [[Any]]
let W = rep.pixelsWide, H = rep.pixelsHigh, n = rep.bitsPerPixel / 8, p = rep.bitmapData!, row = rep.bytesPerRow      // bytes per pixel, padding included
func px(_ x: Int, _ y: Int) -> [Double] { let X = min(max(x, 0), W - 1), Y = min(max(y, 0), H - 1), o = Y * row + X * n; return [Double(p[o]) / 255, Double(p[o + 1]) / 255, Double(p[o + 2]) / 255] }
func diff(_ u: [Double], _ v: [Double]) -> Double { max(abs(u[0] - v[0]), abs(u[1] - v[1]), abs(u[2] - v[2])) }
var bad = 0, worst = 0
for (i, r) in rects.enumerated() {
  let v = r.prefix(4).map { ($0 as! NSNumber).doubleValue * 2 }
  let x0 = Int(v[0].rounded(.up)), y0 = Int(v[1].rounded(.up)), x1 = Int((v[0] + v[2]).rounded(.down)) - 1, y1 = Int((v[1] + v[3]).rounded(.down)) - 1      // the box's own outermost whole pixels
  var ink = 0, sides: [String: Int] = [:]
  for x in x0...x1 { if diff(px(x, y0), px(x, y0 - 2)) > 0.06 { ink += 1; sides["top", default: 0] += 1 }; if diff(px(x, y1), px(x, y1 + 2)) > 0.06 { ink += 1; sides["bottom", default: 0] += 1 } }
  for y in y0...y1 { if diff(px(x0, y), px(x0 - 2, y)) > 0.06 { ink += 1; sides["left", default: 0] += 1 }; if diff(px(x1, y), px(x1 + 2, y)) > 0.06 { ink += 1; sides["right", default: 0] += 1 } }
  worst = max(worst, ink)
  if ink > 2 { bad += 1; print(String(format: "CUT glyph %d at %.0f, %.0f pt (%.0f x %.0f pt): ink on the edge of its box: %@", i + 1, v[0] / 2, v[1] / 2, v[2] / 2, v[3] / 2, sides.map { "\($0.value) px on the \($0.key)" }.sorted().joined(separator: ", "))) }
}
print(String(format: "%@: %d glyphs, %d with ink on the edge of their box (most edge pixels with ink on any glyph: %d, limit 2)", (a[1] as NSString).lastPathComponent, rects.count, bad, worst))
