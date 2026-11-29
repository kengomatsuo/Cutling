// sf0-capture-probe.swift: SF0 item 1 (and 6, 7). Takes one picture of the front window of the app whose bundle ID is given and reads its words
// with Vision, to learn whether a sandboxed, signed process can do it. Usage: capture-probe <bundle id> <window title part>
import Foundation
import ScreenCaptureKit
import Vision
import AppKit

@main struct Probe {
    static func main() async {
        _ = NSApplication.shared
        let bundle = CommandLine.arguments.dropFirst().first ?? "com.apple.TextEdit"
        let title = CommandLine.arguments.dropFirst(2).first ?? "sf0-test"
        let sandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
        print("sandboxed:", sandboxed, "preflight:", CGPreflightScreenCaptureAccess())
        let t0 = DispatchTime.now()
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
            print("windows listed:", content.windows.count, "in", ms(t0))
            guard let window = content.windows.filter({ $0.owningApplication?.bundleIdentifier == bundle && $0.windowLayer == 0 && ($0.title ?? "").contains(title) && $0.frame.width > 100 }).max(by: { $0.frame.width < $1.frame.width }) else {
                print("no window for", bundle); return
            }
            print("window:", window.title ?? "-", window.frame)
            let filter = SCContentFilter(desktopIndependentWindow: window)
            let config = SCStreamConfiguration()
            config.width = Int(window.frame.width * 2); config.height = Int(window.frame.height * 2)
            config.showsCursor = false
            let t1 = DispatchTime.now()
            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            print("captured \(image.width)x\(image.height) in", ms(t1))
            if ProcessInfo.processInfo.environment["PROBE_NOOCR"] != nil { print("pixels non-blank:", nonBlank(image)); return }
            let t2 = DispatchTime.now()
            var request = RecognizeTextRequest()
            request.recognitionLevel = .accurate
            let observations = try await request.perform(on: image)
            let lines = observations.compactMap { $0.topCandidates(1).first?.string }
            print("recognised \(lines.count) lines in", ms(t2))
            for line in lines.prefix(8) { print("  |", line) }
        } catch {
            print("ERROR:", error)
        }
    }
    /// Whether the picture holds more than one colour (a refused capture comes back blank).
    static func nonBlank(_ image: CGImage) -> Bool {
        guard let data = image.dataProvider?.data as Data? else { return false }
        let first = data.prefix(4)
        return data.indices.contains { data[$0] != first[first.startIndex + ($0 % 4)] }
    }
    static func ms(_ t: DispatchTime) -> String { String(format: "%.0f ms", Double(DispatchTime.now().uptimeNanoseconds - t.uptimeNanoseconds) / 1e6) }
}
