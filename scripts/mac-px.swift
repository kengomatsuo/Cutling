// Pixel runs along one line of a window capture (2 px per point): where the colour changes, in points.
//   mac-px h <image> <y pt>      a horizontal line; prints "x0-x1 #rrggbb"
//   mac-px v <image> <x pt>      a vertical line
// A run ends where the next pixel differs by more than 6 in any channel from the run's first. Build: swiftc -O scripts/mac-px.swift -o /tmp/mac-px
import AppKit
let a = CommandLine.arguments
let minLen = a.count == 5 ? Double(a[4])! : 0.0
guard a.count >= 4, let rep = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: a[2]))) else { print("usage"); exit(2) }
let scale = Double(rep.pixelsWide) / Double(rep.size.width > 0 ? rep.size.width : Double(rep.pixelsWide) / 2)
let s = 2.0
let at = Int(Double(a[3])! * s)
let n = a[1] == "h" ? rep.pixelsWide : rep.pixelsHigh
func px(_ i: Int) -> (Int, Int, Int, Int) {
    let c = (a[1] == "h" ? rep.colorAt(x: i, y: at) : rep.colorAt(x: at, y: i))?.usingColorSpace(.sRGB) ?? .black
    return (Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255), Int(c.alphaComponent * 255))
}
var start = 0, first = px(0)
var runs: [(Double, Double, String)] = []
for i in 1...n {
    let p = i < n ? px(i) : (-999, 0, 0, 0)
    if abs(p.0 - first.0) > 6 || abs(p.1 - first.1) > 6 || abs(p.2 - first.2) > 6 || abs(p.3 - first.3) > 6 {
        runs.append((Double(start) / s, Double(i) / s, String(format: "#%02x%02x%02x", first.0, first.1, first.2)))
        start = i; first = p
    }
}
// Runs shorter than minLen (text, anti-aliasing) are dropped; neighbours of the same colour are joined.
var out: [(Double, Double, String)] = []
for r in runs where r.1 - r.0 >= minLen {
    if let last = out.last, last.2 == r.2 { out[out.count - 1].1 = r.1 } else { out.append(r) }
}
for r in out { print("\(r.0)-\(r.1) \(r.2)") }
_ = scale
