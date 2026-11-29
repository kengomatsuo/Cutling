import AppKit
import Vision
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// What each route really does in each language Cutling ships: dates (the finder with the language's own written date), phone numbers
// (international form inside the language's own "Phone Number" label), OCR (the language's own sentence drawn and read back by
// Vision with the languages the app asks for) and the Apple model's locale support. Every figure is from this run.
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Cutling").standardized
let folders = try! FileManager.default.contentsOfDirectory(atPath: root.path).filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }.sorted()
func strings(_ folder: String) -> [String: String] {
    guard let text = try? String(contentsOf: root.appendingPathComponent("\(folder).lproj/Localizable.strings"), encoding: .utf8) else { return [:] }
    var out: [String: String] = [:]
    let regex = try! NSRegularExpression(pattern: #"^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";"#, options: .anchorsMatchLines)
    for m in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
        out[String(text[Range(m.range(at: 1), in: text)!])] = String(text[Range(m.range(at: 2), in: text)!]).replacingOccurrences(of: "\\\"", with: "\"")
    }
    return out
}
func similarity(_ a: String, _ b: String) -> Double {
    func norm(_ s: String) -> [Character] { Array(s.lowercased().filter { $0.isLetter || $0.isNumber }) }
    let x = norm(a), y = norm(b)
    guard !x.isEmpty, !y.isEmpty else { return 0 }
    var prev = [Int](repeating: 0, count: y.count + 1)
    for i in 1...x.count {
        var cur = [Int](repeating: 0, count: y.count + 1)
        for j in 1...y.count { cur[j] = x[i - 1] == y[j - 1] ? prev[j - 1] + 1 : max(prev[j], cur[j - 1]) }
        prev = cur
    }
    return Double(prev[y.count]) / Double(max(x.count, y.count))
}
func render(_ text: String) -> CGImage? {
    let font = NSFont.systemFont(ofSize: 44)
    let attributed = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.black])
    let size = attributed.boundingRect(with: NSSize(width: 1800, height: 400), options: [.usesLineFragmentOrigin]).size
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) + 80, pixelsHigh: Int(size.height) + 60, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill(); NSRect(x: 0, y: 0, width: rep.pixelsWide, height: rep.pixelsHigh).fill()
    attributed.draw(with: NSRect(x: 40, y: 30, width: size.width + 4, height: size.height), options: [.usesLineFragmentOrigin])
    NSGraphicsContext.restoreGraphicsState()
    return rep.cgImage
}
var request0 = RecognizeTextRequest()
let supported = request0.supportedRecognitionLanguages.map(\.maximalIdentifier)
print("OCR languages the recogniser supports: \(supported.count)")
var gregorian = Calendar(identifier: .gregorian); gregorian.timeZone = TimeZone(identifier: "Asia/Jakarta")!
let target = Date(timeIntervalSince1970: 1_796_342_400 + 4 * 3600) // 4 Dec 2026, Jakarta
if only == nil { print("lang | date | phone | OCR (score, languages tried first) | model") }
var totals = (date: 0, phone: 0, ocr: 0, model: 0)
let only = ProcessInfo.processInfo.environment["LANG_ONLY"]
for folder in folders where only == nil || only == folder {
    let locale = Locale(identifier: folder.replacingOccurrences(of: "-", with: "_"))
    let table = strings(folder)
    // dates
    let formatter = DateFormatter(); formatter.locale = locale; formatter.dateStyle = .long; formatter.timeZone = gregorian.timeZone
    let written = formatter.string(from: target)
    let dates = await FillInFinder.find(in: "\(table["Order Number"] ?? "Order") A-20481. \(written).", route: .text, now: target, locale: locale, timeZone: gregorian.timeZone)
    let dateOK = dates.contains { $0.kind == .date && ($0.date.map { gregorian.isDate($0, inSameDayAs: target) } ?? false) }
    // phone
    let phones = await FillInFinder.find(in: "\(table["Phone Number"] ?? "Phone"): +62 812-3456-7890", route: .text, now: target, locale: locale, timeZone: gregorian.timeZone)
    let phoneOK = phones.contains { $0.kind == .phone }
    // OCR
    let sentence = table["Nothing here fits a blank"] ?? "Nothing here fits a blank"
    var ocr = "-"
    var ocrOK = false
    if ProcessInfo.processInfo.environment["SKIP_OCR"] == nil, let image = render(sentence) {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = FillInFinder.readingLanguages(supported: supported, preferred: [folder]).map { Locale.Language(identifier: $0) }
        let read = (try? await request.perform(on: image).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")) ?? ""
        let score = similarity(sentence, read)
        ocrOK = score >= 0.8
        ocr = String(format: "%.2f first=%@", score, request.recognitionLanguages.first?.maximalIdentifier ?? "?")
    }
    // model
    var model = false
    #if canImport(FoundationModels)
    if #available(macOS 26.0, *) {
        let m = SystemLanguageModel.default
        if case .available = m.availability { model = m.supportsLocale(locale) }
    }
    #endif
    if dateOK { totals.date += 1 }; if phoneOK { totals.phone += 1 }; if ocrOK { totals.ocr += 1 }; if model { totals.model += 1 }
    print("\(folder) | \(dateOK ? "ok" : "NO") | \(phoneOK ? "ok" : "NO") | \(ocrOK ? "ok" : "NO") \(ocr) | \(model ? "yes" : "no")")
}
if only == nil { print("of \(folders.count): dates \(totals.date), phones \(totals.phone), OCR \(totals.ocr), model \(totals.model)") }
