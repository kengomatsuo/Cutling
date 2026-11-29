// Proof of the hierarchical layers as AppKit draws them: loads the compiled catalog, draws each symbol with no colour
// configuration (the asset's own rendering intent), preferring hierarchical, and preferring monochrome, and prints the
// flat opacity levels it finds. Also writes the default render, white on clear at 2x, for 13 to 16 pt (<outdir>/hier-*.png).
//   swift hier-proof.swift <Assets.car> <outdir>
import AppKit
let car = CommandLine.arguments[1], out = CommandLine.arguments[2]
let bdir = NSTemporaryDirectory() + "CutlingHier-\(getpid()).bundle"
try! FileManager.default.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
try! FileManager.default.copyItem(atPath: car, toPath: bdir + "/Contents/Resources/Assets.car")
try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.hier</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
let bundle = Bundle(path: bdir)!
func render(_ img: NSImage, k: Int) -> NSBitmapImageRep {
  let s = img.size
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(ceil(s.width)) * k, pixelsHigh: Int(ceil(s.height)) * k, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: ceil(s.width), height: ceil(s.height))
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(origin: .zero, size: s))
  NSColor.white.set(); NSRect(origin: .zero, size: rep.size).fill(using: .sourceIn)      // white, keeping the image's alpha
  NSGraphicsContext.restoreGraphicsState(); return rep
}
func levels(_ rep: NSBitmapImageRep) -> [Double] {
  let W = rep.pixelsWide, H = rep.pixelsHigh; func al(_ x: Int, _ y: Int) -> Double { Double(rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3]) / 255 }
  var bins = [Int](repeating: 0, count: 21), flat = 0
  for y in 1..<(H - 1) { for x in 1..<(W - 1) { let v = al(x, y); if v < 0.08 { continue }
    if [al(x - 1, y), al(x + 1, y), al(x, y - 1), al(x, y + 1)].allSatisfy({ abs($0 - v) < 0.03 }) { bins[Int(v * 20 + 0.5)] += 1; flat += 1 } } }
  let lv = { (n: Int) in n >= 4 && Double(n) >= 0.004 * Double(max(1, flat)) }      // a level: at least four flat pixels of it
  var r: [Double] = []; var b = 20
  while b >= 0 { if lv(bins[b]) { var n = bins[b], sum = Double(bins[b]) * Double(b); var e = b - 1; while e >= 0 && lv(bins[e]) { n += bins[e]; sum += Double(bins[e]) * Double(e); e -= 1 }; r.append(sum / Double(n) / 20); b = e } else { b -= 1 } }
  return r
}
let f = { (v: [Double]) in v.map { String(format: "%.2f", $0) }.joined(separator: " / ") }
for name in ["cutling.fill", "cutling", "cutling.badge.plus", "cutling.fill.badge.plus"] {
  let base = bundle.image(forResource: name)!
  let size = NSImage.SymbolConfiguration(pointSize: 64, weight: .medium)
  print(name, "| default:", f(levels(render(base.withSymbolConfiguration(size)!, k: 4))), "| preferringHierarchical:", f(levels(render(base.withSymbolConfiguration(size.applying(.preferringHierarchical()))!, k: 4))), "| preferringMonochrome:", f(levels(render(base.withSymbolConfiguration(size.applying(.preferringMonochrome()))!, k: 4))))
  if name == "cutling.fill" { for pt in [13, 14, 15, 16] {
    let img = base.withSymbolConfiguration(.init(pointSize: CGFloat(pt), weight: .medium).applying(.preferringHierarchical()))!
    let rep = render(img, k: 2)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/hier-\(name)-\(pt).png"))
    print("  \(pt) pt: image \(Int(img.size.width)) x \(Int(img.size.height)) pt, levels at 2x:", f(levels(rep)))
  } }
}
try? FileManager.default.removeItem(atPath: bdir)
