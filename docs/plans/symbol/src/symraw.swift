// Draws symbols through AppKit, Apple's or ours from a compiled catalog, and writes each one's alpha as raw bytes with
// one JSON line of facts, for fit.mjs to measure. "pal" also writes each hierarchical level on its own (palette
// colours red, green, blue: <id>.p.raw primary, <id>.s.raw secondary, <id>.t.raw tertiary), so a layer can be
// measured alone.
//   symraw <outdir> [Assets.car] < jobs      one job per line (fit.mjs compiles and runs it):
//     <id> <sys|car> <name> <pointSize> <weight> <S|M|L> <mono|hier|default|pal> <pixelsPerPoint>
import AppKit
let args = CommandLine.arguments
let out = args[1]
var bundle: Bundle? = nil
if args.count > 2 {
  let bdir = NSTemporaryDirectory() + "CutlingSymRaw-\(getpid()).bundle"
  try! FileManager.default.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
  try! FileManager.default.copyItem(atPath: args[2], toPath: bdir + "/Contents/Resources/Assets.car")
  try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.symraw\(getpid())</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
  bundle = Bundle(path: bdir)
  atexit { try? FileManager.default.removeItem(atPath: NSTemporaryDirectory() + "CutlingSymRaw-\(getpid()).bundle") }
}
let W: [String: NSFont.Weight] = ["ultralight": .ultraLight, "thin": .thin, "light": .light, "regular": .regular, "medium": .medium, "semibold": .semibold, "bold": .bold, "heavy": .heavy, "black": .black]
let S: [String: NSImage.SymbolScale] = ["S": .small, "M": .medium, "L": .large]
while let line = readLine() {
  let f = line.split(separator: " ").map(String.init); if f.count < 8 { continue }
  let (id, src, name, pt, wn, sn, mode, k) = (f[0], f[1], f[2], Double(f[3])!, f[4].lowercased(), f[5], f[6], Int(f[7])!)
  guard let base = src == "sys" ? NSImage(systemSymbolName: name, accessibilityDescription: nil) : bundle?.image(forResource: name) else { print("{\"id\":\"\(id)\",\"missing\":true}"); continue }
  var cfg = NSImage.SymbolConfiguration(pointSize: pt, weight: W[wn]!, scale: S[sn]!)
  if mode == "mono" { cfg = cfg.applying(.preferringMonochrome()) } else if mode == "hier" { cfg = cfg.applying(.preferringHierarchical()) }
  else if mode == "pal" { cfg = cfg.applying(.init(paletteColors: [NSColor(deviceRed: 1, green: 0, blue: 0, alpha: 1), NSColor(deviceRed: 0, green: 1, blue: 0, alpha: 1), NSColor(deviceRed: 0, green: 0, blue: 1, alpha: 1)])) }
  guard let img = base.withSymbolConfiguration(cfg) else { print("{\"id\":\"\(id)\",\"missing\":true}"); continue }
  let sz = img.size, pw = Int(ceil(sz.width)) * k, ph = Int(ceil(sz.height)) * k
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pw, pixelsHigh: ph, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: ceil(sz.width), height: ceil(sz.height))
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(origin: .zero, size: sz))
  NSGraphicsContext.restoreGraphicsState()
  var a = [UInt8](repeating: 0, count: pw * ph)
  for y in 0..<ph { for x in 0..<pw { a[y * pw + x] = rep.bitmapData![y * rep.bytesPerRow + x * 4 + 3] } }
  try! Data(a).write(to: URL(fileURLWithPath: "\(out)/\(id).raw"))
  if mode == "pal" { for (ci, cn) in ["p", "s", "t"].enumerated() { var c = [UInt8](repeating: 0, count: pw * ph)
    for y in 0..<ph { for x in 0..<pw { c[y * pw + x] = rep.bitmapData![y * rep.bytesPerRow + x * 4 + ci] } }
    try! Data(c).write(to: URL(fileURLWithPath: "\(out)/\(id).\(cn).raw")) } }
  let ar = img.alignmentRect
  print("{\"id\":\"\(id)\",\"name\":\"\(name)\",\"pt\":\(pt),\"weight\":\"\(wn)\",\"scale\":\"\(sn)\",\"mode\":\"\(mode)\",\"k\":\(k),\"w\":\(pw),\"h\":\(ph),\"imgW\":\(sz.width),\"imgH\":\(sz.height),\"alignX\":\(ar.origin.x),\"alignY\":\(ar.origin.y),\"alignW\":\(ar.size.width),\"alignH\":\(ar.size.height),\"template\":\(img.isTemplate)}")
}
