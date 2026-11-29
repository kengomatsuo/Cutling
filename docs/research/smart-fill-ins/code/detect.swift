// detect.swift: what each local detector finds in a text. Usage: detect <file|-> [--no-model]
// Detectors: NSDataDetector (macOS 10.7 / iOS 4), DataDetector (Swift, 26), NLTagger names (NaturalLanguage), a regex for order numbers,
// and FoundationModels with @Generable (26). Reads the text, prints what each found and how long it took.
import Foundation
import NaturalLanguage
import DataDetection
import FoundationModels

let args = CommandLine.arguments
let path = args.count > 1 ? args[1] : "-"
let text = path == "-" ? (String(data: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? "") : (try! String(contentsOfFile: path, encoding: .utf8))
let useModel = !args.contains("--no-model")
func ms(_ t0: DispatchTime) -> String { String(format: "%.1f ms", Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6) }
print("TEXT (\(text.count) chars): \(text.prefix(70).replacingOccurrences(of: "\n", with: " "))...")

// 1. NSDataDetector
do {
    let t0 = DispatchTime.now()
    let types: NSTextCheckingResult.CheckingType = [.date, .address, .link, .phoneNumber, .transitInformation]
    let det = try NSDataDetector(types: types.rawValue)
    let ns = text as NSString
    var out: [String] = []
    for m in det.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length)) {
        let s = ns.substring(with: m.range)
        switch m.resultType {
        case .date: out.append("date[\(s)]")
        case .address: out.append("address[\(s)]")
        case .link: out.append("link[\(s)]")
        case .phoneNumber: out.append("phone[\(s)]")
        case .transitInformation: out.append("transit[\(s)]")
        default: out.append("other[\(s)]")
        }
    }
    print("NSDataDetector (\(ms(t0))): \(out.joined(separator: " | "))")
}

// 2. DataDetector (Swift, iOS/macOS 26)
if #available(macOS 26.0, iOS 26.0, *) {
    let t0 = DispatchTime.now()
    var out: [String] = []
    for await m in text.dataDetectorMatches(.all) {
        let r = m.range.map { String(text[$0]) } ?? "?"
        switch m.details {
        case .emailAddress(let e): out.append("email[\(e.emailAddress)]")
        case .phoneNumber(let p): out.append("phone[\(p.phoneNumber)]")
        case .postalAddress(let a): out.append("address[\(a.fullAddress)|street=\(a.street ?? "-")|city=\(a.city ?? "-")|zip=\(a.postalCode ?? "-")]")
        case .calendarEvent(let c): out.append("event[\(r) -> \(c.startDate.map { ISO8601DateFormatter().string(from: $0) } ?? "nil")]")
        case .moneyAmount(let a): out.append("money[\(a.currency.identifier) \(a.amount)]")
        case .shipmentTrackingNumber(let s): out.append("tracking[\(s.carrier) \(s.trackingNumber)]")
        case .link(let l): out.append("link[\(l.url)]")
        case .flightNumber(let f): out.append("flight[\(f.airlineCode)\(f.flightNumber)]")
        default: out.append("other[\(r)]")
        }
    }
    print("DataDetector 26 (\(ms(t0))): \(out.joined(separator: " | "))")
}

// 3. NLTagger personal names
do {
    let t0 = DispatchTime.now()
    let lang = NLLanguageRecognizer.dominantLanguage(for: text)
    let tagger = NLTagger(tagSchemes: [.nameType])
    tagger.string = text
    if let lang { tagger.setLanguage(lang, range: text.startIndex..<text.endIndex) }
    var out: [String] = []
    tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType, options: [.omitWhitespace, .omitPunctuation, .joinNames]) { tag, range in
        if let tag, [.personalName, .organizationName, .placeName].contains(tag) { out.append("\(tag.rawValue.replacingOccurrences(of: "Name", with: ""))[\(text[range])]") }
        return true
    }
    print("NLTagger nameType, language=\(lang?.rawValue ?? "?") (\(ms(t0))): \(out.joined(separator: " | "))")
}

// 4. Order numbers by rule: a token with letters, digits and a dash, or # followed by an id
do {
    let t0 = DispatchTime.now()
    let pattern = #"(?:#\s?[A-Za-z0-9][A-Za-z0-9-]{3,})|(?:\b[A-Z]{1,5}-\d[A-Za-z0-9-]{2,}\b)"#
    let re = try! NSRegularExpression(pattern: pattern)
    let ns = text as NSString
    let out = re.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { ns.substring(with: $0.range) }
    print("regex order numbers (\(ms(t0))): \(out.joined(separator: " | "))")
}

// 5. Foundation Models, guided generation
@Generable struct Extracted {
    @Guide(description: "Names of people mentioned, as written, without honorifics")
    var personNames: [String]
    @Guide(description: "Company or organisation names")
    var organizations: [String]
    @Guide(description: "Order, invoice or purchase-order numbers, not tracking numbers")
    var orderNumbers: [String]
    @Guide(description: "Parcel tracking numbers")
    var trackingNumbers: [String]
    @Guide(description: "Phone numbers exactly as written")
    var phones: [String]
    @Guide(description: "Email addresses exactly as written")
    var emails: [String]
    @Guide(description: "Street or postal addresses exactly as written")
    var addresses: [String]
    @Guide(description: "Money amounts as written, with currency")
    var amounts: [String]
    @Guide(description: "Dates and times as written in the text, not converted")
    var dates: [String]
}
if useModel, #available(macOS 26.0, iOS 26.0, *) {
    guard case .available = SystemLanguageModel.default.availability else { print("FoundationModels: unavailable"); exit(0) }
    for pass in 1...2 {
        let t0 = DispatchTime.now()
        do {
            let session = LanguageModelSession(instructions: "Copy data out of a message exactly as written. Leave a list empty when the message has none of that kind. Do not invent or convert anything.")
            let r = try await session.respond(to: text, generating: Extracted.self).content
            let line = [("names", r.personNames), ("orgs", r.organizations), ("orders", r.orderNumbers), ("tracking", r.trackingNumbers), ("phones", r.phones), ("emails", r.emails), ("addresses", r.addresses), ("amounts", r.amounts), ("dates", r.dates)]
                .map { "\($0.0)=\($0.1)" }.joined(separator: " ; ")
            print("FoundationModels pass \(pass) (\(ms(t0))): \(line)")
        } catch { print("FoundationModels pass \(pass) error: \(error)") }
    }
}
