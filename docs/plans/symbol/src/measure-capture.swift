// Measures the glyphs in a real capture: splits a strip into glyphs by empty columns and prints each one's size in points,
// how much of its box is inked (outline glyphs are low, filled ones high) and its mean stroke (2 x area / perimeter).
//   swift measure-capture.swift <png> <x0> <y0> <x1> <y1> <pxPerPt> <light|dark glyphs> [minGapPx]
import AppKit
let a = CommandLine.arguments
let rep = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[1])))!
let x0 = Int(a[2])!, y0 = Int(a[3])!, x1 = Int(a[4])!, y1 = Int(a[5])!, k = Double(a[6])!, light = a[7] == "light", gap = a.count > 8 ? Int(a[8])! : 10
func lum(_ x: Int, _ y: Int) -> Double { let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!; return 0.2126 * Double(c.redComponent) + 0.7152 * Double(c.greenComponent) + 0.0722 * Double(c.blueComponent) }
// background per column = median of the strip's top and bottom rows; ink = far from it on the glyph's side
var ink = [[Double]](repeating: [Double](repeating: 0, count: y1 - y0), count: x1 - x0)
for x in x0..<x1 { let bg = (lum(x, y0) + lum(x, y1 - 1)) / 2
  for y in y0..<y1 { let d = light ? lum(x, y) - bg : bg - lum(x, y); let full = light ? 1 - bg : bg; ink[x - x0][y - y0] = max(0, min(1, d / max(0.15, full))) } }
var cols = [Bool](); for c in ink { cols.append(c.contains { $0 > 0.5 }) }
var runs: [(Int, Int)] = []; var s = -1, lastInk = -1000
for (i, c) in cols.enumerated() { if c { if s < 0 { s = i } else if i - lastInk > gap { runs.append((s, lastInk)); s = i }; lastInk = i } }
if s >= 0 { runs.append((s, lastInk)) }
for (i, r) in runs.enumerated() {
  var top = 1 << 20, bot = -1, area = 0.0, per = 0.0
  for x in r.0...r.1 { for y in 0..<(y1 - y0) { let v = ink[x][y]; if v > 0.5 { top = min(top, y); bot = max(bot, y) }; area += v
    if v > 0.5 { for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { let X = x + dx, Y = y + dy; if X < 0 || Y < 0 || X >= ink.count || Y >= y1 - y0 || ink[X][Y] <= 0.5 { per += 1 } } } } }
  let w = Double(r.1 - r.0 + 1) / k, h = Double(bot - top + 1) / k
  let stroke = 2 * area / max(1, per * 0.80) / k           // 0.80: a pixel staircase overstates a slanted edge's length
  print(String(format: "glyph %2d  x %7.1f pt  %5.1f x %4.1f pt  inked %2.0f%% of its box  mean stroke %.2f pt  centre y %.1f", i + 1, Double(x0 + r.0) / k, w, h, 100 * area / (Double(r.1 - r.0 + 1) * Double(bot - top + 1)), stroke, (Double(y0 + top + bot) / 2 + 0.5) / k))
}
