// Proof that the system reads the templates: loads the compiled catalog as AppKit does in the app and draws each
// symbol through NSImage's symbol machinery (weights, scales, hierarchical layers), then reports ink sizes.
//   swift system-render.swift <Assets.car> <outdir>
import AppKit
let car = CommandLine.arguments[1], out = CommandLine.arguments[2]
let fm = FileManager.default
let bdir = NSTemporaryDirectory() + "CutlingSymbolProof-\(getpid()).bundle"
try! fm.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
try! fm.copyItem(atPath: car, toPath: bdir + "/Contents/Resources/Assets.car")
try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.symbol</string><key>CFBundlePackageType</key><string>BNDL</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
let bundle = Bundle(path: bdir)!
let weights: [(String, NSFont.Weight)] = [("Ultralight", .ultraLight), ("Regular", .regular), ("Semibold", .semibold), ("Black", .black)]
func draw(_ img: NSImage, k: Int, per: Double = 1) -> (NSBitmapImageRep, String) {
  let sz = img.size
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(ceil(sz.width)) * k, pixelsHigh: Int(ceil(sz.height)) * k, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: ceil(sz.width), height: ceil(sz.height))
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(origin: .zero, size: sz))
  NSGraphicsContext.restoreGraphicsState()
  var x0 = rep.pixelsWide, x1 = -1, y0 = rep.pixelsHigh, y1 = -1; var levels = Set<Int>()
  for y in 0..<rep.pixelsHigh { for x in 0..<rep.pixelsWide { let a = Int(rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3]); if a > 127 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) }; if a > 20 { levels.insert(a / 16) } } }
  return (rep, String(format: "ink %.2fx%.2f img %.0fx%.0f alphaLevels %d", Double(x1 - x0 + 1) / Double(k) / per, Double(y1 - y0 + 1) / Double(k) / per, sz.width / per, sz.height / per, levels.count))
}
for name in ["cutling", "cutling.fill", "cutling.badge.plus", "cutling.fill.badge.plus"] {
  guard let base = bundle.image(forResource: name) else { print("MISSING \(name)"); continue }
  print(name, "template:", base.isTemplate, "default size:", base.size)
  for (wn, w) in weights { for (sn, s) in [("S", NSImage.SymbolScale.small), ("M", .medium), ("L", .large)] {
    // measured at 400 pt: at small sizes AppKit fits a symbol's edges to whole points, which moves them by up to one
    let img = base.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 400, weight: w, scale: s).applying(.preferringMonochrome()))!   // one colour, so every layer counts as ink
    let (rep, info) = draw(img, k: 2, per: 4)
    print("  units", wn, sn, info)
    if sn == "M" { try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/sys-\(name)-\(wn).png")) }
  } }
  let h = base.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 100, weight: .regular).applying(.init(hierarchicalColor: .black)))!
  let (hrep, hinfo) = draw(h, k: 4); print("  hierarchical", hinfo)
  try! hrep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/sys-\(name)-hierarchical.png"))
  let m = base.withSymbolConfiguration(.init(pointSize: 13, weight: .regular))!
  let (mrep, minfo) = draw(m, k: 2); print("  13pt regular (menu bar)", minfo)
  try! mrep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/sys-\(name)-13pt@2x.png"))
}
try? fm.removeItem(atPath: bdir)
