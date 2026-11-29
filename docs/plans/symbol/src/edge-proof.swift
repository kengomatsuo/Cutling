// Proof that no layer is cut: draws every symbol through AppKit at the sizes it is used at (12 to 16 pt for the menu bar
// and the hint, 22 pt for the welcome row, 25 pt for a control) and at 400 pt, all at 2 pixels per point, monochrome
// and hierarchical, at every weight and scale, onto a canvas of exactly the image's size, and reports any render
// whose ink reaches the outermost row or column of pixels (ink there means the canvas cut it, or it would be cut).
//   swift edge-proof.swift <Assets.car> [verbose]
import AppKit
let car = CommandLine.arguments[1], verbose = CommandLine.arguments.count > 2
let bdir = NSTemporaryDirectory() + "CutlingEdge-\(getpid()).bundle"
try! FileManager.default.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
try! FileManager.default.copyItem(atPath: car, toPath: bdir + "/Contents/Resources/Assets.car")
try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.edge</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
let bundle = Bundle(path: bdir)!
let weights: [(String, NSFont.Weight)] = [("Ultralight", .ultraLight), ("Thin", .thin), ("Light", .light), ("Regular", .regular), ("Medium", .medium), ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black)]
let scales: [(String, NSImage.SymbolScale)] = [("S", .small), ("M", .medium), ("L", .large)]
var renders = 0, cut = 0, least = 1e9
for name in ["cutling", "cutling.fill", "cutling.badge.plus", "cutling.fill.badge.plus"] {
  let base = bundle.image(forResource: name)!
  for (pt, k) in [(12.0, 2), (13, 2), (14, 2), (15, 2), (16, 2), (22, 2), (25, 2), (400, 2)] { for (wn, w) in weights { for (sn, s) in scales { for mode in ["monochrome", "hierarchical"] {
    let size = NSImage.SymbolConfiguration(pointSize: pt, weight: w, scale: s)
    let img = base.withSymbolConfiguration(size.applying(mode == "monochrome" ? .preferringMonochrome() : .preferringHierarchical()))!
    let sz = img.size, W = Int(ceil(sz.width)) * k, H = Int(ceil(sz.height)) * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: ceil(sz.width), height: ceil(sz.height))
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    img.draw(in: NSRect(origin: .zero, size: sz)); NSGraphicsContext.restoreGraphicsState()
    var x0 = W, x1 = -1, y0 = H, y1 = -1
    for y in 0..<H { for x in 0..<W where rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3] > 8 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
    renders += 1
    let m = [x0, W - 1 - x1, y0, H - 1 - y1].map { Double($0) / Double(k) }      // clear points on the left, right, top, bottom
    least = min(least, m.min()! / pt * 100)
    if m.min()! <= 0 { cut += 1; print("CUT \(name) \(wn)-\(sn) \(Int(pt)) pt \(mode): image \(sz.width) x \(sz.height) pt, clear left \(m[0]) right \(m[1]) top \(m[2]) bottom \(m[3])") }
    else if verbose && wn == "Medium" && sn == "M" && mode == "hierarchical" { print("ok  \(name) \(wn)-\(sn) \(Int(pt)) pt: image \(sz.width) x \(sz.height) pt, clear left \(m[0]) right \(m[1]) top \(m[2]) bottom \(m[3])") }
  } } } }
}
print(String(format: "edges: %d renders, %d cut by the canvas; least clear margin %.1f units", renders, cut, least))
try? FileManager.default.removeItem(atPath: bdir)
