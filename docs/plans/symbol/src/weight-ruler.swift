// A ruler for measure-capture.swift: draws one Apple symbol at one point size in several weights, side by side, at 2x,
// so a glyph measured in a real capture can be matched to the weight that gives the same numbers.
//   swift weight-ruler.swift <symbol> <pointSize> <out.png>
import AppKit
let a = CommandLine.arguments, ps = Double(a[2])!
let ws: [NSFont.Weight] = [.light, .regular, .medium, .semibold, .bold]
let cell = 80.0, H = 60.0
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(cell) * ws.count * 2, pixelsHigh: Int(H) * 2, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: cell * Double(ws.count), height: H)
NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.white.setFill(); NSRect(x: 0, y: 0, width: cell * Double(ws.count), height: H).fill()
for (i, w) in ws.enumerated() {
  let img = NSImage(systemSymbolName: a[1], accessibilityDescription: nil)!.withSymbolConfiguration(.init(pointSize: ps, weight: w))!
  let s = img.size
  img.draw(in: NSRect(x: cell * Double(i) + (cell - s.width) / 2, y: (H - s.height) / 2, width: s.width, height: s.height))
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[3]))
