// Measures Apple's own symbols at 100 pt (the template's design size) on this Mac: ink box and stroke per weight and scale.
//   swift measure.swift > apple-metrics.json
import AppKit
let weights: [(String, NSFont.Weight)] = [("Ultralight", .ultraLight), ("Thin", .thin), ("Light", .light), ("Regular", .regular), ("Medium", .medium), ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black)]
let scales: [(String, NSImage.SymbolScale)] = [("S", .small), ("M", .medium), ("L", .large)]
let K = 8  // pixels per point
func raster(_ name: String, _ w: NSFont.Weight, _ s: NSImage.SymbolScale) -> (NSBitmapImageRep, NSSize, NSRect)? {
  guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil),
        let img = base.withSymbolConfiguration(.init(pointSize: 100, weight: w, scale: s)) else { return nil }
  let sz = img.size
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(sz.width) * K, pixelsHigh: Int(sz.height) * K, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = sz
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(origin: .zero, size: sz))
  NSGraphicsContext.restoreGraphicsState()
  return (rep, sz, img.alignmentRect)
}
func alpha(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) -> Int { Int(rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3]) }
var rows: [String] = []
for name in ["circle", "square", "rectangle.portrait", "square.on.square", "doc.on.doc", "doc.on.clipboard", "tag", "swatchpalette", "rectangle.stack", "circle.fill"] {
  for (wn, w) in weights { for (sn, s) in scales {
    guard let (rep, sz, ar) = raster(name, w, s) else { continue }
    let W = rep.pixelsWide, H = rep.pixelsHigh
    var x0 = W, x1 = -1, y0 = H, y1 = -1
    for y in 0..<H { for x in 0..<W where alpha(rep, x, y) > 127 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
    // stroke: first ink run on the row through the ink box's middle
    let my = (y0 + y1) / 2; var run = 0; var x = x0
    while x <= x1 && alpha(rep, x, my) > 127 { run += 1; x += 1 }
    let k = Double(K)
    rows.append(String(format: "{\"name\":\"%@\",\"weight\":\"%@\",\"scale\":\"%@\",\"imgW\":%.2f,\"imgH\":%.2f,\"inkX\":%.2f,\"inkTop\":%.2f,\"inkW\":%.2f,\"inkH\":%.2f,\"stroke\":%.2f,\"alignY\":%.2f,\"alignH\":%.2f}", name, wn, sn, sz.width, sz.height, Double(x0) / k, Double(y0) / k, Double(x1 - x0 + 1) / k, Double(y1 - y0 + 1) / k, Double(run) / k, ar.origin.y, ar.size.height))
  } }
}
print("[\n" + rows.joined(separator: ",\n") + "\n]")
