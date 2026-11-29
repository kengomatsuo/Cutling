// Dumps a symbol's alpha at 100 pt, 6 px per point, as raw bytes for measure-gap.mjs.
//   swift measure-gap.swift <dir> <symbol> ...
import AppKit
let weights: [(String, NSFont.Weight)] = [("Ultralight", .ultraLight), ("Thin", .thin), ("Light", .light), ("Regular", .regular), ("Medium", .medium), ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black)]
let K = 6
let dir = CommandLine.arguments[1]
for name in CommandLine.arguments.dropFirst(2) { for (wn, w) in weights {
  let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(.init(pointSize: 100, weight: w, scale: .medium))!
  let sz = img.size
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(sz.width) * K, pixelsHigh: Int(sz.height) * K, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = sz
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); img.draw(in: NSRect(origin: .zero, size: sz)); NSGraphicsContext.restoreGraphicsState()
  var a = [UInt8](repeating: 0, count: rep.pixelsWide * rep.pixelsHigh)
  for y in 0..<rep.pixelsHigh { for x in 0..<rep.pixelsWide { a[y * rep.pixelsWide + x] = rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3] } }
  try! Data(a).write(to: URL(fileURLWithPath: "\(dir)/\(name)_\(wn)_\(rep.pixelsWide)x\(rep.pixelsHigh).raw"))
} }
