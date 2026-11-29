// ocr-capture.swift: capture one window with ScreenCaptureKit and read it with Vision, then print what each reader returned.
// Usage: ocr-capture <bundle-id> <window title substring> [out.png]
// Readers: RecognizeTextRequest (Vision, macOS 15 / iOS 18, accurate level) and RecognizeDocumentsRequest (macOS 26 / iOS 26, with its own detectedData).
// Capture API: SCScreenshotManager.captureImage(contentFilter:configuration:) (macOS 14). Needs the Screen Recording permission for other apps' windows.
import AppKit
import ScreenCaptureKit
import Vision
import DataDetection

func ms(_ t0: DispatchTime) -> String { String(format: "%.0f ms", Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6) }
let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: ocr-capture <bundle-id> <title substring> [out.png]"); exit(1) }

_ = NSApplication.shared  // a command-line tool must connect to the window server before ScreenCaptureKit captures
let t0 = DispatchTime.now()
let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
guard let window = content.windows.first(where: { $0.owningApplication?.bundleIdentifier == args[1] && ($0.title ?? "").localizedCaseInsensitiveContains(args[2]) }) else {
    print("no window for \(args[1]) titled \(args[2]); on-screen windows of that app: \(content.windows.filter { $0.owningApplication?.bundleIdentifier == args[1] }.count)"); exit(1)
}
print("window found (\(ms(t0))): \(Int(window.frame.width))x\(Int(window.frame.height)) pt")
let filter = SCContentFilter(desktopIndependentWindow: window)
let config = SCStreamConfiguration()
let scale = Int(filter.pointPixelScale)
config.width = Int(window.frame.width) * scale
config.height = Int(window.frame.height) * scale
config.showsCursor = false
let t1 = DispatchTime.now()
// The header's completion handler is not imported as async, so it is wrapped by hand.
let image: CGImage = try await withCheckedThrowingContinuation { cont in
    SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) { img, err in
        if let img { cont.resume(returning: img) } else { cont.resume(throwing: err ?? NSError(domain: "capture", code: 1)) }
    }
}
print("captured \(image.width)x\(image.height) px (\(ms(t1)))")
if args.count > 3, let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[3]) as CFURL, "public.png" as CFString, 1, nil) {
    CGImageDestinationAddImage(dest, image, nil); CGImageDestinationFinalize(dest)
}

// Reader 1: RecognizeTextRequest, accurate, automatic language
do {
    let t = DispatchTime.now()
    var req = RecognizeTextRequest()
    req.recognitionLevel = .accurate
    req.automaticallyDetectsLanguage = true
    req.usesLanguageCorrection = true
    let obs = try await req.perform(on: image)
    let lines = obs.compactMap { $0.topCandidates(1).first?.string }
    print("RecognizeTextRequest accurate (\(ms(t))): \(lines.count) lines")
    for l in lines { print("  | \(l)") }
}
// Reader 2: RecognizeDocumentsRequest with its own data detection
if #available(macOS 26.0, *) {
    let t = DispatchTime.now()
    var req = RecognizeDocumentsRequest()
    req.textRecognitionOptions.automaticallyDetectLanguage = true
    let obs = try await req.perform(on: image)
    print("RecognizeDocumentsRequest (\(ms(t))): \(obs.count) observation(s)")
    for o in obs {
        let doc = o.document
        print("  paragraphs=\(doc.paragraphs.count) tables=\(doc.tables.count) lists=\(doc.lists.count)")
        for (i, p) in doc.paragraphs.enumerated() {
            print("  paragraph \(i): \(p.transcript.prefix(110).replacingOccurrences(of: "\n", with: " ⏎ "))")
            for m in p.detectedData {
                switch m.match.details {
                case .emailAddress(let e): print("    detected email: \(e.emailAddress)")
                case .phoneNumber(let ph): print("    detected phone: \(ph.phoneNumber)")
                case .postalAddress(let a): print("    detected address: \(a.fullAddress)")
                case .calendarEvent(let c): print("    detected date: \(c.startDate.map { ISO8601DateFormatter().string(from: $0) } ?? "nil")")
                case .moneyAmount(let a): print("    detected money: \(a.currency.identifier) \(a.amount)")
                case .shipmentTrackingNumber(let s): print("    detected tracking: \(s.carrier) \(s.trackingNumber)")
                case .link(let l): print("    detected link: \(l.url)")
                default: print("    detected other")
                }
            }
        }
    }
}
