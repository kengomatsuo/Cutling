// vn-ocr-fallback.swift: the older Vision API (VNRecognizeTextRequest, macOS 10.15 / iOS 13) on the same window image, for the fallback path below macOS 15 / iOS 18.
import Foundation
import Vision
import ImageIO
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let src = CGImageSourceCreateWithURL(url as CFURL, nil)!
let image = CGImageSourceCreateImageAtIndex(src, 0, nil)!
for run in 1...2 {
    let t0 = DispatchTime.now()
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate
    req.usesLanguageCorrection = true
    if #available(macOS 13.0, *) { req.automaticallyDetectsLanguage = true }
    try VNImageRequestHandler(cgImage: image).perform([req])
    let lines = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    print(String(format: "run %d VNRecognizeTextRequest accurate: %d lines, %.0f ms", run, lines.count, Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6))
    if run == 2, let i = lines.firstIndex(where: { $0.hasPrefix("Budi Santoso") }) { for l in lines[i...] where !l.hasPrefix("Reply to") { print("  | \(l)") } }
}
