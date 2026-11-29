// A ruler for measure-layers.swift: one Apple symbol (or one of ours from a compiled catalog) at a point size, white on
// a dark ground at 2x, drawn monochrome, hierarchical, and as SwiftUI/AppKit draw it by default.
//   swift layer-ruler.swift <symbol> <pointSize> <weight> <out.png> [Assets.car]
import AppKit
let a = CommandLine.arguments, ps = Double(a[2])!
let W: [String: NSFont.Weight] = ["regular": .regular, "medium": .medium, "semibold": .semibold]
var base: NSImage
if a.count > 5 {
  let bdir = NSTemporaryDirectory() + "CutlingRuler-\(getpid()).bundle"
  try! FileManager.default.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
  try! FileManager.default.copyItem(atPath: a[5], toPath: bdir + "/Contents/Resources/Assets.car")
  try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.ruler</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
  base = Bundle(path: bdir)!.image(forResource: a[1])!
} else { base = NSImage(systemSymbolName: a[1], accessibilityDescription: nil)! }
let size = NSImage.SymbolConfiguration(pointSize: ps, weight: W[a[3]]!)
let modes: [NSImage.SymbolConfiguration] = [size.applying(.preferringMonochrome()), size.applying(.init(hierarchicalColor: .white)), size]
let cell = 60.0, H = 40.0
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(cell) * modes.count * 2, pixelsHigh: Int(H) * 2, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: cell * Double(modes.count), height: H)
NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.black.setFill(); NSRect(x: 0, y: 0, width: cell * Double(modes.count), height: H).fill()
for (i, m) in modes.enumerated() {
  let img = base.withSymbolConfiguration(m)!; let s = img.size
  let r = NSRect(x: cell * Double(i) + (cell - s.width) / 2, y: (H - s.height) / 2, width: s.width, height: s.height)
  if i == 1 { img.draw(in: r) } else { let t = NSImage(size: s, flipped: false) { rr in img.draw(in: rr); NSColor.white.set(); rr.fill(using: .sourceIn); return true }; t.draw(in: r) }
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[4]))
