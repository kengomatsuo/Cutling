//
//  DisplayText.swift
//  Cutling
//
//  What a read-only line (a card, a row, a key) draws of a stored string. Foundation only, so every target and the tests
//  share it. The stored text is never changed: the editor and a paste carry it whole.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if canImport(SwiftUI)
import SwiftUI
#endif

extension String {
    /// Keeps at most `limit` combining marks on a letter. Zalgo text stacks dozens, which a line draws far above and below
    /// itself, over its neighbours; real scripts stack at most a few (Tibetan's tallest syllables take five).
    nonisolated func limitingCombiningMarks(to limit: Int = 6) -> String {
        guard !utf8.allSatisfy({ $0 < 0x80 }) else { return self }
        var run = 0
        var kept = String.UnicodeScalarView()
        for scalar in unicodeScalars {
            switch scalar.properties.generalCategory {
            case .nonspacingMark, .enclosingMark:
                run += 1
                if run <= limit { kept.append(scalar) }
            default:
                run = 0
                kept.append(scalar)
            }
        }
        return String(kept)
    }

    /// The text with each line break (and paragraph separator) a space, for a name drawn on one line.
    nonisolated var onOneLine: String {
        guard contains(where: \.isNewline) else { return self }
        return split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).joined(separator: " ")
    }

    /// The text without its control characters (NUL, escape, delete), which a line draws as boxes; tabs and line breaks stay.
    nonisolated var droppingControlCharacters: String {
        guard unicodeScalars.contains(where: { $0.properties.generalCategory == .control && $0 != "\t" && $0 != "\n" && $0 != "\r" }) else { return self }
        var kept = String.UnicodeScalarView()
        for scalar in unicodeScalars where scalar.properties.generalCategory != .control || scalar == "\t" || scalar == "\n" || scalar == "\r" {
            kept.append(scalar)
        }
        return String(kept)
    }
}

/// The preview of a cutling a card, a row or a key draws, made once when the cutling is stored (`Cutling.preview`) so no surface
/// cuts, cleans or parses a 10,000-character value while it draws.
enum DisplayPreview {
    /// Visible characters a preview keeps: two or three lines on any card, key or row.
    nonisolated static let visibleLimit = 150
    /// Characters of a name a one-line title can show.
    nonisolated static let nameLimit = 100
    /// Raw characters of a formatted value kept before its markup is closed off: markers add to the visible ones.
    nonisolated static let richRawLimit = 320

    /// The name as a read-only line draws it: one line, no control characters, at most six combining marks to a letter.
    nonisolated static func name(_ raw: String) -> String {
        String(raw.prefix(nameLimit)).droppingControlCharacters.onOneLine.limitingCombiningMarks()
    }

    /// The start of a value a preview draws. A cut never lands inside a fill-in or, in a formatted value, inside markup; the
    /// cut is taken before the value is parsed, so a long formatted value is never parsed whole to draw two lines.
    nonisolated static func value(_ raw: String, rich: Bool) -> String {
        var head = String(raw.prefix(rich ? richRawLimit : visibleLimit))
        if head.utf8.count < raw.utf8.count {
            if rich { head = balancedPrefix(head) }
            let open = "{\u{2060}"
            if let start = head.range(of: open, options: .backwards), head[start.upperBound...].firstIndex(of: "}") == nil {
                head = String(head[..<start.lowerBound])
            } else if head.hasSuffix("{") {
                head.removeLast()
            }
        }
        return head.droppingControlCharacters.limitingCombiningMarks()
    }

    /// The longest start of `text` with no markup left open: no `[`, `(` of a link, `**`, `*`, `_` or backtick unclosed.
    nonisolated static func balancedPrefix(_ text: String) -> String {
        var square = 0, paren = 0
        var bold = false, star = false, under = false, tick = false, escaped = false
        var previous: Character = " "
        var lastBalanced = text.startIndex
        var i = text.startIndex
        while i < text.endIndex {
            let c = text[i]
            var next = text.index(after: i)
            if escaped {
                escaped = false
            } else if c == "\\" {
                escaped = true
            } else if c == "`" {
                tick.toggle()
            } else if !tick {
                switch c {
                case "[": square += 1
                case "]": square = max(0, square - 1)
                case "(": if previous == "]" { paren += 1 }
                case ")": paren = max(0, paren - 1)
                case "*":
                    if next < text.endIndex, text[next] == "*" { bold.toggle(); next = text.index(after: next) } else { star.toggle() }
                case "_": under.toggle()
                default: break
                }
            }
            previous = c
            // Between a link's `]` and its `(` the link is still open.
            let linkOpens = c == "]" && next < text.endIndex && text[next] == "("
            if square == 0, paren == 0, !bold, !star, !under, !tick, !escaped, !linkOpens { lastBalanced = next }
            i = next
        }
        // A link's caret goes with its bracket.
        if lastBalanced > text.startIndex, lastBalanced < text.endIndex, text[lastBalanced] == "[", text[text.index(before: lastBalanced)] == "^" {
            lastBalanced = text.index(before: lastBalanced)
        }
        return String(text[..<lastBalanced])
    }
}

#if canImport(SwiftUI)
extension View {
    /// Keeps the glyphs of a line of a cutling's text inside the line: stacked combining marks (Zalgo text) draw far above and
    /// below their letter and would cross into the row beside it. The cut is a few points outside the line box, so tall scripts
    /// (Thai, Tibetan, Devanagari) keep their marks, which sit just outside the font's own line height.
    func containingGlyphs(slack: CGFloat = 3) -> some View {
        padding(.vertical, slack).clipped().padding(.vertical, -slack)
    }
}
#endif
