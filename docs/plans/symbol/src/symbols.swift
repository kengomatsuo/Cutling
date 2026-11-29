// Renders Apple's symbols as black-on-clear PNGs at 400 pt for the mock pages (used as CSS masks and reference tiles).
//   swift symbols.swift sym name[:weight] ...
import AppKit
let args = CommandLine.arguments
let out = args[1]
let W: [String: NSFont.Weight] = ["ultralight": .ultraLight, "thin": .thin, "light": .light, "regular": .regular, "medium": .medium, "semibold": .semibold, "bold": .bold, "heavy": .heavy, "black": .black]
for name in args.dropFirst(2) {
  let parts = name.split(separator: ":"); let sym = String(parts[0])
  let wn = parts.count > 1 ? String(parts[1]) : "regular"
  guard let base = NSImage(systemSymbolName: sym, accessibilityDescription: nil),
        let img = base.withSymbolConfiguration(.init(pointSize: 400, weight: W[wn] ?? .regular)) else { print("missing \(sym)"); continue }
  let s = img.size
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(s.width), pixelsHigh: Int(s.height), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(origin: .zero, size: s))
  NSColor.black.set(); NSRect(origin: .zero, size: s).fill(using: .sourceIn)
  NSGraphicsContext.restoreGraphicsState()
  let file = wn == "regular" ? sym : "\(sym)@\(wn)"
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(file).png"))
  print(file, Int(s.width), Int(s.height), img.alignmentRect.origin.y)
}
