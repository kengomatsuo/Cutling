// Finds the opacity layers of each glyph in a real capture: splits a strip into glyphs by empty columns, turns each
// pixel into coverage (0 = background, 1 = pure white or black glyph colour), and prints the flat levels it finds
// (pixels whose four neighbours agree within 0.06), as level and share of the glyph's flat pixels.
// One level near 1.0 = monochrome; two or three levels = hierarchical or palette (layers at their own opacity).
//   swift measure-layers.swift <png> <x0> <y0> <x1> <y1> <pxPerPt> <light|dark glyphs> [minGapPx]
import AppKit
let a = CommandLine.arguments
let rep = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[1])))!
let x0 = Int(a[2])!, y0 = Int(a[3])!, x1 = Int(a[4])!, y1 = Int(a[5])!, k = Double(a[6])!, light = a[7] == "light", gap = a.count > 8 ? Int(a[8])! : 10
func lum(_ x: Int, _ y: Int) -> Double { let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!; return 0.2126 * Double(c.redComponent) + 0.7152 * Double(c.greenComponent) + 0.0722 * Double(c.blueComponent) }
let W = x1 - x0, H = y1 - y0
var cov = [[Double]](repeating: [Double](repeating: 0, count: H), count: W)
for x in 0..<W { let bg = (lum(x + x0, y0) + lum(x + x0, y1 - 1)) / 2
  for y in 0..<H { let l = lum(x + x0, y + y0); cov[x][y] = max(0, min(1.05, light ? (l - bg) / max(0.05, 1 - bg) : (bg - l) / max(0.05, bg))) } }
var runs: [(Int, Int)] = []; var s = -1, last = -1000
for x in 0..<W where cov[x].contains(where: { $0 > 0.3 }) { if s < 0 { s = x } else if x - last > gap { runs.append((s, last)); s = x }; last = x }
if s >= 0 { runs.append((s, last)) }
for (i, r) in runs.enumerated() {
  var bins = [Int](repeating: 0, count: 22), flat = 0, peak = [Double]()
  for x in max(1, r.0)...min(W - 2, r.1) { for y in 1..<(H - 1) { let v = cov[x][y]; if v < 0.1 { continue }; peak.append(v)
    if [cov[x - 1][y], cov[x + 1][y], cov[x][y - 1], cov[x][y + 1]].allSatisfy({ abs($0 - v) < 0.06 }) { bins[min(21, Int(v * 20 + 0.5))] += 1; flat += 1 } } }
  peak.sort(); let p98 = peak.isEmpty ? 0 : peak[Int(Double(peak.count - 1) * 0.98)]
  var levels: [String] = []; var b = 0
  while b < 22 { if Double(bins[b]) >= 0.06 * Double(max(1, flat)) { var n = bins[b], sum = Double(bins[b]) * Double(b); var e = b + 1; while e < 22 && Double(bins[e]) >= 0.06 * Double(max(1, flat)) { n += bins[e]; sum += Double(bins[e]) * Double(e); e += 1 }
      levels.append(String(format: "%.2f (%d%%)", sum / Double(n) / 20, 100 * n / max(1, flat))); b = e } else { b += 1 } }
  print(String(format: "glyph %2d  x %6.1f pt  w %4.1f pt  peak %.2f  flat px %4d  levels: %@", i + 1, Double(x0 + r.0) / k, Double(r.1 - r.0 + 1) / k, p98, flat, levels.joined(separator: ", ")))
}
