//
//  BlankSuggestions.swift
//  Cutling
//
//  The editor's "Suggested Blanks": values found in a cutling's text (FillInFinder, FillInNameModel) as chips, each knowing the
//  text it stands for and the blank that replaces it. Foundation only.
//  Full account: docs/research/ondevice-ml/README.md, card ASG121
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

struct BlankChip: Identifiable, Equatable, Sendable {
    let kind: FillInValueKind
    /// The words as the text spells them: what the chip shows and what a tap replaces.
    let text: String
    var id: String { text }

    /// The blank, already knowing its kind so smart fill-ins can fill it next time.
    var token: String { FillInEdit.blank(label: kind.title, choices: [], suggest: kind).token }
}

enum BlankSuggestions {
    /// One chip per value the text spells out. A value that is the whole text is no blank, and a date is offered as the text
    /// writes it ("Nov 29"), not as the finder writes the day.
    static func chips(found: [FillInCandidate], in text: String) -> [BlankChip] {
        var out: [BlankChip] = []
        for candidate in found where candidate.kind != .name {
            let spellings = candidate.kind == .date ? dateSpellings(of: candidate.date, in: text) : [candidate.value]
            for spelling in spellings { add(BlankChip(kind: candidate.kind, text: spelling), to: &out, in: text) }
        }
        return out
    }

    /// The name chip: the person the message is addressed to, when the text writes it and it is not one of the person's own.
    static func nameChip(_ name: String, in text: String, own: Set<String>) -> BlankChip? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !own.contains(FillInFinder.normal(name)) else { return nil }
        var out: [BlankChip] = []
        add(BlankChip(kind: .name, text: name), to: &out, in: text)
        return out.first
    }

    /// Every occurrence of the chip's text, as a blank.
    static func replacing(_ chip: BlankChip, in text: String) -> String {
        text.replacingOccurrences(of: chip.text, with: chip.token)
    }

    private static func add(_ chip: BlankChip, to list: inout [BlankChip], in text: String) {
        guard !chip.text.isEmpty, text.contains(chip.text),
              FillInFinder.normal(chip.text) != FillInFinder.normal(text),
              !list.contains(where: { $0.text == chip.text }) else { return }
        list.append(chip)
    }

    private static let dateDetector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)

    /// The words in `text` that read as `date`'s day, less a lead word the detector takes in ("due 3 Dec").
    private static func dateSpellings(of date: Date?, in text: String) -> [String] {
        guard let date, let dateDetector else { return [] }
        let ns = text as NSString
        var out: [String] = []
        for match in dateDetector.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            guard let found = match.date, Calendar.current.isDate(found, inSameDayAs: date) else { continue }
            var words = ns.substring(with: match.range)
            let parts = words.split(separator: " ", maxSplits: 1)
            if parts.count == 2, parts[0].allSatisfy(\.isLetter), parts[1].first?.isNumber == true,
               let again = dateDetector.firstMatch(in: String(parts[1]), range: NSRange(location: 0, length: parts[1].utf16.count))?.date,
               Calendar.current.isDate(again, inSameDayAs: date) { words = String(parts[1]) }
            if !out.contains(words) { out.append(words) }
        }
        return out
    }
}
