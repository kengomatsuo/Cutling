//
//  PictureReader.swift
//  Cutling
//
//  A picture in, what it holds out: whether it is a screenshot, a document, a card, a code or a photo; each value
//  (address, phone, email, link, order and tracking number, amount, date, a code's payload) with the box where it was
//  read; the chat's name from the band under the status bar; all its words; and which of Image, Text or Fill the share
//  sheet opens on. Read on the device with Vision, the finder's rules and Apple's data detectors. Pure: nothing stored,
//  nothing sent. One function holds the rule and every screen calls it.
//  Full account: docs/plans/iphone-context/README.md (IC1)
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import CoreGraphics
import Foundation
import ImageIO
import Vision
import os

/// What a value read from a picture is, as a row and as the text cutling it becomes.
nonisolated enum PictureValueKind: String, Sendable, CaseIterable {
    case selectedText, address, phone, email, link, name, order, tracking, amount, date, wifi, code, allText

    var title: String {
        switch self {
        case .selectedText: String(localized: "Selected Text")
        case .address: String(localized: "Address")
        case .phone: String(localized: "Phone Number")
        case .email: String(localized: "Email")
        case .link: String(localized: "URL")
        case .name: String(localized: "Name")
        case .order: String(localized: "Order Number")
        case .tracking: String(localized: "Tracking Number")
        case .amount: String(localized: "Amount")
        case .date: String(localized: "Date")
        case .wifi: String(localized: "Wi-Fi Password")
        case .code: String(localized: "QR Code")
        case .allText: String(localized: "All Text")
        }
    }

    var icon: String {
        switch self {
        case .selectedText: "character.textbox"
        case .address: "mappin.and.ellipse"
        case .phone: "phone.fill"
        case .email: "envelope.fill"
        case .link: "link"
        case .name: "person.fill"
        case .order: "number"
        case .tracking: "shippingbox.fill"
        case .amount: "banknote.fill"
        case .date: "calendar"
        case .wifi: "wifi"
        case .code: "qrcode"
        case .allText: "text.alignleft"
        }
    }

    /// The kinds the keyboard already suggests by field: the first of these found is the one ticked.
    static let byField: [PictureValueKind] = [.address, .phone, .email, .link, .name]
}

nonisolated struct PictureValue: Identifiable, Equatable, Sendable {
    var id = UUID()
    var kind: PictureValueKind
    var value: String
    /// Where it was read, in the picture's unit square with the origin at the top left; empty when it has no place (All Text).
    var boxes: [CGRect] = []
    /// Read in a script the person's languages do not include, or at half confidence: listed, never ticked.
    var unsure = false
    /// What the row and the cutling are called when the kind alone says too little: "Wi-Fi · Sari Bakery", or a link's
    /// page title once it arrives.
    var label: String? = nil
}

nonisolated struct PictureReading: Sendable {
    enum Kind: String, Sendable { case screenshot, document, card, code, photo }
    enum Segment: String, Sendable { case image, text, fill }

    var kind: Kind = .photo
    var values: [PictureValue] = []
    /// Every line read, top to bottom, the status bar left out.
    var allText = ""
    var lineCount = 0
    /// The share of the picture the words cover.
    var textArea: CGFloat = 0
    /// The share of the picture the largest code covers.
    var codeArea: CGFloat = 0
    /// The person or group the chat is with, read from the band under the status bar; nil for a phone number, two names, a
    /// name read at half confidence or in a script the person's languages do not include.
    var chatName: (first: String, full: String)?
    /// Most of the words are in a script the person reads.
    var readable = false
    /// Where a card's edges are, when it is a card.
    var cardBox: CGRect?
    var size: CGSize = .zero
    /// A code's own name for what it is (a QRIS payment code's merchant): the picture's name under Image.
    var codeName: String?

    /// The values as the fill-in finder's candidates: read from a picture, so offered and filled only where a picture may fill.
    var candidates: [FillInCandidate] {
        var out: [FillInCandidate] = []
        if let name = chatName {
            out.append(FillInCandidate(kind: .name, value: name.full, quote: "", route: .picture))
            if name.first != name.full { out.append(FillInCandidate(kind: .name, value: name.first, quote: "", route: .picture)) }
        }
        for value in values where !value.unsure || [.phone, .email, .order].contains(value.kind) {
            let kind: FillInValueKind? = switch value.kind {
            case .address: .address
            case .phone: .phone
            case .email: .email
            case .order: .order
            case .amount: .amount
            case .date: .date
            default: nil
            }
            guard let kind, !out.contains(where: { $0.kind == kind && $0.value == value.value }) else { continue }
            out.append(FillInCandidate(kind: kind, value: value.value, quote: "", rank: 0, route: .picture, date: value.kind == .date ? date[value.value] : nil))
        }
        return out
    }

    /// The day each date value means, by its written form.
    var date: [String: Date] = [:]

    /// Something to offer under Text: a value, or words in a script the reader reads.
    var hasText: Bool { !values.isEmpty || (readable && !allText.isEmpty) }

    /// Where the sheet opens (spec.json `rule`, lines 2 to 6; line 1, several pictures, is the sheet's own list).
    /// `fillFits` says whether the values fill a cutling with blanks, which only the sheet knows.
    func opening(fillFits: Bool) -> Segment {
        let codeLines = lineCount
        if codeArea >= PictureReader.codeArea && codeLines < PictureReader.codeOtherLines { return .image }
        if kind == .screenshot, chatName != nil, fillFits { return .fill }
        let wordy = [.screenshot, .document, .card].contains(kind) || textArea >= PictureReader.textAreaShare
        // Words in a script the reader cannot read: the picture is kept; Text still offers the numbers it read.
        guard readable else { return .image }
        if values.contains(where: { $0.kind != .code && !$0.unsure }), wordy { return .text }
        if [.screenshot, .document].contains(kind), lineCount >= PictureReader.proseLines, readable { return .text }
        return .image
    }

    /// The values ticked when Text opens: the first of a kind the keyboard suggests by field, else the first other value;
    /// a card's phone, email and address; All Text alone for prose; nothing already saved.
    func ticked(saved: (String) -> Bool) -> Set<UUID> {
        let open = values.filter { !$0.unsure && !saved($0.value) && $0.kind != .allText }
        if kind == .card {
            let contact = open.filter { [.phone, .email, .address].contains($0.kind) }
            if !contact.isEmpty { return Set(contact.map(\.id)) }
        }
        if let first = open.first(where: { PictureValueKind.byField.contains($0.kind) }) ?? open.first(where: { $0.kind != .code }) ?? open.first {
            return [first.id]
        }
        if readable, let all = values.first(where: { $0.kind == .allText }), !saved(all.value) { return [all.id] }
        return []
    }
}

nonisolated enum PictureReader {
    // spec.json rule.thresholds
    static let codeArea: CGFloat = 0.2
    static let codeOtherLines = 3
    static let classifier: Float = 0.5
    static let textAreaShare: CGFloat = 0.15
    static let proseLines = 4
    static let cardValues = 2
    static let nameConfidence: Float = 0.5
    /// All Text longer than this has no row.
    static let allTextLimit = 10_000
    /// The picture is read at this size on its long side: a 12-megapixel photo decoded whole is 48 MB, over an extension's memory.
    static let longSide: CGFloat = 2_000

    /// A picture's bytes as a CGImage no longer than `longSide` on its long side, its orientation applied.
    static func image(from data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longSide,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Reads `data`. `own` holds the person's saved cutlings' texts, which are never values (their keyboard may be in a screenshot).
    static func read(_ data: Data, own: Set<String> = [], preferred: [String] = Locale.preferredLanguages, classifies: Bool = true) async -> PictureReading {
        guard let image = image(from: data) else { return PictureReading() }
        return await read(image, own: own, preferred: preferred, classifies: classifies)
    }

    /// `classifies: false` reads as the iOS Simulator does, where the classifier and the document edges cannot run.
    static func read(_ image: CGImage, own: Set<String> = [], preferred: [String] = Locale.preferredLanguages, classifies: Bool = true) async -> PictureReading {
        let width = CGFloat(image.width), height = CGFloat(image.height)
        var reading = PictureReading()
        reading.size = CGSize(width: width, height: height)

        // One handler, four requests, on a background queue: Vision's perform is synchronous.
        let found: Found = await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: runVision(image, preferred: preferred, classifies: classifies))
            }
        }

        // What kind of picture.
        let labels = found.labels
        func score(_ id: String) -> Float { labels[id] ?? 0 }
        var screenshot = score("screenshot")
        let document = max(score("document"), score("receipt"), score("ticket"))
        reading.codeArea = found.codes.map { $0.box.width * $0.box.height }.max() ?? 0

        // The status bar: lines in the top 6 percent of a tall picture (the clock, the carrier). Never a value.
        let tall = height / max(width, 1) > 1.6
        let barBottom: CGFloat = tall ? 0.062 : 0
        let lines = found.lines.filter { !(tall && $0.box.maxY <= barBottom + 0.01 && looksLikeBar($0.text)) }
        reading.lineCount = lines.count
        reading.textArea = lines.reduce(0) { $0 + $1.box.width * $1.box.height }

        // Which scripts the person reads; a line in another script, or read at half confidence, is unsure.
        let scripts = personScripts(preferred)
        func sure(_ line: Line) -> Bool { line.confidence > nameConfidence && script(of: line.text).map { scripts.contains($0) } ?? true }
        // Readable: most letters are in a script the person reads, read above half confidence. Lines without letters (a phone
        // number, a chevron) say nothing either way.
        let letters = lines.map { line in (line, line.text.unicodeScalars.filter(\.properties.isAlphabetic).count) }.filter { $0.1 > 0 }
        let sureLetters = letters.filter { sure($0.0) }.reduce(0) { $0 + $1.1 }
        let allLetters = letters.reduce(0) { $0 + $1.1 }
        // Words Vision found but returned no letters for (Tamil on the iOS Simulator) count against it too.
        let unread = found.regions.filter { region in
            !found.lines.contains { $0.box.intersection(region).width * $0.box.intersection(region).height >= region.width * region.height * 0.3 }
        }
        let regionArea = found.regions.reduce(0) { $0 + $1.width * $1.height }
        let unreadArea = unread.reduce(0) { $0 + $1.width * $1.height }
        reading.readable = allLetters > 0 && Double(sureLetters) >= Double(allLetters) * 0.6 && (regionArea == 0 || unreadArea < regionArea * 0.3)
        // A clock in the status bar band of a phone-shaped picture is a screenshot whatever the classifier says.
        let clock = tall && found.lines.contains { $0.box.maxY <= barBottom + 0.01 && looksLikeBar($0.text) && $0.text.contains(where: { $0 == ":" || $0 == "." }) }
        if clock { screenshot = max(screenshot, 0.9) }

        // Values, on the joined text, then placed on the lines they came from. A line wrapped inside one message or paragraph
        // joins the next with a space, so a value it splits is read whole: "… is +62" / "812 5550 142" is one phone number,
        // "Jl. Melati 5," / "Bandung 40115" one address (read wrong from an iPhone chat before).
        let joined = lines.indices.map { i in
            i + 1 < lines.count && Self.wraps(lines[i], into: lines[i + 1]) ? lines[i].text + " " : lines[i].text + "\n"
        }.joined().trimmingCharacters(in: .newlines)
        reading.allText = joined
        var offsets: [Int] = []
        var at = 0
        for line in lines { offsets.append(at); at += (line.text as NSString).length + 1 }
        func boxes(for value: String) -> ([CGRect], Bool) {
            // Each line holding a part of the value: an address runs over two or three lines.
            let words = value.split(whereSeparator: { $0.isWhitespace || $0 == "," }).map(String.init).filter { $0.count > 1 }
            var out: [CGRect] = []
            var allSure = true
            for line in lines {
                if let range = line.text.range(of: value) {
                    out.append(line.boxFor(range) ?? line.box); allSure = allSure && sure(line); return (out, allSure)
                }
                let hits = words.filter { line.text.contains($0) }
                if !words.isEmpty, hits.count * 2 >= min(words.count, line.text.split(separator: " ").count), hits.count >= min(2, words.count) {
                    out.append(line.box); allSure = allSure && sure(line)
                }
            }
            return (out, allSure)
        }

        var values: [PictureValue] = []
        func add(_ kind: PictureValueKind, _ value: String, boxes given: [CGRect]? = nil, unsure: Bool? = nil) {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, !own.contains(FillInFinder.normal(value)),
                  !values.contains(where: { $0.kind == kind && FillInFinder.normal($0.value) == FillInFinder.normal(value) }) else { return }
            let placed = given.map { ($0, true) } ?? boxes(for: value)
            var unsureValue = unsure ?? !placed.1
            // Phone numbers, emails, links and Latin order numbers read right in every script tried.
            if [.phone, .email, .link, .code].contains(kind) || (kind == .order && value.allSatisfy(\.isASCII)) { unsureValue = false }
            values.append(PictureValue(kind: kind, value: value, boxes: placed.0, unsure: unsureValue))
        }

        // Codes first: what they hold is read without any language, and a known kind of code says what it is.
        for code in found.codes {
            let parsed = codeContents(code.payload)
            if let name = parsed.name, reading.codeName == nil { reading.codeName = name }
            if parsed.values.isEmpty, parsed.name == nil {
                let isLink = URL(string: code.payload).map { ["http", "https"].contains($0.scheme?.lowercased() ?? "") } ?? false
                add(isLink ? .link : .code, code.payload, boxes: [code.box], unsure: false)
            }
            for item in parsed.values {
                add(item.kind, item.value, boxes: [code.box], unsure: false)
                if let label = item.label, let i = values.lastIndex(where: { $0.kind == item.kind && $0.value == item.value }) { values[i].label = label }
            }
        }

        let candidates = await FillInFinder.find(in: joined, route: .picture, own: own)
        for candidate in candidates {
            switch candidate.kind {
            case .order: add(candidate.rank == 0 ? .order : .tracking, candidate.value)
            case .phone: add(.phone, candidate.value)
            case .email: add(.email, candidate.value)
            case .address: add(.address, candidate.value)
            case .amount: add(.amount, candidate.value)
            case .date:
                guard let day = candidate.date else { continue }
                // The day is written in the person's locale; its box is the line a detector reads the same day in.
                let calendar = Calendar.current
                let line = lines.first { line in
                    dates(in: line.text).contains { calendar.isDate($0.date, inSameDayAs: day) && !$0.timeOnly }
                }
                // "Open until 9 PM" is a time, not a day to keep.
                if line == nil, lines.contains(where: { line in dates(in: line.text).contains { calendar.isDate($0.date, inSameDayAs: day) } }) { continue }
                add(.date, candidate.value, boxes: line.map { [$0.box] } ?? [], unsure: line.map { !sure($0) } ?? true)
                reading.date[candidate.value] = day
            default: break
            }
        }
        // A row labelled as an address ("Address", "Alamat", "住所") holds one on the next line, even where a detector misreads it.
        for (i, line) in lines.enumerated() where i + 1 < lines.count && addressLabels.contains(line.text.lowercased().trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))) {
            let next = lines[i + 1]
            if next.text.contains(where: \.isNumber), next.text.count >= 8, !values.contains(where: { $0.kind == .address }) {
                add(.address, next.text, boxes: [next.box], unsure: !sure(next))
            }
        }
        for link in links(in: joined) where !values.contains(where: { $0.kind == .email && link.contains($0.value) }) {
            add(.link, link)
        }

        // The chat's name: the largest words in the band under the status bar, by position.
        #if DEBUG
        let top = lines.filter { $0.box.maxY <= 0.2 }.map { "\($0.text)@\(String(format: "%.3f-%.3f h%.3f c%.2f", $0.box.minY, $0.box.maxY, $0.box.height, $0.confidence))" }
        Logger(subsystem: "com.matsuokengo.Cutling", category: "share").notice("reader: tall \(tall) screenshot \(screenshot) chat \(looksLikeChat(lines)) bar \(barBottom) top \(top.joined(separator: " | "), privacy: .public)")
        #endif
        if tall, screenshot >= classifier, looksLikeChat(lines) {
            // A status or handle under the name ("online", "@budi") is never the name, even when the name could not be read.
            // iOS 17 reads a name and the status beside it as one line ("Budi Santoso online"): the name is what comes before.
            let band = lines.compactMap { line -> Line? in
                guard line.box.minY >= barBottom - 0.005, line.box.maxY <= 0.16, !looksLikeBar(line.text) else { return nil }
                guard isStatus(line.text) else { return line }
                guard let name = Self.beforeStatus(line.text) else { return nil }
                var named = line
                named.text = name
                return named
            }
            // Its place is the evidence, so a name read at exactly half confidence counts (iOS 17's Vision reads a chat's
            // header name at 0.5 where iOS 27's reads it at 1.0); everywhere else a value needs more than half.
            if let biggest = band.max(by: { $0.box.height < $1.box.height }) {
                let text = biggest.text.trimmingCharacters(in: .whitespaces)
                let digits = text.filter(\.isNumber).count
                if digits >= 7, text.allSatisfy({ $0.isNumber || " +-().".contains($0) }) {
                    add(.phone, text, boxes: [biggest.box], unsure: false)
                } else if biggest.confidence >= nameConfidence, script(of: biggest.text).map({ scripts.contains($0) }) ?? true,
                          !text.contains("&"), !text.contains("、"), !text.contains("+"),
                          let name = FillInFinder.chatName(text) {
                    reading.chatName = name
                    values.insert(PictureValue(kind: .name, value: name.full, boxes: [biggest.box]), at: 0)
                }
            }
        }

        // A card: its edges found, and two or more contact values on it.
        let contact = values.filter { [.phone, .email, .address].contains($0.kind) }.count
        if let card = found.document, contact >= cardValues, screenshot < classifier {
            reading.kind = .card
            reading.cardBox = card
            // The name on a card is its first, largest line.
            if let first = lines.filter({ card.contains(CGPoint(x: $0.box.midX, y: $0.box.midY)) }).max(by: { $0.box.height < $1.box.height }),
               sure(first), let name = FillInFinder.recipientName(first.text), !first.text.contains(where: \.isNumber) {
                values.append(PictureValue(kind: .name, value: name.full, boxes: [first.box]))
            }
        } else if reading.codeArea >= codeArea && lines.count < codeOtherLines {
            reading.kind = .code
        } else if screenshot >= classifier && screenshot >= document {
            reading.kind = .screenshot
        } else if document >= classifier || score("credit_card") >= classifier {
            reading.kind = .document
        } else {
            reading.kind = .photo
        }

        // Top to bottom, as the picture reads.
        values.sort { ($0.boxes.first?.minY ?? 2) < ($1.boxes.first?.minY ?? 2) }
        if reading.readable, !joined.isEmpty, (joined as NSString).length <= allTextLimit, lines.count >= 2 {
            values.append(PictureValue(kind: .allText, value: joined))
        }
        reading.values = values
        return reading
    }

    // MARK: Vision

    struct Line: Sendable {
        var text: String
        var confidence: Float
        /// Unit square, origin top left.
        var box: CGRect
        /// The boxes of each character range, measured while the observation was alive: [(utf16 start, utf16 end, box)].
        var pieces: [Piece]

        struct Piece: Sendable { var start: Int; var end: Int; var box: CGRect }

        func boxFor(_ range: Range<String.Index>) -> CGRect? {
            let ns = NSRange(range, in: text)
            let hits = pieces.filter { $0.start < ns.location + ns.length && $0.end > ns.location }
            guard let first = hits.first else { return nil }
            return hits.dropFirst().reduce(first.box) { $0.union($1.box) }
        }
    }

    struct Found: Sendable {
        var labels: [String: Float] = [:]
        struct Code: Sendable { var payload: String; var box: CGRect }
        var codes: [Code] = []
        var lines: [Line] = []
        var document: CGRect?
        /// Where Vision sees words, read or not.
        var regions: [CGRect] = []
    }

    /// Vision's rectangles have the origin at the bottom left; the sheet draws from the top left.
    private static func flip(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
    }

    private static func runVision(_ image: CGImage, preferred: [String], classifies: Bool) -> Found {
        var found = Found()
        let classify = VNClassifyImageRequest()
        let codes = VNDetectBarcodesRequest()
        let text = VNRecognizeTextRequest()
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = true
        if let supported = try? text.supportedRecognitionLanguages() {
            text.recognitionLanguages = FillInFinder.readingLanguages(supported: supported, preferred: preferred)
        }
        text.automaticallyDetectsLanguage = true
        let edges = VNDetectDocumentSegmentationRequest()
        let regions = VNDetectTextRectanglesRequest()
        // One request at a time: Vision fails a whole batch when one request fails, and the classifier and the document
        // edges need a model context the iOS Simulator cannot create ("Failed to create espresso context"). Without
        // them the picture is still read: a screenshot is then known by its status-bar clock, a card is not detected.
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        for request in (classifies ? [classify, codes, text, edges, regions] : [codes, text, regions]) as [VNRequest] {
            do { try handler.perform([request]) } catch {
                // The newest barcode revision is a model the iOS Simulator cannot create a context for; the first revision reads the same codes.
                if request === codes, let first = VNDetectBarcodesRequest.supportedRevisions.min() {
                    codes.revision = first
                    try? handler.perform([codes])
                }
            }
        }

        for observation in classify.results ?? [] where observation.confidence >= 0.05 {
            found.labels[observation.identifier] = observation.confidence
        }
        for code in codes.results ?? [] {
            guard let payload = code.payloadStringValue, !payload.isEmpty,
                  !found.codes.contains(where: { $0.payload == payload }) else { continue }
            found.codes.append(Found.Code(payload: payload, box: flip(code.boundingBox)))
        }
        for observation in text.results ?? [] {
            guard let top = observation.topCandidates(1).first else { continue }
            // The same length either way, so the word boxes measured below still line up.
            let string = Self.mended(top.string)
            var pieces: [Line.Piece] = []
            // A box per word, so a value inside a longer line is boxed alone.
            string.enumerateSubstrings(in: string.startIndex..<string.endIndex, options: .byWords) { _, range, _, _ in
                if let box = try? top.boundingBox(for: range)?.boundingBox {
                    let ns = NSRange(range, in: string)
                    pieces.append(Line.Piece(start: ns.location, end: ns.location + ns.length, box: flip(box)))
                }
            }
            found.lines.append(Line(text: string, confidence: top.confidence, box: flip(observation.boundingBox), pieces: pieces))
        }
        // Top to bottom, then left to right within a row.
        found.lines.sort { abs($0.box.midY - $1.box.midY) < min($0.box.height, $1.box.height) / 2 ? $0.box.minX < $1.box.minX : $0.box.minY < $1.box.minY }
        found.regions = (regions.results ?? []).map { flip($0.boundingBox) }
        if let doc = edges.results?.first, doc.confidence >= 0.5 {
            let box = flip(doc.boundingBox)
            if box.width * box.height >= 0.1 && box.width * box.height <= 0.95 { found.document = box }
        }
        return found
    }

    // MARK: Codes

    struct CodeValue: Equatable { var kind: PictureValueKind; var value: String; var label: String? = nil }

    /// What a code's payload holds, read on the device with no request anywhere: a Wi-Fi network's password, a contact card's
    /// name, phone, email and address, a mailto, tel or sms link, a WhatsApp or Maps link's phone or address, or a QRIS
    /// payment code's merchant (`name`, for the picture). Empty for a plain link or text, which stay as they are.
    static func codeContents(_ payload: String) -> (values: [CodeValue], name: String?) {
        let text = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        let upper = text.uppercased()
        // WIFI:T:WPA;S:Sari Bakery;P:roti1234;;
        if upper.hasPrefix("WIFI:") {
            let fields = mecard(String(text.dropFirst(5)))
            guard let password = fields["P"], !password.isEmpty else { return ([], nil) }
            let ssid = fields["S"] ?? ""
            return ([CodeValue(kind: .wifi, value: password, label: ssid.isEmpty ? nil : "Wi-Fi · \(ssid)")], nil)
        }
        // MECARD:N:Santoso,Budi;TEL:+62...;EMAIL:...;ADR:...;;
        if upper.hasPrefix("MECARD:") {
            let f = mecard(String(text.dropFirst(7)))
            var out: [CodeValue] = []
            if let n = f["N"] { out.append(CodeValue(kind: .name, value: n.split(separator: ",").reversed().joined(separator: " ").trimmingCharacters(in: .whitespaces))) }
            if let v = f["TEL"] { out.append(CodeValue(kind: .phone, value: v)) }
            if let v = f["EMAIL"] { out.append(CodeValue(kind: .email, value: v)) }
            if let v = f["ADR"] { out.append(CodeValue(kind: .address, value: v.replacingOccurrences(of: ",", with: ", "))) }
            if let v = f["URL"] { out.append(CodeValue(kind: .link, value: v)) }
            return (out, nil)
        }
        if upper.hasPrefix("BEGIN:VCARD") {
            var out: [CodeValue] = []
            for line in text.components(separatedBy: .newlines) {
                guard let colon = line.firstIndex(of: ":") else { continue }
                let key = line[..<colon].split(separator: ";").first.map { $0.uppercased() } ?? ""
                let value = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                guard !value.isEmpty else { continue }
                switch key {
                case "FN": out.append(CodeValue(kind: .name, value: value))
                case "TEL": out.append(CodeValue(kind: .phone, value: value))
                case "EMAIL": out.append(CodeValue(kind: .email, value: value))
                case "ADR": out.append(CodeValue(kind: .address, value: value.split(separator: ";").filter { !$0.isEmpty }.joined(separator: ", ")))
                case "URL": out.append(CodeValue(kind: .link, value: value))
                default: break
                }
            }
            return (out, nil)
        }
        if upper.hasPrefix("MAILTO:") {
            let address = String(text.dropFirst(7)).components(separatedBy: "?")[0]
            return (address.isEmpty ? [] : [CodeValue(kind: .email, value: address.removingPercentEncoding ?? address)], nil)
        }
        for scheme in ["TEL:", "SMSTO:", "SMS:"] where upper.hasPrefix(scheme) {
            let number = String(text.dropFirst(scheme.count)).components(separatedBy: CharacterSet(charactersIn: ":?"))[0]
            return (number.isEmpty ? [] : [CodeValue(kind: .phone, value: number)], nil)
        }
        // EMVCo merchant codes (QRIS in Indonesia, PromptPay, DuitNow, SGQR...): 000201 then tags; 59 is the merchant's name.
        if text.hasPrefix("000201") {
            let tags = emv(text)
            let merchant = tags["59"]?.trimmingCharacters(in: .whitespaces)
            let scheme = text.contains("ID.CO.QRIS") ? "QRIS" : nil
            let name = [scheme, merchant].compactMap { $0 }.joined(separator: " · ")
            return ([], name.isEmpty ? nil : name)
        }
        if let url = URL(string: text), let host = url.host?.lowercased() {
            // wa.me/6281255550142 and api.whatsapp.com/send?phone=...
            if host == "wa.me" || host.hasSuffix("whatsapp.com") {
                let digits = (host == "wa.me" ? url.path : URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "phone" }?.value ?? "")
                    .filter(\.isNumber)
                if digits.count >= 7 { return ([CodeValue(kind: .phone, value: "+" + digits, label: "WhatsApp")], nil) }
            }
            // maps.apple.com/?address=... or ?q=..., google.com/maps?q=...
            if host.hasPrefix("maps.") || host.contains("google.") && url.path.hasPrefix("/maps") {
                let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
                if let place = (items.first { $0.name == "address" } ?? items.first { $0.name == "q" })?.value,
                   place.contains(where: \.isLetter) {
                    return ([CodeValue(kind: .address, value: place), CodeValue(kind: .link, value: text)], nil)
                }
            }
        }
        return ([], nil)
    }

    /// A MECARD-style body: KEY:value; pairs, with \; and \: escaped.
    private static func mecard(_ body: String) -> [String: String] {
        var out: [String: String] = [:]
        var key = "", value = "", inValue = false, escape = false
        for ch in body {
            if escape { if inValue { value.append(ch) } else { key.append(ch) }; escape = false; continue }
            switch ch {
            case "\\": escape = true
            case ":" where !inValue: inValue = true
            case ";":
                if !key.isEmpty, out[key.uppercased()] == nil { out[key.uppercased()] = value }
                key = ""; value = ""; inValue = false
            default: if inValue { value.append(ch) } else { key.append(ch) }
            }
        }
        if !key.isEmpty, out[key.uppercased()] == nil { out[key.uppercased()] = value }
        return out
    }

    /// EMVCo tag-length-value: two digits of tag, two of length, then the value.
    private static func emv(_ text: String) -> [String: String] {
        var out: [String: String] = [:]
        var rest = Substring(text)
        while rest.count >= 4 {
            let tag = String(rest.prefix(2))
            guard let length = Int(rest.dropFirst(2).prefix(2)), rest.count >= 4 + length else { break }
            out[tag] = String(rest.dropFirst(4).prefix(length))
            rest = rest.dropFirst(4 + length)
        }
        return out
    }

    // MARK: Words

    private static let addressLabels: Set<String> = ["address", "ship to", "deliver to", "shipping address", "alamat", "alamat pengiriman",
        "住所", "お届け先", "adresse", "dirección", "direccion", "endereço", "indirizzo", "adres", "地址", "주소", "адрес", "địa chỉ"]

    /// The words a chat shows under its name (a status, a handle) or in its empty message field, in the languages written so
    /// far: a screenshot without any of them is an app's page, and its header is a page's title, not a person.
    private static let statusWords = ["online", "last seen", "active", "typing", "tap here", "en línea", "últ. vez", "en ligne", "vu à",
        "zuletzt", "terakhir", "daring", "sedang mengetik", "オンライン", "最終", "入力中", "在线", "線上", "온라인", "çevrimiçi", "в сети",
        "был", "была", "ostatnio", "visto", "attivo", "actif", "aktiv", "trực tuyến", "ออนไลน์"]
    private static let composerWords = ["message", "imessage", "text message", "mensaje", "mensagem", "pesan", "nachricht", "メッセージ",
        "메시지", "消息", "訊息", "messaggio", "bericht", "wiadomo", "сообщение", "mesaj", "tin nhắn", "ข้อความ", "send a message", "reply"]

    /// A chat's status or a handle, the line under its name.
    /// The words before a status that shares their line ("Budi Santoso online" gives "Budi Santoso"); nil when the line is
    /// all status or handle.
    static func beforeStatus(_ text: String) -> String? {
        let lower = text.lowercased()
        let starts = statusWords.compactMap { word -> String.Index? in
            guard let r = lower.range(of: " " + word) else { return nil }
            return r.lowerBound
        }
        guard let cut = starts.min() else { return nil }
        let head = String(text[..<cut]).trimmingCharacters(in: .whitespaces)
        return head.isEmpty || isStatus(head) ? nil : head
    }

    static func isStatus(_ text: String) -> Bool {
        let t = text.lowercased().trimmingCharacters(in: .whitespaces)
        return statusWords.contains(where: t.contains) || t.hasPrefix("@")
            || t.range(of: #"^[a-z0-9][a-z0-9._]{2,29}$"#, options: .regularExpression) != nil && (t.contains(".") || t.contains("_"))
    }

    /// A chat: a status or handle under the name in the header band, or a message field's placeholder near the bottom.
    /// Undoes a misreading the system font invites: its capital I and small l are drawn alike, so Indonesian addresses'
    /// "Jl." (jalan, street) comes back as "JI." and no address detector knows it. Only before a capitalised street name.
    static func mended(_ text: String) -> String {
        text.replacingOccurrences(of: #"\bJI\.(?=\s?\p{Lu})"#, with: "Jl.", options: .regularExpression)
    }

    /// Whether `next` carries on `line`'s paragraph: the same left edge, the same size of type, and no more than half a
    /// line between them, as a message bubble or a paragraph wraps; a new message, a name or a header breaks one of these.
    static func wraps(_ line: Line, into next: Line) -> Bool {
        let height = max(line.box.height, 0.001)
        return abs(line.box.minX - next.box.minX) <= 0.02
            && abs(next.box.height - line.box.height) <= height * 0.3
            && next.box.minY - line.box.maxY <= height * 0.6
            && next.box.minY > line.box.minY
    }

    static func looksLikeChat(_ lines: [Line]) -> Bool {
        let band = lines.filter { $0.box.maxY <= 0.17 }
        let status = band.contains { isStatus($0.text) }
        let composer = lines.contains { line in
            guard line.box.minY >= 0.55 else { return false }
            let t = line.text.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " .…"))
            return composerWords.contains { t == $0 || t.hasPrefix($0) } && t.count <= 24
        }
        return status || composer
    }

    /// A status bar's own words: a clock, a carrier's signal, a battery percentage.
    static func looksLikeBar(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespaces)
        if t.range(of: #"^\d{1,2}[:.]\d{2}(\s?(AM|PM|am|pm))?$"#, options: .regularExpression) != nil { return true }
        if t.range(of: #"^\d{1,3}\s?%$"#, options: .regularExpression) != nil { return true }
        return t.count <= 4 && ["LTE", "5G", "4G", "3G", "SOS", "5GE", "5G+", "5GUC"].contains(t.uppercased())
    }

    private static func links(in text: String) -> [String] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return [] }
        let ns = text as NSString
        return detector.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            guard let url = match.url, let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) else { return nil }
            return ns.substring(with: match.range)
        }
    }

    /// Each date a detector reads in a line, and whether its words are a time alone ("9 PM", "21.00").
    private static func dates(in text: String) -> [(date: Date, timeOnly: Bool)] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else { return [] }
        let ns = text as NSString
        return detector.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            guard let date = match.date else { return nil }
            let words = ns.substring(with: match.range).trimmingCharacters(in: .whitespaces)
            let timeOnly = words.range(of: #"^(until |at |by )?\d{1,2}([:.]\d{2})?\s?(AM|PM|am|pm|a\.m\.|p\.m\.)?$"#, options: .regularExpression) != nil
            return (date, timeOnly)
        }
    }

    // MARK: Scripts

    /// The ISO 15924 scripts of the person's languages, plus Latin, which every language's numbers, links and names share.
    static func personScripts(_ preferred: [String]) -> Set<String> {
        var out: Set<String> = ["Latn"]
        for id in preferred {
            let full = Locale.Language(identifier: id).maximalIdentifier
            for part in full.split(separator: "-") where part.count == 4 && part.first!.isUppercase { out.insert(String(part)) }
        }
        // Japanese reads its own kana and the Han characters; Chinese and Korean likewise.
        if out.contains("Jpan") { out.formUnion(["Hira", "Kana", "Hani"]) }
        if out.contains("Hans") || out.contains("Hant") { out.insert("Hani") }
        if out.contains("Kore") { out.formUnion(["Hang", "Hani"]) }
        return out
    }

    /// The script most of a line's letters are in; nil when it has no letters.
    static func script(of text: String) -> String? {
        var counts: [String: Int] = [:]
        for scalar in text.unicodeScalars where scalar.properties.isAlphabetic {
            counts[scriptCode(scalar.value), default: 0] += 1
        }
        return counts.max { $0.value < $1.value }?.key
    }

    private static func scriptCode(_ v: UInt32) -> String {
        switch v {
        case 0x0000...0x024F, 0x1E00...0x1EFF: "Latn"
        case 0x0370...0x03FF, 0x1F00...0x1FFF: "Grek"
        case 0x0400...0x052F: "Cyrl"
        case 0x0590...0x05FF: "Hebr"
        case 0x0600...0x06FF, 0x0750...0x077F, 0xFB50...0xFDFF, 0xFE70...0xFEFF: "Arab"
        case 0x0900...0x097F: "Deva"
        case 0x0980...0x09FF: "Beng"
        case 0x0A00...0x0A7F: "Guru"
        case 0x0A80...0x0AFF: "Gujr"
        case 0x0B00...0x0B7F: "Orya"
        case 0x0B80...0x0BFF: "Taml"
        case 0x0C00...0x0C7F: "Telu"
        case 0x0C80...0x0CFF: "Knda"
        case 0x0D00...0x0D7F: "Mlym"
        case 0x0E00...0x0E7F: "Thai"
        case 0x1100...0x11FF, 0xAC00...0xD7AF, 0x3130...0x318F: "Hang"
        case 0x3040...0x309F: "Hira"
        case 0x30A0...0x30FF: "Kana"
        case 0x4E00...0x9FFF, 0x3400...0x4DBF: "Hani"
        default: "Zyyy"
        }
    }
}
