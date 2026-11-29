// Puts status items in this Mac's real menu bar for a moment, each drawing one symbol as AppKit's own status bar
// button draws it, captures the bar at the screen's own pixels and removes them. This is the picture of a symbol in
// the real bar without building the app: the same NSStatusItem, image and symbol configuration MenuBarPopover.swift uses.
//   bar-live <Assets.car | -> <out.png> <x pt> <width pt> item ...      (bar-shoot.mjs compiles and runs it)
//     item = car|sys:<name>:<pointSize or 0 for no configuration>:<weight>:<hier|mono|plain>
// Prints one line per item with its frame in the capture, in points from the capture's left edge.
import AppKit
let a = CommandLine.arguments
let car = a[1], out = a[2], capX = Double(a[3])!, capW = Double(a[4])!, specs = Array(a.dropFirst(5))
var bundle: Bundle? = nil
if car != "-" {
  let bdir = NSTemporaryDirectory() + "CutlingBarLive-\(getpid()).bundle"
  try! FileManager.default.createDirectory(atPath: bdir + "/Contents/Resources", withIntermediateDirectories: true)
  try! FileManager.default.copyItem(atPath: car, toPath: bdir + "/Contents/Resources/Assets.car")
  try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>proof.cutling.barlive\(getpid())</string></dict></plist>".write(toFile: bdir + "/Contents/Info.plist", atomically: true, encoding: .utf8)
  bundle = Bundle(path: bdir)
}
let W: [String: NSFont.Weight] = ["regular": .regular, "medium": .medium, "semibold": .semibold, "bold": .bold]
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
var items: [NSStatusItem] = []
for s in specs {
  let f = s.split(separator: ":").map(String.init)
  guard var img = f[0] == "sys" ? NSImage(systemSymbolName: f[1], accessibilityDescription: nil) : bundle?.image(forResource: f[1]) else { print("missing \(s)"); continue }
  if let pt = Double(f[2]), pt > 0 {
    var cfg = NSImage.SymbolConfiguration(pointSize: pt, weight: W[f[3]] ?? .medium)
    if f[4] == "hier" { cfg = cfg.applying(.preferringHierarchical()) } else if f[4] == "mono" { cfg = cfg.applying(.preferringMonochrome()) }
    img = img.withSymbolConfiguration(cfg)!
  }
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  item.button?.image = img
  items.append(item)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
  let screen = NSScreen.main!.frame
  for (i, item) in items.enumerated() { if let w = item.button?.window { let fr = w.frame
    print(String(format: "item %d %@ x %.1f w %.1f h %.1f image %.1f x %.1f", i, specs[i], fr.origin.x - capX, fr.size.width, fr.size.height, item.button!.image!.size.width, item.button!.image!.size.height)) } }
  let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
  p.arguments = ["-x", "-R", "\(capX),0,\(capW),\(screen.height - NSScreen.main!.visibleFrame.maxY)", out]
  try! p.run(); p.waitUntilExit()
  for item in items { NSStatusBar.system.removeStatusItem(item) }
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { exit(0) }
}
app.run()
